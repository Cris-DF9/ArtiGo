import {
  authenticatedUser,
  adminClient,
  corsHeaders,
  json,
  siteUrl,
  stripeMode, stripeGet,
  stripeRequest,
  userClient,
} from "../_shared/faberio.ts";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);
  try {
    const user = await authenticatedUser(req);
    const { offer_id } = await req.json();
    if (!offer_id) throw new Error("Offerta mancante");
    const scoped = userClient(req);
    const { data, error } = await scoped.rpc("prepare_payment", { p_offer_id: offer_id });
    if (error) throw error;
    const payment = Array.isArray(data) ? data[0] : data;
    if (!payment) throw new Error("Pagamento non disponibile");

    const totalCents = Math.round(Number(payment.total_amount) * 100);
    const db = adminClient();
    const { data: row,error: readError } = await db.from("payments").select("*").eq("id",payment.payment_id).single();
    if(readError || !row || !["pending","failed","checkout_created"].includes(row.status)) throw new Error("Controlla lo stato del pagamento");
    if (row.stripe_checkout_session_id) {
      const current = await stripeGet("checkout/sessions/"+encodeURIComponent(row.stripe_checkout_session_id));
      if(current.amount_total!==totalCents || current.metadata?.payment_id!==row.id || current.currency!=="eur") throw new Error("Pagamento da verificare");
      if(current.status==="open" && current.url) return json({url:current.url,test_mode:true});
      if(current.status!=="expired") return json({processing:true});
    }
    const base = siteUrl();
    const params = new URLSearchParams();
    params.set("mode", "payment");
    params.set("payment_method_types[0]", "card");
    params.set("success_url", `${base}/?payment=success&session_id={CHECKOUT_SESSION_ID}`);
    params.set("cancel_url", `${base}/?payment=cancelled`);
    params.set("customer_email", user.email || "");
    params.set("line_items[0][quantity]", "1");
    params.set("line_items[0][price_data][currency]", "eur");
    params.set("line_items[0][price_data][unit_amount]", String(totalCents));
    params.set("line_items[0][price_data][product_data][name]", "Intervento professionale Faberio");
    params.set("line_items[0][price_data][product_data][description]", "Totale comprensivo delle quote FABERio applicabili, IVA inclusa");
    params.set("metadata[payment_id]", payment.payment_id);
    params.set("metadata[faberio_mode]", stripeMode());
    params.set("payment_intent_data[metadata][payment_id]", payment.payment_id);
    params.set("payment_intent_data[metadata][faberio_mode]", stripeMode());
    params.set("payment_intent_data[transfer_group]", `FABERIO_${payment.payment_id}`);
    const session = await stripeRequest(
      "checkout/sessions",
      params,
      `faberio-checkout-${payment.payment_id}-${row.stripe_checkout_session_id || "first"}`,
    );

    const write = db.from("payments").update({
      status: "checkout_created",
      stripe_checkout_session_id: session.id,
      updated_at: new Date().toISOString(),
    }).eq("id",payment.payment_id).in("status",["pending","failed","checkout_created"]);
    const {data:saved,error:updateError} = await (row.stripe_checkout_session_id
      ? write.eq("stripe_checkout_session_id",row.stripe_checkout_session_id)
      : write.is("stripe_checkout_session_id",null)).select("id").maybeSingle();
    if(updateError || !saved || !session.url) throw new Error("Aggiorna le tue richieste prima di riprovare");
    return json({ url: session.url, test_mode: stripeMode() === "test" });
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : "Errore inatteso" }, 400);
  }
});
