begin;
select set_config('test.c',gen_random_uuid()::text,true),set_config('test.p',gen_random_uuid()::text,true);
insert into auth.users(id,email,raw_user_meta_data) select uid,uid::text||'@example.invalid','{"full_name":"Test Booking"}'::jsonb from (values(current_setting('test.c')::uuid),(current_setting('test.p')::uuid)) as t(uid);
insert into public.profiles(id) values(current_setting('test.c')::uuid),(current_setting('test.p')::uuid) on conflict do nothing;
update public.profiles set pro_status='approved',role='pro' where id=current_setting('test.p')::uuid;
insert into public.pro_profiles(user_id,categories,stripe_payouts_enabled) values(current_setting('test.p')::uuid,array['Elettricista'],true) on conflict(user_id) do update set categories=array['Elettricista'],stripe_payouts_enabled=true;
set local role authenticated;
select set_config('request.jwt.claim.sub',current_setting('test.c'),true);
select set_config('test.r',public.booking_request('{}','{"p_category":"Elettricista","p_description":"Controllo luci","p_municipality":"Jesolo","p_urgent":false,"p_presence":"remote","p_holder":"none","p_deadline":"2035-05-07","p_photos":true,"p_property_address":"Solo test"}','{"mode":"before","access":"smart","arrival":"2035-05-08","departure":"2035-05-15","slots":["2035-05-04T17:30/19:00"]}')::text,true);
select public.booking_request('{"category":"Elettricista","description":"Test prova ordinaria","municipality":"Jesolo","urgent":false}',null,'{"mode":"slots","slots":["2035-05-06T09:00/11:00","2035-05-07T10:00/11:00"]}');
select set_config('request.jwt.claim.sub',current_setting('test.p'),true);
do $$begin if public.booking_overview(array[current_setting('test.r')::uuid])->'prefs'->current_setting('test.r')->>'access' is distinct from 'smart' then raise exception 'test pref'; end if;end$$;
select set_config('test.o',public.booking_offer(current_setting('test.r')::uuid,100,array['2035-05-04T17:30/19:00','2035-05-05T09:00/10:00'],null)::text,true);
select set_config('request.jwt.claim.sub',current_setting('test.c'),true);
select public.booking_select(current_setting('test.o')::uuid,'2035-05-05T09:00/10:00');
reset role;
update public.offers set status='accepted' where id=current_setting('test.o')::uuid;
update public.job_requests set status='accepted' where id=current_setting('test.r')::uuid;
insert into public.payments(request_id,offer_id,client_id,pro_id,amount_pro,platform_fee,total_amount,status,paid_at) values(current_setting('test.r')::uuid,current_setting('test.o')::uuid,current_setting('test.c')::uuid,current_setting('test.p')::uuid,100,10,110,'paid',now());
set local role authenticated;
select public.booking_change(current_setting('test.o')::uuid,0,'move','2035-05-06T10:00/11:25');
do $$begin
 begin perform public.booking_change(current_setting('test.o')::uuid,1,'accept');raise exception 'self accepted';exception when others then if sqlerrm='self accepted' then raise;end if;end;
 if public.booking_overview('{}')->'agenda'->0->>'slot' is distinct from '2035-05-05T09:00/10:00' then raise exception 'original missing';end if;end$$;
select set_config('request.jwt.claim.sub',current_setting('test.p'),true);
select public.booking_change(current_setting('test.o')::uuid,1,'accept');
do $$begin if public.booking_overview('{}')->'agenda'->0->>'slot' is distinct from '2035-05-06T10:00/11:25' then raise exception 'move failed';end if;end$$;
select 'OK' as flow;
do $$begin
 perform public.booking_change(current_setting('test.o')::uuid,2,'move','2035-05-07T13:00/14:25');
 perform set_config('request.jwt.claim.sub',current_setting('test.c'),true);
 perform public.booking_change(current_setting('test.o')::uuid,3,'reject');
 if public.booking_overview('{}')->'agenda'->0->>'slot' is distinct from '2035-05-06T10:00/11:25' then raise exception 'rejection failed';end if;
 perform set_config('request.jwt.claim.sub',gen_random_uuid()::text,true);
 if public.booking_overview('{}')->'agenda'<>'[]'::jsonb then raise exception 'privacy test';end if;
end$$;
reset role;
do $$begin
 begin perform faberio_access.ensure_available(gen_random_uuid(),current_setting('test.c')::uuid,current_setting('test.p')::uuid,'2035-05-06T11:24/12:00');
 raise exception 'missing conflict';exception when others then if sqlerrm not like 'Sovrapposizione%' then raise;end if;end;
 perform faberio_access.ensure_available(gen_random_uuid(),current_setting('test.c')::uuid,current_setting('test.p')::uuid,'2035-05-06T11:25/12:00');
end$$;
select 'OK scheduling, permissions, overlap' as results;

rollback;
