-- Prices include the client fee. amount_pro remains the Stripe transfer amount.
alter table public.payments
 alter column platform_fee_rate set default 0.03,
 add column service_amount numeric(12,2),
 add column pro_fee numeric(12,2),
 add column pro_fee_vat numeric(12,2),
 add constraint faberio_split_v1 check (service_amount is null or (
 pro_fee is not null and pro_fee_vat is not null and platform_fee_rate=0.03 and
 pro_fee=round(service_amount*0.12,2) and pro_fee_vat=round(pro_fee*0.22,2) and
 platform_fee=round(service_amount*0.03,2) and
 amount_pro=service_amount-pro_fee-pro_fee_vat and total_amount=service_amount+platform_fee));
CREATE OR REPLACE FUNCTION faberio_access.service_price_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare price numeric; code_ text;
begin
 if tg_op='UPDATE' and new.request_id is distinct from old.request_id then raise exception 'Richiesta non modificabile';end if;
 select p.total,p.code into price,code_ from public.job_requests r join faberio_access.service_prices p on r.service_code=p.code where r.id=new.request_id;
 if found and (new.amount is null or new.amount<round(price/1.03,2) or (code_<>'h5' and new.amount<>round(price/1.03,2))) then raise exception 'Importo diverso dal catalogo';end if;
 return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.prepare_payment(p_offer_id uuid)
 RETURNS TABLE(payment_id uuid, amount_pro numeric, platform_fee numeric, total_amount numeric, currency text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_offer public.offers%rowtype; v_request public.job_requests%rowtype; v_pro public.pro_profiles%rowtype;
declare v_fee numeric(12,2); v_pro_fee numeric(12,2); v_vat numeric(12,2); v_payment uuid;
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
  v_fee:=round(v_offer.amount*0.03,2);
  v_pro_fee:=round(v_offer.amount*0.12,2);
  v_vat:=round(v_pro_fee*0.22,2);
  insert into public.payments(request_id,offer_id,client_id,pro_id,amount_pro,platform_fee,total_amount,service_amount,pro_fee,pro_fee_vat,platform_fee_rate)
  values(v_offer.request_id,v_offer.id,auth.uid(),v_offer.pro_id,v_offer.amount-v_pro_fee-v_vat,v_fee,v_offer.amount+v_fee,v_offer.amount,v_pro_fee,v_vat,0.03)
  on conflict(offer_id) do update set updated_at=now()
  returning id into v_payment;
  return query select p.id,p.amount_pro,p.platform_fee,p.total_amount,p.currency from public.payments p where p.id=v_payment;
end $function$
;
notify pgrst,'reload schema';
