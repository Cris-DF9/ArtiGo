begin;
select set_config('test.c',gen_random_uuid()::text,true),set_config('test.p',gen_random_uuid()::text,true);
insert into auth.users(id,email,raw_user_meta_data) select uid,uid::text||'@example.invalid','{"full_name":"Test Booking"}'::jsonb from (values(current_setting('test.c')::uuid),(current_setting('test.p')::uuid)) as t(uid);
insert into public.profiles(id) values(current_setting('test.c')::uuid),(current_setting('test.p')::uuid) on conflict do nothing;
update public.profiles set pro_status='approved',role='pro' where id=current_setting('test.p')::uuid;
insert into public.pro_profiles(user_id,categories,stripe_payouts_enabled) values(current_setting('test.p')::uuid,array['Elettricista'],true) on conflict(user_id) do update set categories=array['Elettricista'],stripe_payouts_enabled=true;
update public.pro_profiles set stripe_charges_enabled=true,stripe_account_id='acct_test' where user_id=current_setting('test.p')::uuid;
set local role authenticated;
select set_config('request.jwt.claim.sub',current_setting('test.c'),true);
select set_config('test.r',public.service_request('{}','{"p_category":"Elettricista","p_description":"Controllo generale · 89 € · Controllo visivo di porte e finestre, umidità e perdite visibili.","p_municipality":"Jesolo","p_urgent":false,"p_presence":"remote","p_holder":"none","p_deadline":"2035-05-07","p_photos":true,"p_property_address":"Solo test"}','{"mode":"before","access":"smart","arrival":"2035-05-08","departure":"2035-05-15","slots":["2035-05-04T17:30/19:00"]}','h0')::text,true);
select public.service_request('{"category":"Elettricista","description":"Test prova ordinaria","municipality":"Jesolo","urgent":false}',null,'{"mode":"slots","slots":["2035-05-06T09:00/11:00","2035-05-07T10:00/11:00"]}','m0');
select set_config('test.free',public.service_request('{"category":"Elettricista","description":"Test libero","municipality":"Jesolo","urgent":false}',null,'{"mode":"flex","slots":[]}',null)::text,true);
select set_config('request.jwt.claim.sub',current_setting('test.p'),true);
select set_config('test.freeOffer',public.booking_offer(current_setting('test.free')::uuid,100,array['2035-05-04T17:30/19:00'],null)::text,true);
select set_config('request.jwt.claim.sub',current_setting('test.c'),true);
do $$begin
 if not exists(select from public.prepare_payment(current_setting('test.freeOffer')::uuid) where amount_pro=85.36 and platform_fee=3 and total_amount=103) then raise exception 'split libero';end if;
end$$;
select set_config('request.jwt.claim.sub',current_setting('test.p'),true);
do $$begin if public.booking_overview(array[current_setting('test.r')::uuid])->'prefs'->current_setting('test.r')->>'access' is distinct from 'smart' then raise exception 'test pref'; end if;end$$;
do $$begin
 begin perform public.booking_offer(current_setting('test.r')::uuid,95,array['2035-05-04T17:30/19:00'],null);raise exception 'price changed';exception when others then if sqlerrm<>'Importo diverso dal catalogo' then raise;end if;end;
end $$;
select set_config('test.o',public.booking_offer(current_setting('test.r')::uuid,86.41,array['2035-05-04T17:30/19:00','2035-05-05T09:00/10:00'],null)::text,true);
select set_config('request.jwt.claim.sub',current_setting('test.c'),true);
select public.booking_select(current_setting('test.o')::uuid,'2035-05-05T09:00/10:00');
do $$begin if (select total_amount from public.prepare_payment(current_setting('test.o')::uuid)) is distinct from 89 then raise exception 'prezzo checkout';end if;end$$;
reset role;
update public.offers set status='accepted' where id=current_setting('test.o')::uuid;
update public.job_requests set status='accepted' where id=current_setting('test.r')::uuid;
update public.payments set status='paid',paid_at=now() where offer_id=current_setting('test.o')::uuid;
set local role authenticated;

select set_config('request.jwt.claim.sub',current_setting('test.p'),true);
do $$begin if public.assigned_service_codes()->>current_setting('test.r') is distinct from 'h0' then raise exception 'missing code';end if;end$$;
select public.visit_report(current_setting('test.r')::uuid,'Prova',array['data:image/jpeg;base64,/9j/AAAAAAAAAAAAAAA=']);
select set_config('request.jwt.claim.sub',current_setting('test.c'),true);
do $$begin if public.visit_report(current_setting('test.r')::uuid)->>'summary' is distinct from 'Prova' then raise exception 'missing';end if;end$$;
select set_config('request.jwt.claim.sub',gen_random_uuid()::text,true);
do $$begin
 begin perform public.visit_report(current_setting('test.r')::uuid);raise exception 'leak';exception when others then if sqlerrm<>'Accesso non disponibile' then raise;end if;end;
end $$;
reset role;
do $$begin if exists(select from faberio_access.service_prices where code<>'h5' and round(total/1.03,2)+round(round(total/1.03,2)*.03,2)<>total) then raise exception 'round';end if;end$$;
do $$begin
 if not exists(select from public.payments where offer_id=current_setting('test.o')::uuid and service_amount=86.41 and amount_pro=73.76 and pro_fee=10.37 and pro_fee_vat=2.28 and platform_fee=2.59 and total_amount=89) then raise exception 'split';end if;
end$$;
select 'OK' as services;

rollback;
