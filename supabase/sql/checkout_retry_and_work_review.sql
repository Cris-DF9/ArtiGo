alter table public.payments
 add column work_done_at timestamptz,
 add column case_kind text,
 add column case_reason text,
 add column case_opened_at timestamptz,
 add column case_closed_at timestamptz,
 add column case_reply text,
 add column release_started_at timestamptz;
create unique index payment_one_checkout_per_job on public.payments(request_id)
 where stripe_checkout_session_id is not null and status in ('checkout_created','failed','paid','transfer_pending','transferred');

create or replace function public.finalize_stripe_payment(p_payment_id uuid,p_checkout_session_id text,p_payment_intent_id text)
returns void language plpgsql security definer set search_path=public as $$
declare v_payment public.payments%rowtype;
begin
  select * into v_payment from public.payments where id=p_payment_id for update;
  if not found then raise exception 'payment not found'; end if;
  if v_payment.status in ('paid','transferred','refunded','partially_refunded') then return; end if;
  if v_payment.status not in ('pending','checkout_created','failed') then raise exception 'invalid payment status'; end if;

  if p_checkout_session_id is null or p_payment_intent_id is null or
     (v_payment.stripe_checkout_session_id is not null and v_payment.stripe_checkout_session_id<>p_checkout_session_id) then raise exception 'Sessione non corrispondente'; end if;
  perform 1 from public.job_requests where id=v_payment.request_id and status in ('open','offers_received') for update;
  if not found then raise exception 'Richiesta già assegnata';end if;
  update public.payments set
    status='paid', stripe_checkout_session_id=coalesce(p_checkout_session_id,stripe_checkout_session_id),
    stripe_payment_intent_id=coalesce(p_payment_intent_id,stripe_payment_intent_id),
    paid_at=now(), updated_at=now()
  where id=p_payment_id;

  update public.offers set status=case when id=v_payment.offer_id then 'accepted'::public.offer_status else 'rejected'::public.offer_status end
  where request_id=v_payment.request_id;
  update public.job_requests set status='accepted',updated_at=now() where id=v_payment.request_id;
end $$;

create function public.work_action(pid uuid, action text, note text default null)
returns void language plpgsql security definer set search_path='' as $$
declare p public.payments; actor uuid:=auth.uid();
begin
 select * into p from public.payments where id=pid for update;
 if actor is null or not found then raise exception 'Accesso negato';end if;
 if action='resolve' and exists(select from public.profiles where id=actor and role='admin') and p.case_opened_at is not null and p.case_closed_at is null then
   if coalesce(length(trim(note)),0) not between 5 and 600 then raise exception 'Inserisci una risposta di 5–600 caratteri';end if;
   update public.payments set case_reply=trim(note),case_closed_at=now(),updated_at=now() where id=pid;
 elsif p.status='paid' and p.release_started_at is null and (p.case_opened_at is null or p.case_closed_at is not null) then
   if action='finish' and actor=p.pro_id then
      update public.payments set work_done_at=coalesce(work_done_at,now()),updated_at=now() where id=pid;
   elsif (actor=p.client_id and action in ('cancel','refund','dispute')) or (actor=p.pro_id and action='unavailable') then
      if coalesce(length(trim(note)),0) not between 5 and 600 then raise exception 'Inserisci una motivazione di 5–600 caratteri';end if;
      update public.payments set case_kind=action,case_reason=trim(note),case_opened_at=now(),case_closed_at=null,case_reply=null,updated_at=now() where id=pid;
   else raise exception 'Azione non consentita';end if;
 else raise exception 'Stato cambiato. Aggiorna la pagina.';end if;
end$$;
revoke all on function public.work_action(uuid,text,text) from public,anon;
grant execute on function public.work_action(uuid,text,text) to authenticated;

create function public.work_release(pid uuid, buyer uuid, transfer_ref text default null, charge_ref text default null)
returns void language plpgsql security definer set search_path='' as $$
declare p public.payments;
begin
 select * into p from public.payments where id=pid and client_id=buyer for update;
 if not found or p.status<>'paid' or p.work_done_at is null or (p.case_opened_at is not null and p.case_closed_at is null)
 then raise exception 'Verifica fine lavoro e segnalazioni prima del trasferimento'; end if;
 if transfer_ref is null then
   if p.release_started_at<now()-interval '20 hours' then raise exception 'Trasferimento da verificare con assistenza';end if;
   update public.payments set release_started_at=coalesce(release_started_at,now()) where id=pid;
 elsif p.release_started_at is not null and charge_ref is not null then
   update public.payments set status='transferred',transferred_at=now(),updated_at=now(),stripe_transfer_id=transfer_ref,stripe_charge_id=charge_ref where id=pid;
   update public.job_requests set status='completed',updated_at=now() where id=p.request_id and status='accepted';
   if not found then raise exception 'Verificare incarico';end if;
 else raise exception 'Trasferimento non avviato';end if;
end$$;
revoke all on function public.work_release(uuid,uuid,text,text) from public,anon,authenticated;
grant execute on function public.work_release(uuid,uuid,text,text) to service_role;