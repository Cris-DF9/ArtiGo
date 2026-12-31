create extension if not exists pg_cron; create extension if not exists pg_net with schema extensions;
create schema if not exists faberio_jobs;
revoke all on schema faberio_jobs from public, anon, authenticated;
create table faberio_jobs.dispatch (
 token uuid primary key default gen_random_uuid(),
 payment_id uuid unique references public.payments(id) on delete cascade,
 sent_at timestamptz not null default now(), used_at timestamptz, request_id bigint
);
alter table faberio_jobs.dispatch enable row level security;
revoke all on faberio_jobs.dispatch from public,anon,authenticated;
alter table public.payments add column release_automatic boolean not null default false;
create index payments_waiting_48h on public.payments(work_done_at) where status='paid' and case_opened_at is null;
create function faberio_jobs.due(p public.payments) returns boolean language sql stable set search_path='' as $$
 select p.status='paid' and p.paid_at is not null and p.case_opened_at is null and p.case_kind is null
 and p.work_done_at is not null and p.work_done_at<=now()-interval '48 hours'
 and p.stripe_payment_intent_id is not null
 and (p.release_started_at is null or (p.release_automatic and p.release_started_at>now()-interval '20 hours'))
 and exists(select from public.job_requests j where j.id=p.request_id and j.status='accepted')
$$;
create function faberio_jobs.send_one(k uuid) returns bigint language plpgsql security definer set search_path='' as $$
declare ticket uuid; rid bigint;
begin
 insert into faberio_jobs.dispatch(payment_id) values(k) on conflict(payment_id)
 do update set token=gen_random_uuid(),used_at=null,sent_at=now() returning token into ticket;
 select net.http_post(url:='https://vysvbfwwcckrnnphtprq.supabase.co/functions/v1/release-after-48h',
 body:=jsonb_build_object('ticket',ticket),timeout_milliseconds:=30000) into rid;
 update faberio_jobs.dispatch set request_id=rid where token=ticket;
 return rid;
end $$;
create function faberio_jobs.tick() returns integer language plpgsql security definer set search_path='' as $$
declare k uuid; n integer:=0;
begin
 delete from faberio_jobs.dispatch where sent_at<now()-interval '1 day';
 for k in select p.id from public.payments p left join faberio_jobs.dispatch d on d.payment_id=p.id
 where p.status='paid' and p.case_opened_at is null and faberio_jobs.due(p)
 and (d.sent_at is null or d.sent_at<now()-interval '5 minutes')
 order by d.sent_at nulls first,p.work_done_at limit 20 for update of p skip locked
 loop perform faberio_jobs.send_one(k);n:=n+1;end loop;
 return n;
end$$;
create function public.consume_work_ticket(ticket uuid) returns text language plpgsql security definer set search_path='' as $$
declare k uuid;
begin
 update faberio_jobs.dispatch set used_at=now() where token=ticket and sent_at>now()-interval '2 minutes' and used_at is null returning payment_id into k;
 if not found then return null;end if;
 if k is null then return 'probe';end if;
 if exists(select from public.payments p where p.id=k and faberio_jobs.due(p)) then return k::text;end if;
 return null;
end$$;
create function public.reserve_automatic_release(pid uuid) returns void language plpgsql security definer set search_path='' as $$
declare p public.payments;
begin
 select * into p from public.payments where id=pid for update;
 if not found or faberio_jobs.due(p) is not true then raise exception 'Sblocco automatico non disponibile';end if;
 perform public.work_release(pid,p.client_id);
 update public.payments set release_automatic=true where id=pid;
end$$;
revoke all on all functions in schema faberio_jobs from public,anon,authenticated;
revoke all on function public.consume_work_ticket(uuid),public.reserve_automatic_release(uuid) from public,anon,authenticated;
grant execute on function public.consume_work_ticket(uuid),public.reserve_automatic_release(uuid) to service_role;
select cron.schedule('faberio-release-48h','* * * * *','select faberio_jobs.tick()');