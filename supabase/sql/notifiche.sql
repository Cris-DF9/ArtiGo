alter table public.notifications add column job_id uuid references public.job_requests on delete cascade,add column payment_id uuid references public.payments on delete cascade,add column audience text default 'client',add column inactive boolean default false;
revoke all on public.notifications from anon,authenticated;
grant select,update(read_at) on public.notifications to authenticated;
create unique index notice_single_reminder on public.notifications(payment_id) where kind='reminder24';
create index notice_user_time on public.notifications(user_id,created_at desc);
create function faberio_jobs.notify_event() returns trigger language plpgsql security definer set search_path='' as $$
declare a text;b text;m text;k text;z text;city text;
begin
case tg_table_name
when 'job_requests' then
z:=('{"AG":"Agrigento e provincia","AL":"Alessandria e provincia","AN":"Ancona e provincia","AO":"Valle d’Aosta","AR":"Arezzo e provincia","AP":"Ascoli Piceno e provincia","AT":"Asti e provincia","AV":"Avellino e provincia","BA":"Bari e provincia","BT":"Barletta-Andria-Trani e provincia","BL":"Belluno e provincia","BN":"Benevento e provincia","BG":"Bergamo e provincia","BI":"Biella e provincia","BO":"Bologna e provincia","BZ":"Bolzano e provincia","BS":"Brescia e provincia","BR":"Brindisi e provincia","CA":"Cagliari e provincia","CL":"Caltanissetta e provincia","CB":"Campobasso e provincia","CE":"Caserta e provincia","CT":"Catania e provincia","CZ":"Catanzaro e provincia","CH":"Chieti e provincia","CO":"Como e provincia","CS":"Cosenza e provincia","CR":"Cremona e provincia","KR":"Crotone e provincia","CN":"Cuneo e provincia","EN":"Enna e provincia","FM":"Fermo e provincia","FE":"Ferrara e provincia","FI":"Firenze e provincia","FG":"Foggia e provincia","FC":"Forlì-Cesena e provincia","FR":"Frosinone e provincia","OT":"Gallura Nord-Est Sardegna e provincia","GE":"Genova e provincia","GO":"Gorizia e provincia","GR":"Grosseto e provincia","IM":"Imperia e provincia","IS":"Isernia e provincia","SP":"La Spezia e provincia","AQ":"L’Aquila e provincia","LT":"Latina e provincia","LE":"Lecce e provincia","LC":"Lecco e provincia","LI":"Livorno e provincia","LO":"Lodi e provincia","LU":"Lucca e provincia","MC":"Macerata e provincia","MN":"Mantova e provincia","MS":"Massa-Carrara e provincia","MT":"Matera e provincia","VS":"Medio Campidano e provincia","ME":"Messina e provincia","MI":"Milano e provincia","MO":"Modena e provincia","MB":"Monza e Brianza e provincia","NA":"Napoli e provincia","NO":"Novara e provincia","NU":"Nuoro e provincia","OG":"Ogliastra e provincia","OR":"Oristano e provincia","PD":"Padova e provincia","PA":"Palermo e provincia","PR":"Parma e provincia","PV":"Pavia e provincia","PG":"Perugia e provincia","PU":"Pesaro e Urbino e provincia","PE":"Pescara e provincia","PC":"Piacenza e provincia","PI":"Pisa e provincia","PT":"Pistoia e provincia","PN":"Pordenone e provincia","PZ":"Potenza e provincia","PO":"Prato e provincia","RG":"Ragusa e provincia","RA":"Ravenna e provincia","RC":"Reggio Calabria e provincia","RE":"Reggio Emilia e provincia","RI":"Rieti e provincia","RN":"Rimini e provincia","RM":"Roma e provincia","RO":"Rovigo e provincia","SA":"Salerno e provincia","SS":"Sassari e provincia","SV":"Savona e provincia","SI":"Siena e provincia","SR":"Siracusa e provincia","SO":"Sondrio e provincia","SU":"Sulcis Iglesiente e provincia","TA":"Taranto e provincia","TE":"Teramo e provincia","TR":"Terni e provincia","TO":"Torino e provincia","TP":"Trapani e provincia","TN":"Trento e provincia","TV":"Treviso e provincia","TS":"Trieste e provincia","UD":"Udine e provincia","VA":"Varese e provincia","VE":"Venezia e provincia","VB":"Verbano-Cusio-Ossola e provincia","VC":"Vercelli e provincia","VR":"Verona e provincia","VV":"Vibo Valentia e provincia","VI":"Vicenza e provincia","VT":"Viterbo e provincia"}'::jsonb)->>substring(new.municipality from '\(([A-Z]{2})\)$');
city:=trim(regexp_replace(new.municipality,'\s*\([A-Z]{2}\)$',''));
insert into public.notifications(user_id,job_id,audience,kind,title,body)
select p.user_id,new.id,'pro','job','Nuova richiesta nella tua zona',left(new.category,50)||coalesce(' · '||z,'')||'. Apri le richieste disponibili per i dettagli.'
from public.pro_profiles p join public.profiles u on u.id=p.user_id where u.pro_status='approved' and p.user_id<>new.client_id and new.category=any(p.categories)
and exists(select from unnest(p.service_areas) v where v=z or lower(regexp_replace(v,' e (dintorni|provincia)$',''))=lower(city));
when 'offers' then
insert into public.notifications(user_id,job_id,kind,title,body) select client_id,new.request_id,'offer',case when new.is_visit then 'Proposta di sopralluogo' else 'Hai ricevuto un’offerta' end,'Verifica prezzo e disponibilità prima di confermare.' from public.job_requests where id=new.request_id;
when 'visit_reports' then
insert into public.notifications(user_id,job_id,kind,title,body) select client_id,new.request_id,'report','Resoconto disponibile','Apri la richiesta per consultare il resoconto della visita.' from public.job_requests where id=new.request_id;
when 'booking_times' then
if new.revision is distinct from old.revision then
insert into public.notifications(user_id,job_id,audience,kind,title,body)
select case when auth.uid()=j.client_id then o.pro_id else j.client_id end,j.id,case when auth.uid()=j.client_id then 'pro' else 'client' end,'agenda','Appuntamento aggiornato','Apri l’agenda per verificare la data e le proposte di modifica.' from public.offers o join public.job_requests j on j.id=o.request_id where o.id=new.offer_id and o.status='accepted' and auth.uid() in(o.pro_id,j.client_id);
end if;
when 'job_threads' then
if new.answer is not null and (tg_op='INSERT' or new.answer is distinct from old.answer) then
insert into public.notifications(user_id,job_id,audience,kind,title,body) values(new.pro,new.rid,'pro','answer','Risposta del cliente','Apri la richiesta per leggere la risposta.');
elsif new.question is not null and (tg_op='INSERT' or new.question is distinct from old.question) then
insert into public.notifications(user_id,job_id,kind,title,body) select client_id,new.rid,'question','Domanda del professionista','Apri la richiesta per rispondere.' from public.job_requests where id=new.rid;
end if;
when 'payments' then
if new.status<>'paid' or new.case_opened_at is not null or new.release_started_at is not null then
 update public.notifications set inactive=true,read_at=coalesce(read_at,now()) where payment_id=new.id and kind in ('reminder24','finish') and not inactive;
end if;
if new.status is distinct from old.status then
 k:=new.status;
 case new.status
 when 'paid' then a:='Prenotazione confermata';b:='Nuovo incarico confermato';m:='Pagamento di prova ricevuto. Controlla l’appuntamento.';
 when 'transferred' then a:='Lavoro concluso';b:='Compenso sbloccato';m:=case when new.release_automatic then 'Sblocco automatico dopo 48 ore.' else 'Il cliente ha confermato il lavoro.' end||' Trasferimento di prova.';
 when 'failed' then a:='Pagamento non riuscito';m:='Controlla la richiesta per riprendere il pagamento.';
 when 'refunded','partially_refunded' then a:='Rimborso aggiornato';b:=a;m:='Controlla il pagamento di prova.';
 else return new;end case;
elsif new.case_opened_at is distinct from old.case_opened_at then
 k:='issue';a:='Segnalazione aperta';b:=a;m:='Sblocco sospeso. FABERio esaminerà la segnalazione.';
 insert into public.notifications(user_id,job_id,payment_id,audience,kind,title,body) select id,new.request_id,new.id,'admin','issue','Nuova segnalazione','Apri il pannello per esaminare la pratica.' from public.profiles where role='admin';
elsif new.case_closed_at is distinct from old.case_closed_at then k:='resolved';a:='Risposta di FABERio';b:=a;m:='Controlla la risposta. Lo sblocco automatico resta disattivato.';
elsif new.work_done_at is not null and old.work_done_at is null then
 k:='finish';a:='Il professionista ha terminato il lavoro';b:='Fine lavoro registrata';
 m:=case when new.case_opened_at is null then 'Conferma o segnala problemi entro il '||to_char((new.work_done_at+interval '48 hours') at time zone 'Europe/Rome','DD/MM/YYYY HH24:MI')||' (ora italiana). Poi scatta lo sblocco automatico.' else 'È necessaria la conferma manuale.' end;
else return new;end if;
insert into public.notifications(user_id,job_id,payment_id,audience,kind,title,body) values(new.client_id,new.request_id,new.id,'client',k,a,m);
if b is not null then insert into public.notifications(user_id,job_id,payment_id,audience,kind,title,body) values(new.pro_id,new.request_id,new.id,'pro',k,b,case when k='finish' then 'Il cliente può verificare il lavoro.' else m end);end if;
end case;return new;
end$$;
create trigger notice_event after insert on public.job_requests for each row execute function faberio_jobs.notify_event();
create trigger notice_event after insert on public.offers for each row execute function faberio_jobs.notify_event();
create trigger notice_event after update on public.payments for each row execute function faberio_jobs.notify_event();
create trigger notice_event after insert or update on faberio_access.visit_reports for each row execute function faberio_jobs.notify_event();
create trigger notice_event after update on faberio_access.booking_times for each row execute function faberio_jobs.notify_event();
create trigger notice_event after insert or update on faberio_access.job_threads for each row execute function faberio_jobs.notify_event();
create function faberio_jobs.remind() returns void language sql security definer set search_path='' as $$
 insert into public.notifications(user_id,job_id,payment_id,kind,title,body)
 select client_id,request_id,id,'reminder24','Promemoria · sblocco del compenso','Verifica il lavoro entro il '||to_char((work_done_at+interval '48 hours') at time zone 'Europe/Rome','DD/MM/YYYY HH24:MI')||' (ora italiana). Senza segnalazioni il compenso sarà sbloccato automaticamente.'
 from public.payments p where status='paid' and paid_at is not null and work_done_at<=now()-interval '24 hours' and work_done_at>now()-interval '48 hours'
 and case_opened_at is null and case_kind is null and release_started_at is null and stripe_payment_intent_id is not null and exists(select from public.job_requests where id=p.request_id and status='accepted')
 on conflict do nothing
$$;
revoke all on all functions in schema faberio_jobs from public,anon,authenticated;
create table faberio_jobs.push_keys(singleton boolean primary key default true check(singleton),pair jsonb not null,email_ready boolean default false);
create table faberio_jobs.devices(endpoint text primary key,sub jsonb not null,owner uuid references public.profiles(id) on delete cascade not null);
create index devices_owner on faberio_jobs.devices(owner);
create table faberio_jobs.deliveries(id uuid primary key default gen_random_uuid(),notice uuid unique references public.notifications(id) on delete cascade,ticket uuid unique,queued timestamptz default now(),attempts integer default 0,seen boolean default false,done boolean default false,rid bigint);
alter table faberio_jobs.devices enable row level security;
alter table faberio_jobs.push_keys enable row level security;
alter table faberio_jobs.deliveries enable row level security;
revoke all on faberio_jobs.devices,faberio_jobs.push_keys,faberio_jobs.deliveries from public,anon,authenticated;
create function public.push_public() returns text language sql stable security definer set search_path='' as $$select pair->>'publicKey' from faberio_jobs.push_keys$$;
create function public.set_alert_device(device jsonb,enabled boolean) returns void language plpgsql security definer set search_path='' as $$
declare ep text:=device->>'endpoint';u uuid:=auth.uid();
begin
 if u is null or ep is null then raise exception 'Accesso richiesto';end if;
 if not enabled then delete from faberio_jobs.devices where owner=u and endpoint=ep;return;end if;
 if ep !~ '^https://(fcm\.googleapis\.com|([a-z0-9-]+\.)*push\.apple\.com|([a-z0-9-]+\.)*push\.services\.mozilla\.com|([a-z0-9-]+\.)*notify\.windows\.com)/' or length(ep)>1700 or length(device::text)>2600 or coalesce(length(device#>>'{keys,p256dh}'),0)<60 or coalesce(length(device#>>'{keys,auth}'),0)<16 then raise exception 'Dispositivo non supportato';end if;
 if (select count(*) from faberio_jobs.devices where owner=u and endpoint<>ep)>=10 then raise exception 'Troppi dispositivi';end if;
 insert into faberio_jobs.devices(endpoint,sub,owner) values(ep,device,u) on conflict(endpoint) do update set sub=device,owner=u;
end$$;
create function faberio_jobs.queue_notice() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if exists(select from faberio_jobs.devices where owner=new.user_id) or exists(select from faberio_jobs.push_keys where email_ready) then
 insert into faberio_jobs.deliveries(notice) values(new.id);
 end if;
 return new;
end$$;
create trigger notice_delivery after insert on public.notifications for each row execute function faberio_jobs.queue_notice();
create function faberio_jobs.dispatch_alerts() returns integer language plpgsql security definer set search_path='' as $$
declare r record;token uuid;req bigint;n int:=0;
begin
 perform faberio_jobs.remind();
 delete from faberio_jobs.deliveries where queued<now()-interval '2 days';
 for r in select id from faberio_jobs.deliveries where not done and attempts<4 and (ticket is null or queued<now()-interval '4 minutes') order by queued limit 25 for update skip locked loop
 token:=gen_random_uuid();
 select net.http_post(url:='https://vysvbfwwcckrnnphtprq.supabase.co/functions/v1/faberio-alerts',body:=jsonb_build_object('ticket',token),timeout_milliseconds:=30000) into req;
 update faberio_jobs.deliveries set ticket=token,queued=now(),seen=false,rid=req,attempts=attempts+1 where id=r.id;n:=n+1;
 end loop;
 return n;
end$$;
create function public.claim_alert(token uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare k uuid;n public.notifications;
begin
 update faberio_jobs.deliveries set seen=true where ticket=token and not seen and not done and queued>now()-interval '2 minutes' returning notice into k;
 if not found then return null;end if;
 if k is null then return '{"probe":true}'::jsonb;end if;
 select * into n from public.notifications where id=k;
 if not found or n.inactive or (n.kind in ('finish','reminder24') and not exists(select from public.payments p where p.id=n.payment_id and p.status='paid' and p.case_opened_at is null and p.release_started_at is null and p.work_done_at+interval '48 hours'>now())) then return '{"skip":true}'::jsonb;end if;
 return jsonb_build_object('id',n.id,'kind',n.kind,'title',n.title,'body',n.body,'pair',(select pair from faberio_jobs.push_keys),'devices',(select jsonb_agg(sub) from faberio_jobs.devices where owner=n.user_id),'email',(select email from auth.users where id=n.user_id and email_confirmed_at is not null),'ttl',case when n.kind in ('finish','reminder24') then (select greatest(0,floor(extract(epoch from (work_done_at+interval '48 hours'-now())))) from public.payments where id=n.payment_id) else 3600 end);
end$$;
create function public.finish_alert(token uuid,ok boolean,expired text[],keys_in jsonb default null,mail_ok boolean default false) returns void language plpgsql security definer set search_path='' as $$
declare k uuid;
begin
 update faberio_jobs.deliveries set done=ok where ticket=token and seen and not done returning notice into k;
 if not found then return;end if;
 if k is null and keys_in is not null then
 insert into faberio_jobs.push_keys(pair,email_ready) values(keys_in,mail_ok) on conflict(singleton) do update set email_ready=mail_ok;
 else delete from faberio_jobs.devices where endpoint=any(expired) and owner=(select user_id from public.notifications where id=k);end if;
end$$;
revoke all on all functions in schema faberio_jobs from public,anon,authenticated;
revoke all on function public.claim_alert(uuid),public.finish_alert(uuid,boolean,text[],jsonb,boolean),public.push_public(),public.set_alert_device(jsonb,boolean) from public,anon,authenticated;
grant execute on function public.claim_alert(uuid),public.finish_alert(uuid,boolean,text[],jsonb,boolean) to service_role;
grant execute on function public.push_public(),public.set_alert_device(jsonb,boolean) to authenticated;
select cron.schedule('faberio-notifiche','* * * * *','select faberio_jobs.dispatch_alerts()');