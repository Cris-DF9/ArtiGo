import {adminClient,json,stripeGet,stripeRequest} from "../_shared/faberio.ts";
Deno.serve(async (req:Request)=>{
 if(req.method!=="POST")return json({error:"POST required"},405);
 try{
    const {ticket}=await req.json();
    if(typeof ticket!=="string" || ticket.length!==36)return json({error:"Forbidden"},403);
    const db=adminClient();
    const {data:payment_id,error:authError}=await db.rpc("consume_work_ticket",{ticket});
    if(authError || !payment_id)return json({error:"Forbidden"},403);
    if(payment_id==="probe")return json({ok:true,probe:true});
    const { data: payment, error } = await db.from("payments").select("*")
      .eq("id", payment_id).single();
    if (error || !payment) throw new Error("Pagamento non trovato");
    if (payment.status === "transferred") return json({ ok: true, already_released: true });
    if (payment.status !== "paid") throw new Error("Il pagamento non è pronto per il trasferimento");
    const { data: professional } = await db.from("pro_profiles")
      .select("stripe_account_id,stripe_payouts_enabled")
      .eq("user_id", payment.pro_id).single();
    if (!professional?.stripe_account_id || !professional.stripe_payouts_enabled) {
      throw new Error("Incassi del professionista non attivi");
    }
    if (!payment.stripe_payment_intent_id) {
      throw new Error("Transazione Stripe non disponibile");
    }
    const intentParams = new URLSearchParams();
    intentParams.set("expand[]", "latest_charge");
    const intent = await stripeGet(
      `payment_intents/${encodeURIComponent(payment.stripe_payment_intent_id)}`,
      intentParams,
    );
    const sourceCharge = typeof intent.latest_charge === "string"
      ? intent.latest_charge
      : intent.latest_charge?.id;
    if (!sourceCharge || typeof intent.latest_charge!=="object" || intent.livemode!==false || intent.metadata?.payment_id!==payment.id) throw new Error("Addebito Stripe non ancora disponibile");
    if(intent.status!=="succeeded" || intent.latest_charge?.amount_refunded || intent.latest_charge?.disputed || intent.currency!=="eur" || intent.amount_received!==Math.round(Number(payment.total_amount)*100)) throw new Error("Verifica il pagamento prima di proseguire");
    const {error:reserveError}=await db.rpc("reserve_automatic_release",{pid:payment.id});
    if(reserveError) throw new Error(reserveError.message);
    const params = new URLSearchParams();
    params.set("amount", String(Math.round(Number(payment.amount_pro) * 100)));
    params.set("currency", "eur");
    params.set("destination", professional.stripe_account_id);
    params.set("source_transaction", sourceCharge);
    params.set("transfer_group", `FABERIO_${payment.id}`);
    params.set("metadata[payment_id]", payment.id);
    const transfer = await stripeRequest("transfers", params, `faberio-release-${payment.id}`);
    const {error:completeError}=await db.rpc("work_release",{pid:payment.id,buyer:payment.client_id,transfer_ref:transfer.id,charge_ref:sourceCharge});
    if(completeError) throw new Error("Trasferimento da riconciliare con assistenza");
    return json({ ok: true });
 }catch{ return json({error:"Trasferimento da verificare"},409); }
});