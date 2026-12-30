begin;
select set_config('test.c',gen_random_uuid()::text,true),set_config('test.p',gen_random_uuid()::text,true);
insert into auth.users(id,email,raw_user_meta_data) select uid,uid::text||'@example.invalid','{"full_name":"Test Booking"}'::jsonb from (values(current_setting('test.c')::uuid),(current_setting('test.p')::uuid)) as t(uid);
insert into public.profiles(id) values(current_setting('test.c')::uuid),(current_setting('test.p')::uuid) on conflict do nothing;
update public.profiles set pro_status='approved',role='pro' where id=current_setting('test.p')::uuid;
insert into public.pro_profiles(user_id,categories,stripe_payouts_enabled) values(current_setting('test.p')::uuid,array['Elettricista','Pittore'],true) on conflict(user_id) do update set categories=array['Elettricista','Pittore'],stripe_payouts_enabled=true;
update public.pro_profiles set stripe_charges_enabled=true,stripe_account_id='acct_test' where user_id=current_setting('test.p')::uuid;
set local role authenticated;
select set_config('request.jwt.claim.sub',current_setting('test.c'),true);
select set_config('test.r',public.service_request('{"category":"Elettricista","description":"prova","municipality":"Jesolo","urgent":false,"intent":"preventivo","allow_visit":true,"photos":["data:image/jpeg;base64,/9j/AAAAAAAAAAAAAAA="]}',null,'{"mode":"flex","slots":[]}',null)::text,true);
select set_config('test.other',public.service_request('{"category":"Elettricista","description":"prova","municipality":"Jesolo","urgent":false}',null,'{"mode":"flex","slots":[]}',null)::text,true);
select set_config('request.jwt.claim.sub',current_setting('test.p'),true);
select public.job_action(current_setting('test.r')::uuid,'ask','Che modello hai?');
do $$begin
 if jsonb_array_length(public.job_action(current_setting('test.r')::uuid,'photos'))<>1 then raise exception 'foto';end if;
 begin perform public.propose_visit(current_setting('test.other')::uuid,array['2035-05-04T17:30/19:00'],null);raise exception 'visit allowed';exception when others then if sqlerrm<>'Sopralluogo non autorizzato' then raise;end if;end;
end $$;
select public.job_action(current_setting('test.other')::uuid,'decline');
select public.job_action(current_setting('test.other')::uuid,'restore');
select set_config('test.freeOffer',public.booking_offer(current_setting('test.other')::uuid,100,array['2035-05-04T17:30/19:00'],null)::text,true);
select set_config('request.jwt.claim.sub',current_setting('test.c'),true);
select public.job_action(current_setting('test.r')::uuid,'reply','Modello 200',current_setting('test.p')::uuid);
select set_config('request.jwt.claim.sub',current_setting('test.p'),true);
select set_config('test.o',public.propose_visit(current_setting('test.r')::uuid,array['2035-05-04T17:30/19:00'],null)::text,true);
select set_config('request.jwt.claim.sub',current_setting('test.c'),true);
do $$begin
 begin perform public.prepare_payment(current_setting('test.o')::uuid);raise exception 'consent';exception when others then if sqlerrm not like 'Conferma prima%' then raise;end if;end;
 perform public.approve_visit(current_setting('test.o')::uuid);
 if not exists(select from public.prepare_payment(current_setting('test.o')::uuid) where amount_pro=70 and total_amount=99 and platform_fee=29) then raise exception 'split';end if;
 if not exists(select from public.prepare_payment(current_setting('test.freeOffer')::uuid) where amount_pro=85.36 and total_amount=103) then raise exception 'free';end if;
end$$;
select set_config('request.jwt.claim.sub',gen_random_uuid()::text,true);
do $$begin
 begin perform public.job_action(current_setting('test.r')::uuid,'photos');raise exception 'photo leak';exception when others then if sqlerrm<>'Accesso negato' then raise;end if;end;
end$$;
select 'OK' as flow;
rollback;
