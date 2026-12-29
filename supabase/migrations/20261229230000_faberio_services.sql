alter table public.job_requests add column service_code text;
create table faberio_access.service_prices(code text primary key, total numeric not null, trade text not null);
insert into faberio_access.service_prices values ('m0',79,'Elettricista'),('m1',109,'Elettricista'),('m2',89,'Idraulico'),('m3',139,'Idraulico'),('m4',119,'Idraulico'),('m5',79,'Elettricista'),('m6',79,'Idraulico'),('m7',129,'Elettricista'),('m8',99,'Elettricista'),('m9',79,'Elettricista'),('m10',79,'Elettricista'),('m11',109,'Fabbro'),('h0',89,''),('h1',109,''),('h2',89,''),('h3',99,''),('h4',149,''),('h5',159,'');
alter table faberio_access.service_prices enable row level security;
alter table public.job_requests add constraint service_key foreign key(service_code) references faberio_access.service_prices;
create function faberio_access.tag_job() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_op='UPDATE' then
 if new.service_code is distinct from old.service_code then raise exception 'Servizio non modificabile';end if;
 else
 new.service_code:=nullif(current_setting('faberio.service',true),'');
 if new.service_code is not null and not exists(select from faberio_access.service_prices where code=new.service_code and (trade='' or trade=new.category)) then raise exception 'Servizio non valido';end if;
 end if;
 return new;
end $$;
create trigger tag_job before insert or update of service_code on public.job_requests for each row execute function faberio_access.tag_job();
create function public.service_request(p_job jsonb,p_home jsonb,p_plan jsonb,p_code text)
returns uuid language plpgsql security invoker set search_path='' as $$
declare rid uuid;
begin
 if left(p_code,1)='h' and (p_home is null or coalesce(p_plan->>'access','arrange')='arrange' or (p_home->>'p_photos')::boolean is not true) then raise exception 'Verifica accesso e foto';end if;
 perform set_config('faberio.service',p_code,true);
 rid:=public.booking_request(p_job,p_home,p_plan);
 perform set_config('faberio.service','',true);
 return rid;
end $$;
create function faberio_access.service_price_guard() returns trigger language plpgsql security definer set search_path='' as $$
declare price numeric; code_ text;
begin
 if tg_op='UPDATE' and new.request_id is distinct from old.request_id then raise exception 'Richiesta non modificabile';end if;
 select p.total,p.code into price,code_ from public.job_requests r join faberio_access.service_prices p on r.service_code=p.code where r.id=new.request_id;
 if found and (new.amount is null or new.amount<round(price/1.10,2) or (code_<>'h5' and new.amount<>round(price/1.10,2))) then raise exception 'Importo diverso dal catalogo';end if;
 return new;
end $$;
create trigger service_price_guard before insert or update of request_id,amount on public.offers for each row execute function faberio_access.service_price_guard();
create table faberio_access.visit_reports(request_id uuid primary key references public.job_requests on delete cascade, summary text not null, photos text[] not null,created_at timestamptz default now());
alter table faberio_access.visit_reports enable row level security;
create function public.visit_report(p_id uuid,p_text text default null,p_images text[] default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare owner_ uuid; pro_ uuid; img text; item jsonb;
begin
 select r.client_id,o.pro_id into owner_,pro_ from public.job_requests r join public.offers o on o.request_id=r.id join public.payments p on p.offer_id=o.id and p.request_id=r.id and p.pro_id=o.pro_id and p.client_id=r.client_id where r.id=p_id and r.service_code like 'h%' and p.status in ('paid','transferred') and p.paid_at is not null and auth.uid() in (r.client_id,o.pro_id);
 if not found then raise exception 'Accesso non disponibile';end if;
 if p_text is not null then
 if pro_<>auth.uid() or not exists(select from faberio_access.my_accepted_jobs() j where j.request_id=p_id) or length(trim(p_text)) not between 3 and 3000 or coalesce(cardinality(p_images),0) not between 1 and 5 then raise exception 'Verifica incarico, resoconto e foto';end if;
 foreach img in array p_images loop
 if img is null or length(img) not between 40 and 800000 or left(img,26)<>'data:image/jpeg;base64,/9j' or substring(img from 24) ~ '[^a-zA-Z0-9+/=]' then raise exception 'Foto non valida';end if;
 end loop;
 insert into faberio_access.visit_reports(request_id,summary,photos) values(p_id,trim(p_text),p_images);
 end if;
 select jsonb_build_object('summary',summary,'photos',photos) into item from faberio_access.visit_reports where request_id=p_id;
 return item;
end $$;
revoke all on function public.service_request(jsonb,jsonb,jsonb,text), public.visit_report(uuid,text,text[]),faberio_access.tag_job(),faberio_access.service_price_guard() from public,anon,authenticated;
grant execute on function public.service_request(jsonb,jsonb,jsonb,text),public.visit_report(uuid,text,text[]) to authenticated;
notify pgrst,'reload schema';
create function public.assigned_service_codes() returns jsonb language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_object_agg(r.id,r.service_code),'{}'::jsonb) from faberio_access.my_accepted_jobs() a join public.job_requests r on r.id=a.request_id;
$$;
revoke all on function public.assigned_service_codes() from public,anon;
grant execute on function public.assigned_service_codes() to authenticated;
