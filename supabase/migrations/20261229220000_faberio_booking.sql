-- Le tabelle restano in uno schema non esposto. Orari locali Europe/Rome.
create table faberio_access.booking_preferences(
 request_id uuid primary key references public.job_requests on delete cascade,
 mode text not null check(mode in ('flex','urgent','slots','stay','before','remote')),
 arrival date, departure date, access_kind text check(access_kind in ('smart','box','agency','delegate','present','arrange')),
 slots text[] not null,
 check (mode not in ('stay','before') or (arrival is not null and departure is not null and departure>=arrival))
);
create table faberio_access.booking_times(
 offer_id uuid primary key references public.offers on delete cascade,
 slots text[] not null, chosen text not null, proposed text, author uuid,
 revision integer not null default 0,
 check(cardinality(slots)>0)
);
alter table faberio_access.booking_preferences enable row level security;
alter table faberio_access.booking_times enable row level security;
revoke all on faberio_access.booking_preferences,faberio_access.booking_times from public,anon,authenticated;
grant insert,select on faberio_access.booking_preferences,faberio_access.booking_times to authenticated;
create policy pref_ins on faberio_access.booking_preferences for insert to authenticated with check(
 exists(select from public.job_requests r where r.id=request_id and r.client_id=auth.uid() and r.status='open'));
create policy pref_read on faberio_access.booking_preferences for select to authenticated using(
 exists(select from public.job_requests r where r.id=request_id and (r.client_id=auth.uid() or
 (r.status in ('open','offers_received') and exists(select from public.profiles p join public.pro_profiles pp on pp.user_id=p.id
 where p.id=auth.uid() and p.pro_status='approved' and pp.stripe_payouts_enabled and r.category=any(pp.categories))))));
create policy times_ins on faberio_access.booking_times for insert to authenticated with check(
 exists(select from public.offers o where o.id=offer_id and o.pro_id=auth.uid() and o.status='pending'));
create policy times_read on faberio_access.booking_times for select to authenticated using(
 exists(select from public.offers o where o.id=offer_id and (o.pro_id=auth.uid() or exists(
 select from public.job_requests r where r.id=o.request_id and r.client_id=auth.uid()))));

create function faberio_access.slot_span(t text) returns tstzrange language plpgsql stable set search_path='' as $$
declare a timestamp; b timestamp;
begin
 if t is null or t !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}T([01][0-9]|2[0-3]):[0-5][0-9]/([01][0-9]|2[0-3]):[0-5][0-9]$'
 then raise exception 'Fascia oraria non valida.';end if;
 a:=left(t,16)::timestamp; b:=(left(t,11)||right(t,5))::timestamp;
 if a>=b or ((a at time zone 'Europe/Rome') at time zone 'Europe/Rome')<>a
 or ((b at time zone 'Europe/Rome') at time zone 'Europe/Rome')<>b then raise exception 'Controlla inizio e fine.';end if;
 return tstzrange(a at time zone 'Europe/Rome',b at time zone 'Europe/Rome','[)');
end $$;

create function public.booking_request(p_job jsonb,p_home jsonb,p_plan jsonb)
returns uuid language plpgsql security invoker set search_path='' as $$
declare rid uuid; m text:=p_plan->>'mode'; a date:=(p_plan->>'arrival')::date; b date:=(p_plan->>'departure')::date;
 slots text[]:=array(select jsonb_array_elements_text(p_plan->'slots')); t text; k text:=p_plan->>'access';
 deadline date:=(p_home->>'p_deadline')::date;
begin
 if auth.uid() is null or (p_home is not null) is distinct from (m in ('stay','before','remote')) or
 (m='slots' and cardinality(slots)=0) or (m='before' and (deadline is null or deadline>=a or k is null or k='arrange')) or
 (m='stay' and b<(now() at time zone 'Europe/Rome')::date) then raise exception 'Verifica disponibilità e accesso.';end if;
 foreach t in array slots loop
 if lower(faberio_access.slot_span(t))<=now() or (m='stay' and left(t,10)::date not between a and b) or left(t,10)::date>deadline
 then raise exception 'Verifica le fasce orarie.';end if;
 end loop;
 if p_home is not null then
 rid:=public.create_second_home_request(p_home->>'p_category',p_home->>'p_description',p_home->>'p_municipality',
 p_home->>'p_postal_code',(p_home->>'p_urgent')::boolean,p_home->>'p_presence',null,null,null,p_home->>'p_holder',
 deadline,(p_home->>'p_photos')::boolean,p_home->>'p_property_address',p_home->>'p_contact_name',p_home->>'p_contact_phone');
 else
 insert into public.job_requests(client_id,category,description,municipality,postal_code,urgent)
 values(auth.uid(),p_job->>'category',p_job->>'description',p_job->>'municipality',p_job->>'postal_code',(p_job->>'urgent')::boolean) returning id into rid;
 end if;
 insert into faberio_access.booking_preferences values(rid,m,a,b,k,slots);
 return rid;
end $$;

create function public.booking_offer(p_request uuid,p_amount numeric,p_slots text[],p_notes text)
returns uuid language plpgsql security invoker set search_path='' as $$
declare oid uuid; t text;
begin
 if auth.uid() is null or coalesce(cardinality(p_slots),0)=0 or p_amount is null or p_amount<1 then raise exception 'Verifica importo e orari.';end if;
 foreach t in array p_slots loop
 if lower(faberio_access.slot_span(t))<=now() then raise exception 'La data è passata.';end if;
 end loop;
 insert into public.offers(request_id,pro_id,type,amount,first_availability,notes)
 values(p_request,auth.uid(),'offerta',p_amount,lower(faberio_access.slot_span(p_slots[1])),p_notes) returning id into oid;
 insert into faberio_access.booking_times(offer_id,slots,chosen) values(oid,p_slots,p_slots[1]);
 return oid;
end $$;

create view faberio_access.current_bookings with (security_invoker=true) as
 select r.id rid,r.client_id,o.pro_id,o.id oid,r.category,r.municipality,b.revision,b.author,b.proposed,
 coalesce(b.chosen,to_char(o.first_availability at time zone 'Europe/Rome','YYYY-MM-DD"T"HH24:MI')||'/'||
 to_char(least((o.first_availability at time zone 'Europe/Rome')+interval '1 minute',date_trunc('day',o.first_availability at time zone 'Europe/Rome')+interval '23 hours 59 minutes'),'HH24:MI')) slot,
 b.offer_id is null legacy,o.first_availability
 from public.job_requests r join public.offers o on o.request_id=r.id left join faberio_access.booking_times b on b.offer_id=o.id
 where r.status in ('accepted','in_progress') and o.status='accepted' and exists(
 select from public.payments pay where pay.request_id=r.id and pay.offer_id=o.id and pay.pro_id=o.pro_id and pay.client_id=r.client_id and pay.status='paid' and pay.paid_at is not null);

revoke all on faberio_access.current_bookings from public,anon,authenticated;
create function faberio_access.my_calendar() returns jsonb language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('id',oid,'role',case when auth.uid()=client_id then 'client' else 'pro' end,
 'slot',slot,'move',proposed,'revision',coalesce(revision,0),'legacy',legacy,
 'by',case when author=client_id then 'client' else 'pro' end,'category',category,'town',municipality)),'[]'::jsonb)
 from faberio_access.current_bookings where auth.uid() in (client_id,pro_id) and (not legacy or first_availability is not null)
$$;
create function public.booking_overview(p_ids uuid[]) returns jsonb language sql stable security invoker set search_path='' as $$
 select jsonb_build_object(
 'agenda',faberio_access.my_calendar(),
 'prefs',coalesce((select jsonb_object_agg(p.request_id,jsonb_build_object('mode',p.mode,'slots',p.slots,
 'arrival',case when p.mode='stay' then p.arrival end,'departure',case when p.mode='stay' then p.departure end,
 'access',p.access_kind,'deadline',s.deadline)) from faberio_access.booking_preferences p left join faberio_access.second_homes s on s.request_id=p.request_id
 where p.request_id=any(p_ids)),'{}'::jsonb),
 'mine',coalesce((select jsonb_object_agg(o.request_id,b.slots) from public.offers o join faberio_access.booking_times b on b.offer_id=o.id
 where o.request_id=any(p_ids) and o.pro_id=auth.uid() and o.status='pending'),'{}'::jsonb),
 'times',coalesce((select jsonb_object_agg(o.id,jsonb_build_object('slots',b.slots,'chosen',b.chosen)) from public.offers o join faberio_access.booking_times b on b.offer_id=o.id
 where o.request_id=any(p_ids)),'{}'::jsonb))
$$;
create function faberio_access.ensure_available(original_id uuid,c uuid,p uuid,t text) returns void language plpgsql set search_path='' as $$
declare span tstzrange:=faberio_access.slot_span(t);
begin
 if lower(span)<=now() then raise exception 'La data è passata.';end if;
 perform pg_advisory_xact_lock(hashtextextended(least(c,p)::text,0));
 perform pg_advisory_xact_lock(hashtextextended(greatest(c,p)::text,0));
 if exists(select from faberio_access.current_bookings a where a.oid<>original_id
 and (a.client_id in (c,p) or a.pro_id in (c,p))
 and case when a.legacy then span @> a.first_availability else span && faberio_access.slot_span(a.slot) end)
 then raise exception 'Sovrapposizione con un appuntamento confermato. Scegli un’altra fascia.'; end if;
end $$;

create function public.booking_select(p_offer uuid,p_slot text) returns boolean language plpgsql security definer set search_path='' as $$
declare item record;
begin
 select o.pro_id,r.client_id,b.chosen into item from public.offers o join public.job_requests r on r.id=o.request_id
 join faberio_access.booking_times b on b.offer_id=o.id
 where o.id=p_offer and r.client_id=auth.uid() and o.status='pending' and r.status in ('open','offers_received')
 and p_slot=any(b.slots) for update of b,r;
 if not found then raise exception 'Offerta non disponibile. Ricarica.';end if;
 if exists(select from public.payments where offer_id=p_offer and status in ('pending','paid','transferred') and p_slot<>item.chosen)
 then raise exception 'Pagamento già in corso. Controlla la richiesta.';end if;
 perform faberio_access.ensure_available(p_offer,item.client_id,item.pro_id,p_slot);
 update faberio_access.booking_times set chosen=p_slot where offer_id=p_offer;
 update public.offers set first_availability=lower(faberio_access.slot_span(p_slot)) where id=p_offer;
 return true;
end $$;

create function public.booking_change(p_offer uuid,p_revision integer,p_action text,p_slot text default null)
returns boolean language plpgsql security definer set search_path='' as $$
declare item record;actor uuid:=auth.uid(); next_slot text;
begin
 if actor is null then raise insufficient_privilege;end if;
 select * into item from faberio_access.current_bookings where oid=p_offer and actor in(client_id,pro_id);
 if not found then raise exception 'Appuntamento non disponibile.';end if;
 if item.legacy then
 insert into faberio_access.booking_times(offer_id,slots,chosen) values(p_offer,array[item.slot],item.slot) on conflict do nothing;
 end if;
 select * into item from faberio_access.current_bookings where oid=p_offer and actor in(client_id,pro_id);
 if not found or p_revision is distinct from item.revision then raise exception 'Aggiorna l’agenda e riprova.';end if;
 if p_action='move' and item.proposed is null and p_slot<>item.slot then
 perform faberio_access.ensure_available(p_offer,item.client_id,item.pro_id,p_slot);
 update faberio_access.booking_times set proposed=p_slot,author=actor,revision=revision+1 where offer_id=p_offer and revision=p_revision;
 elsif item.proposed is not null and
 ((p_action in ('accept','reject') and actor<>item.author) or (p_action='cancel' and actor=item.author)) then
 next_slot:=item.slot;
 if p_action='accept' then
 perform faberio_access.ensure_available(p_offer,item.client_id,item.pro_id,item.proposed);
 next_slot:=item.proposed;
 end if;
 update faberio_access.booking_times set chosen=next_slot,proposed=null,author=null,revision=revision+1 where offer_id=p_offer and revision=p_revision;
 else raise exception 'Azione non disponibile. Controlla l’orario e aggiorna l’agenda.';
 end if;
 if not found then raise exception 'Appuntamento modificato nel frattempo. Aggiorna l’agenda.';end if;
 if p_action='accept' then update public.offers set first_availability=lower(faberio_access.slot_span(next_slot)) where id=p_offer;end if;
 return true;
end $$;
revoke all on function faberio_access.ensure_available(uuid,uuid,uuid,text) from public,anon,authenticated;
revoke all on function faberio_access.my_calendar(),faberio_access.slot_span(text),public.booking_request(jsonb,jsonb,jsonb),
 public.booking_offer(uuid,numeric,text[],text),public.booking_overview(uuid[]),public.booking_select(uuid,text),public.booking_change(uuid,integer,text,text) from public,anon;
grant execute on function faberio_access.my_calendar(),faberio_access.slot_span(text),public.booking_request(jsonb,jsonb,jsonb),
 public.booking_offer(uuid,numeric,text[],text),public.booking_overview(uuid[]),public.booking_select(uuid,text),public.booking_change(uuid,integer,text,text) to authenticated;
