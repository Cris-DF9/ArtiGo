-- Da provare su un ambiente separato. Non aggiungere faberio_access agli schemi API.
begin;

create schema faberio_access;
revoke all on schema faberio_access from public, anon, authenticated;
grant usage on schema faberio_access to authenticated, service_role;

-- Una riga indica una seconda casa. Nessun campo nuovo nelle richieste ordinarie.
create table faberio_access.second_homes (
  request_id uuid primary key references public.job_requests(id) on delete cascade,
  presence text not null check (presence in ('present', 'remote', 'undecided')),
  available_on date,
  available_from time(0),
  available_to time(0),
  holder text not null check (holder in ('none', 'delegate', 'agency')),
  deadline date,
  photos boolean not null,
  constraint consistent_slot check (
    (available_on is null and available_from is null and available_to is null) or
    (available_on is not null and available_from is not null and available_to is not null
      and available_from < available_to and available_to < time '24:00')
  ),
  constraint realistic_deadline check (deadline >= available_on)
);
create table faberio_access.entry_contacts (
  request_id uuid primary key references faberio_access.second_homes(request_id) on delete cascade,
  property_address text not null check (length(btrim(property_address)) between 4 and 140),
  contact_name text,
  contact_phone text,
  constraint complete_contact check (
    (contact_name is null and contact_phone is null) or
    (contact_name is not null and length(btrim(contact_name)) between 2 and 80
      and contact_phone is not null and contact_phone ~ '^[+]?[0-9() .-]{6,30}$'
      and length(regexp_replace(contact_phone, '[^0-9]', '', 'g')) between 6 and 15)
  )
);
alter table faberio_access.second_homes enable row level security;
alter table faberio_access.entry_contacts enable row level security;
revoke all on all tables in schema faberio_access from public, anon, authenticated;
grant select, insert on faberio_access.second_homes, faberio_access.entry_contacts to authenticated;

-- L'attuale RLS sulle richieste non consente ai professionisti di leggere quelle
-- assegnate. Centralizziamo l'eccezione già prevista per i propri incarichi.
-- Nessun ID del professionista è accettato come parametro.
create function faberio_access.my_accepted_jobs()
returns table(request_id uuid, category text, description text, municipality text, postal_code text,
              client_name text, client_phone text, client_address text, first_availability timestamptz)
language sql stable security definer set search_path = '' as $$
  select r.id, r.category, r.description, r.municipality, r.postal_code,
         case when s.holder is null or s.holder = 'none' then c.full_name end,
         case when s.holder is null or s.holder = 'none' then c.phone end,
         case when s.request_id is null then c.address else a.property_address end,
         o.first_availability
  from public.offers o
  join public.job_requests r on r.id = o.request_id
  join public.profiles c on c.id = r.client_id
  join public.profiles pro on pro.id = o.pro_id
  left join faberio_access.second_homes s on s.request_id = r.id
  left join faberio_access.entry_contacts a on a.request_id = s.request_id
  where auth.uid() is not null and o.pro_id = auth.uid() and o.status = 'accepted'
    and (
      (s.request_id is null and r.status = 'accepted')
      or (s.request_id is not null and r.status in ('accepted','in_progress')
          and pro.pro_status = 'approved'
          and exists (
            select 1 from public.payments pay
            where pay.request_id = r.id and pay.offer_id = o.id
              and pay.pro_id = o.pro_id and pay.client_id = r.client_id
              and pay.status = 'paid' and pay.paid_at is not null
          ))
    )
  order by r.updated_at desc
$$;
revoke all on function faberio_access.my_accepted_jobs() from public, anon, authenticated;
grant execute on function faberio_access.my_accepted_jobs() to authenticated, service_role;

-- Stessa firma per i client già in uso. Mai l'indirizzo di residenza per la seconda casa.
create or replace function public.get_accepted_job_contacts()
returns table(request_id uuid, category text, description text, municipality text, postal_code text,
              client_name text, client_phone text, client_address text, first_availability timestamptz)
language sql stable security invoker set search_path = '' as $$
  select * from faberio_access.my_accepted_jobs()
$$;
revoke all on function public.get_accepted_job_contacts() from public, anon;
grant execute on function public.get_accepted_job_contacts() to authenticated, service_role;

create policy home_insert on faberio_access.second_homes for insert to authenticated
  with check (exists (select 1 from public.job_requests r
    where r.id = request_id and r.client_id = (select auth.uid()) and r.status = 'open'));
create policy contact_insert on faberio_access.entry_contacts for insert to authenticated
  with check (exists (
    select 1 from public.job_requests r join faberio_access.second_homes s on s.request_id = r.id
    where r.id = entry_contacts.request_id and r.client_id = (select auth.uid()) and r.status = 'open'
      and (s.holder = 'none') = (entry_contacts.contact_name is null)
  ));

-- In fase di offerta solo i dati organizzativi, per i professionisti già abilitati
-- a vedere la richiesta. I contatti hanno una policy distinta e più restrittiva.
create policy home_read on faberio_access.second_homes for select to authenticated using (
  exists (
    select 1 from public.job_requests r
    where r.id = second_homes.request_id and (
      r.client_id = (select auth.uid()) or (
        r.status in ('open','offers_received') and exists (
          select 1 from public.profiles p join public.pro_profiles pp on pp.user_id = p.id
          where p.id = (select auth.uid()) and p.pro_status = 'approved'
            and pp.stripe_payouts_enabled and r.category = any(pp.categories)
        )
      )
    )
  ) or request_id in (select j.request_id from faberio_access.my_accepted_jobs() j)
);
create policy contact_read on faberio_access.entry_contacts for select to authenticated using (
  exists (select 1 from public.job_requests r
    where r.id = entry_contacts.request_id and r.client_id = (select auth.uid()))
  or request_id in (select j.request_id from faberio_access.my_accepted_jobs() j)
);

-- Gli orari sono locali all'immobile, in Italia. Una fascia tutta nulla significa
-- "da concordare". Se una delle tre scritture fallisce, Postgres annulla anche le altre.
create function public.create_second_home_request(
  p_category text, p_description text, p_municipality text, p_postal_code text, p_urgent boolean,
  p_presence text, p_available_on date, p_available_from time, p_available_to time,
  p_holder text, p_deadline date, p_photos boolean, p_property_address text,
  p_contact_name text, p_contact_phone text
) returns uuid language plpgsql security invoker set search_path = '' as $$
declare
  actor uuid := auth.uid();
  rid uuid;
  local_now timestamp := statement_timestamp() at time zone 'Europe/Rome';
  listing text := concat_ws(' ',p_municipality,p_description);
begin
  if actor is null then raise insufficient_privilege; end if;
  if p_category is null or p_category not in
      ('Elettricista','Idraulico','Fabbro','Falegname','Cartongessista','Giardiniere','Edilizia')
    or coalesce(length(btrim(p_description)),0) not between 1 and 3000
    or coalesce(length(btrim(p_municipality)),0) not between 1 and 100
    or (p_postal_code is not null and p_postal_code !~ '^[0-9]{5}$') then
    raise exception 'Verifica categoria, descrizione, Comune e CAP.';
  end if;
  if listing ~* '(@|https?:|www[.]|([0-9][[:space:]()+./-]*){7,}|\m(via|piazza|viale|vicolo|largo|contrada|corso|piazzale)[[:space:]]+[^[:space:]]+|\m(pin|codice|cassettina|keybox|password)\M)'
    or (length(btrim(p_property_address)) >= 4 and strpos(lower(listing),lower(btrim(p_property_address))) > 0)
    or (p_contact_name is not null and length(btrim(p_contact_name)) >= 3
        and strpos(lower(listing),lower(btrim(p_contact_name))) > 0) then
    raise exception 'Rimuovi dati di accesso, indirizzi e recapiti dai campi visibili.';
  end if;
  if concat_ws(' ',p_property_address,p_contact_name) ~* '\m(pin|codice|password|keybox|cassettina)\M' then
    raise exception 'Rimuovi le istruzioni per le chiavi e i codici di accesso.';
  end if;
  if p_available_on < local_now::date or p_deadline < local_now::date
    or (p_available_on = local_now::date and p_available_to <= local_now::time)
    or not isfinite(p_available_on) or not isfinite(p_deadline) then
    raise exception 'Scegli una disponibilità e una scadenza valide.';
  end if;
  if (p_holder = 'none' and (p_contact_name is not null or p_contact_phone is not null))
    or (p_holder <> 'none' and (p_contact_name is null or p_contact_phone is null)) then
    raise exception 'Verifica i dati del referente.';
  end if;

  insert into public.job_requests(client_id,category,description,municipality,postal_code,urgent)
    values (actor,p_category,btrim(p_description),btrim(p_municipality),p_postal_code,p_urgent)
    returning id into rid;
  insert into faberio_access.second_homes
    (request_id,presence,available_on,available_from,available_to,holder,deadline,photos)
    values (rid,p_presence,p_available_on,p_available_from,p_available_to,p_holder,p_deadline,p_photos);
  insert into faberio_access.entry_contacts(request_id,property_address,contact_name,contact_phone)
    values (rid,btrim(p_property_address),btrim(p_contact_name),btrim(p_contact_phone));
  return rid;
end $$;

create function public.get_second_home_details(p_request_ids uuid[])
returns table(request_id uuid, presence text, available_on date, available_from time, available_to time,
              holder text, deadline date, photos boolean, property_address text, contact_name text, contact_phone text)
language sql stable security invoker set search_path = '' as $$
  select s.request_id, s.presence, s.available_on, s.available_from, s.available_to,
         s.holder, s.deadline, s.photos, a.property_address, a.contact_name, a.contact_phone
  from faberio_access.second_homes s
  left join faberio_access.entry_contacts a on a.request_id = s.request_id
  where s.request_id = any(p_request_ids)
$$;
revoke all on function public.create_second_home_request(text,text,text,text,boolean,text,date,time,time,text,date,boolean,text,text,text)
  from public, anon, authenticated;
grant execute on function public.create_second_home_request(text,text,text,text,boolean,text,date,time,time,text,date,boolean,text,text,text)
  to authenticated;
revoke all on function public.get_second_home_details(uuid[]) from public, anon, authenticated;
grant execute on function public.get_second_home_details(uuid[]) to authenticated;
commit;
