-- Test isolato in PGlite. Sottoinsieme dello schema necessario al flusso.
create role anon;
create role authenticated;
create role service_role;
create schema auth;
create function auth.uid() returns uuid language sql stable as $$
 select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid
$$;
grant usage on schema auth to authenticated, anon, service_role;
create type offer_status as enum ('pending','accepted','rejected','withdrawn');
create type pro_status as enum ('none','pending','approved','suspended');
create type request_status as enum ('open','offers_received','accepted','in_progress','completed','disputed','cancelled');
create type user_role as enum ('cliente','pro','admin');
create table profiles (id uuid primary key, full_name text, phone text, address text,
  role user_role not null default 'cliente', pro_status pro_status not null default 'none');
create table pro_profiles (user_id uuid primary key references profiles(id), categories text[] not null,
  stripe_payouts_enabled boolean not null default false);
create table job_requests (id uuid primary key default gen_random_uuid(), client_id uuid not null references profiles(id),
  category text not null, description text not null, municipality text not null, postal_code text,
  urgent boolean not null default false, status request_status not null default 'open',
  created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table offers (id uuid primary key default gen_random_uuid(), pro_id uuid not null references profiles(id),
  request_id uuid not null references job_requests(id), amount numeric, first_availability timestamptz,
  status offer_status not null default 'pending', unique(request_id,pro_id));
create table payments (id uuid primary key default gen_random_uuid(), request_id uuid not null references job_requests(id),
  pro_id uuid not null references profiles(id), client_id uuid not null references profiles(id),
  offer_id uuid not null unique references offers(id), status text not null default 'pending',
  paid_at timestamptz, updated_at timestamptz not null default now(), stripe_checkout_session_id text, stripe_payment_intent_id text);
grant select,insert,update,delete on all tables in schema public to authenticated,anon;
CREATE OR REPLACE FUNCTION public.get_accepted_job_contacts()
 RETURNS TABLE(request_id uuid, category text, description text, municipality text, postal_code text, client_name text, client_phone text, client_address text, first_availability timestamp with time zone)
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select r.id, r.category, r.description, r.municipality, r.postal_code,
         p.full_name, p.phone, p.address, o.first_availability
  from public.offers o
  join public.job_requests r on r.id = o.request_id
  join public.profiles p on p.id = r.client_id
  where o.pro_id = auth.uid()
    and o.status = 'accepted'::public.offer_status
    and r.status = 'accepted'
  order by r.updated_at desc;
$function$
;
CREATE OR REPLACE FUNCTION public.is_admin(uid uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin') $function$
;
CREATE OR REPLACE FUNCTION public.mark_request_has_offers()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  update public.job_requests set status='offers_received',updated_at=now()
  where id=new.request_id and status='open';
  return new;
end $function$
;
create trigger trg_mark_request_has_offers after insert on public.offers
  for each row execute function public.mark_request_has_offers();
alter table public.job_requests enable row level security;
alter table public.offers enable row level security;
alter table public.payments enable row level security;
alter table public.pro_profiles enable row level security;
alter table public.profiles enable row level security;
create policy admin_requests_read_all on public.job_requests for SELECT to authenticated using (is_admin());
create policy approved_pro_read_open_requests on public.job_requests for SELECT to authenticated using (((status = ANY (ARRAY['open'::request_status, 'offers_received'::request_status])) AND (EXISTS ( SELECT 1
   FROM (profiles p
     JOIN pro_profiles pp ON ((pp.user_id = p.id)))
  WHERE ((p.id = ( SELECT auth.uid() AS uid)) AND (p.pro_status = 'approved'::pro_status) AND (job_requests.category = ANY (pp.categories)))))));
create policy client_requests_delete_own_open on public.job_requests for DELETE to authenticated using (((( SELECT auth.uid() AS uid) = client_id) AND (status = 'open'::request_status)));
create policy client_requests_insert_own on public.job_requests for INSERT to authenticated with check (((( SELECT auth.uid() AS uid) = client_id) AND (status = 'open'::request_status)));
create policy client_requests_read_own on public.job_requests for SELECT to authenticated using ((( SELECT auth.uid() AS uid) = client_id));
create policy admin_offers_read_all on public.offers for SELECT to authenticated using (is_admin());
create policy client_read_request_offers on public.offers for SELECT to authenticated using ((EXISTS ( SELECT 1
   FROM job_requests r
  WHERE ((r.id = offers.request_id) AND (r.client_id = ( SELECT auth.uid() AS uid))))));
create policy pro_insert_own_offers on public.offers for INSERT to authenticated with check (((( SELECT auth.uid() AS uid) = pro_id) AND (EXISTS ( SELECT 1
   FROM ((profiles p
     JOIN pro_profiles pp ON ((pp.user_id = p.id)))
     JOIN job_requests r ON ((r.id = offers.request_id)))
  WHERE ((p.id = ( SELECT auth.uid() AS uid)) AND (p.pro_status = 'approved'::pro_status) AND (r.status = ANY (ARRAY['open'::request_status, 'offers_received'::request_status])) AND (r.category = ANY (pp.categories)))))));
create policy pro_read_own_offers on public.offers for SELECT to authenticated using ((( SELECT auth.uid() AS uid) = pro_id));
create policy payments_admin_read on public.payments for SELECT to authenticated using (is_admin());
create policy payments_client_read on public.payments for SELECT to authenticated using ((( SELECT auth.uid() AS uid) = client_id));
create policy payments_pro_read on public.payments for SELECT to authenticated using ((( SELECT auth.uid() AS uid) = pro_id));
create policy admin_pro_profiles_read_all on public.pro_profiles for SELECT to authenticated using (is_admin());
create policy pro_profile_read_own on public.pro_profiles for SELECT to authenticated using ((( SELECT auth.uid() AS uid) = user_id));
create policy admin_profiles_read_all on public.profiles for SELECT to authenticated using (is_admin());
create policy profiles_read_own on public.profiles for SELECT to authenticated using ((( SELECT auth.uid() AS uid) = id));
