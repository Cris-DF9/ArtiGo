create table faberio_access.job_options(
 rid uuid primary key references public.job_requests on delete cascade,
 intent text not null check(intent in ('intervento','preventivo')), allow_visit boolean not null, photos text[] not null default '{}');
create table faberio_access.job_threads(
 rid uuid references public.job_requests on delete cascade, pro uuid references public.profiles on delete cascade,
 question text,answer text,declined boolean not null default false,primary key(rid,pro));
create table faberio_access.visit_consent(oid uuid primary key references public.offers on delete cascade,approved_at timestamptz default now());
alter table faberio_access.job_options enable row level security;
alter table faberio_access.job_threads enable row level security;
alter table faberio_access.visit_consent enable row level security;
grant insert on faberio_access.job_options to authenticated;
create policy job_owner_add on faberio_access.job_options for insert to authenticated with check(exists(select from public.job_requests r where r.id=rid and r.client_id=auth.uid() and r.service_code is null and r.status='open'));
alter table public.offers add column is_visit boolean not null default false;
create function faberio_access.check_visit() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_op='INSERT' then
 new.is_visit:=coalesce(current_setting('faberio.quote_visit',true)='yes',false);
 elsif new.is_visit is distinct from old.is_visit then raise exception 'Proposta non modificabile';end if;
 if new.is_visit and (new.amount is distinct from 70 or not exists(select from faberio_access.job_options j where j.rid=new.request_id and j.allow_visit)) then raise exception 'Sopralluogo non autorizzato';end if;
 return new;
end $$;
create trigger check_visit before insert or update of is_visit,amount on public.offers for each row execute function faberio_access.check_visit();
create function public.propose_visit(p_request uuid,p_slots text[],p_notes text) returns uuid language plpgsql security invoker set search_path='' as $$
declare oid uuid;
begin
 perform set_config('faberio.quote_visit','yes',true);
 oid:=public.booking_offer(p_request,70,p_slots,p_notes);
 perform set_config('faberio.quote_visit','no',true);
 return oid;
end $$;
create function public.approve_visit(p_offer uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 if not exists(select from public.offers o join public.job_requests r on r.id=o.request_id where o.id=p_offer and o.is_visit and o.status='pending' and r.client_id=auth.uid() and o.amount=70) then raise exception 'Sopralluogo non disponibile';end if;
 insert into faberio_access.visit_consent(oid) values(p_offer) on conflict do nothing;
end $$;
create function public.job_context(p_ids uuid[]) returns jsonb language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_object_agg(r.id,jsonb_build_object('intent',j.intent,'visit',j.allow_visit,'photos',cardinality(j.photos),
 'threads',(select coalesce(jsonb_agg(to_jsonb(t)),'[]'::jsonb) from faberio_access.job_threads t where t.rid=r.id and (t.pro=auth.uid() or (r.client_id=auth.uid() and t.question is not null))),
 'mine',exists(select from public.offers o where o.request_id=r.id and o.pro_id=auth.uid() and o.is_visit))),'{}'::jsonb)
 from public.job_requests r left join faberio_access.job_options j on j.rid=r.id
 where r.id=any(p_ids) and r.service_code is null and (r.client_id=auth.uid() or (r.status in ('open','offers_received') and exists(select from public.profiles p join public.pro_profiles pp on pp.user_id=p.id where p.id=auth.uid() and p.pro_status='approved' and r.category=any(pp.categories))));
$$;
create function public.job_action(p_id uuid,p_action text,p_text text default null,p_pro uuid default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare owner_ uuid;
begin
 if not (public.job_context(array[p_id]) ? p_id::text) then raise exception 'Accesso negato';end if;
 select client_id into owner_ from public.job_requests where id=p_id;
 if p_action='photos' then return (select to_jsonb(photos) from faberio_access.job_options where rid=p_id);end if;
 if p_action in ('ask','reply') and (coalesce(length(trim(p_text)),0) not between 2 and 700 or p_text ~* '(@|https?:|www[.]|([0-9][[:space:]()+./-]*){7,}|\m(via|piazza|viale|codice|password|pin)\M)') then raise exception 'Scrivi da 2 a 700 caratteri senza recapiti, codici o indirizzi.';end if;
 if owner_=auth.uid() and p_action='reply' then
 update faberio_access.job_threads set answer=trim(p_text) where rid=p_id and pro=p_pro and question is not null and not declined;
 if not found then raise exception 'Domanda non disponibile';end if;
 elsif owner_<>auth.uid() and p_action in ('ask','decline','restore') then
 insert into faberio_access.job_threads(rid,pro,question,declined) values(p_id,auth.uid(),case when p_action='ask' then trim(p_text) end,p_action='decline')
 on conflict(rid,pro) do update set question=case when p_action='ask' then excluded.question else job_threads.question end,answer=case when p_action='ask' then null else job_threads.answer end,declined=excluded.declined;
 else raise exception 'Operazione non disponibile';end if;
 return 'true'::jsonb;
end $$;
revoke all on function faberio_access.check_visit(),public.propose_visit(uuid,text[],text),public.approve_visit(uuid),public.job_context(uuid[]),public.job_action(uuid,text,text,uuid) from public,anon;
grant execute on function public.propose_visit(uuid,text[],text),public.approve_visit(uuid),public.job_context(uuid[]),public.job_action(uuid,text,text,uuid) to authenticated;
CREATE OR REPLACE FUNCTION public.service_request(p_job jsonb, p_home jsonb, p_plan jsonb, p_code text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare rid uuid; pics text[]; img text;
begin
 if left(p_code,1)='h' and (p_home is null or coalesce(p_plan->>'access','arrange')='arrange' or (p_home->>'p_photos')::boolean is not true) then raise exception 'Verifica accesso e foto';end if;
 if left(p_code,1)='i' then raise exception 'Aggiorna la pagina e descrivi il lavoro.'; end if;
 perform set_config('faberio.service',p_code,true);
 rid:=public.booking_request(p_job,p_home,p_plan);
 perform set_config('faberio.service','',true);
 if p_code is null then
 pics:=array(select jsonb_array_elements_text(p_job->'photos'));
 if cardinality(pics)>3 then raise exception 'Massimo 3 foto';end if;
 foreach img in array pics loop
 if img is null or length(img) not between 40 and 600000 or left(img,26)<>'data:image/jpeg;base64,/9j' or substring(img from 24) ~ '[^a-zA-Z0-9+/=]' then raise exception 'Foto non valida';end if;
 end loop;
 insert into faberio_access.job_options values(rid,coalesce(p_job->>'intent','intervento'),coalesce((p_job->>'allow_visit')::boolean,false),pics);
 end if;
 return rid;
end $function$
;
CREATE OR REPLACE FUNCTION public.prepare_payment(p_offer_id uuid)
 RETURNS TABLE(payment_id uuid, amount_pro numeric, platform_fee numeric, total_amount numeric, currency text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_offer public.offers%rowtype; v_request public.job_requests%rowtype; v_pro public.pro_profiles%rowtype;
declare v_fee numeric(12,2); v_pro_fee numeric(12,2); v_vat numeric(12,2); v_payment uuid; rate integer; n integer; h numeric;
begin
  if auth.uid() is null then raise exception 'authentication required'; end if;
  select * into v_offer from public.offers where id=p_offer_id and status='pending';
  if not found or v_offer.amount is null or v_offer.amount<=0 then raise exception 'offerta non disponibile'; end if;
  select * into v_request from public.job_requests where id=v_offer.request_id and client_id=auth.uid() and status in ('open','offers_received');
  if not found then raise exception 'request not available'; end if;
  select pp.* into v_pro from public.pro_profiles pp join public.profiles p on p.id=pp.user_id
  where pp.user_id=v_offer.pro_id and p.pro_status='approved' and pp.stripe_account_id is not null
    and pp.stripe_charges_enabled and pp.stripe_payouts_enabled;
  if not found then raise exception 'pagamenti del professionista non ancora attivi'; end if;

  select p.formula,p.extra,p.hourly into rate,n,h from faberio_access.service_prices p where p.code=v_request.service_code;
  if not found then rate:=12;n:=0;h:=0;end if;
  if v_offer.is_visit then
    if not exists(select from faberio_access.visit_consent where oid=p_offer_id) then raise exception 'Conferma prima il sopralluogo a 99 €';end if;
    rate:=29;n:=0;h:=59;
  end if;
  if rate>20 then
    v_fee:=rate+n*round(h*0.03/1.03,2);
    v_pro_fee:=n*round(round(h/1.03,2)*0.20,2);
    v_vat:=n*round(round(round(h/1.03,2)*0.20,2)*0.22,2);
  else
    v_fee:=round(v_offer.amount*0.03,2);
    v_pro_fee:=round(v_offer.amount*rate/100,2);
    v_vat:=round(v_pro_fee*0.22,2);
  end if;
  insert into public.payments(request_id,offer_id,client_id,pro_id,amount_pro,platform_fee,total_amount,service_amount,pro_fee,pro_fee_vat,platform_fee_rate,formula,extra_hours,hourly)
  values(v_offer.request_id,v_offer.id,auth.uid(),v_offer.pro_id,v_offer.amount-v_pro_fee-v_vat,v_fee,v_offer.amount+v_fee,v_offer.amount,v_pro_fee,v_vat,case when rate>20 then 0 else 0.03 end,rate,n,h)
  on conflict(offer_id) do update set updated_at=now()
  returning id into v_payment;
  return query select p.id,p.amount_pro,p.platform_fee,p.total_amount,p.currency from public.payments p where p.id=v_payment;
end $function$
;
notify pgrst,'reload schema';