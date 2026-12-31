import webpush from "npm:web-push@3.6.7";
import {adminClient,json} from "../_shared/faberio.ts";
Deno.serve(async(req:Request)=>{
 if(req.method!=="POST")return json({},405);
 try{
 const {ticket}=await req.json();
 if(typeof ticket!=="string"||ticket.length!==36)return json({},403);
 const db=adminClient();
 const {data:x,error}=await db.rpc("claim_alert",{token:ticket});
 if(error || !x)return json({},403);
 const api=Deno.env.get("RESEND_API_KEY"),from=Deno.env.get("FABERIO_EMAIL_FROM");
 const expired:string[]=[];
 let ok=true;
 const mail_ok=Boolean(api&&from);
 const keys_in=x.probe?webpush.generateVAPIDKeys():null;
 if(!x.probe&&!x.skip&&x.ttl>0){
 const body=JSON.stringify({id:x.id,title:x.title,body:x.body,kind:x.kind,expires:Date.now()+1000*x.ttl});
 await Promise.all((x.devices||[]).map(async (sub:any)=>{
 try{
 const link=new URL(sub.endpoint);
 if(link.protocol!=="https:"||link.username||link.password||link.port||!(/^(fcm\.googleapis\.com|([a-z0-9-]+\.)*push\.apple\.com|([a-z0-9-]+\.)*push\.services\.mozilla\.com|([a-z0-9-]+\.)*notify\.windows\.com)$/.test(link.hostname)))return;
 const r=webpush.generateRequestDetails(sub,body,{TTL:Math.min(3600,x.ttl),urgency:"high",vapidDetails:{subject:"https://faberio.it",...x.pair}});
 const headers=new Headers(r.headers as Record<string,string>);headers.delete("Content-Length");
 const out=await fetch(r.endpoint,{method:"POST",headers,body:new Uint8Array(r.body!),redirect:"error",signal:AbortSignal.timeout(8000)});
 if([410,404].includes(out.status))expired.push(sub.endpoint);else if(!out.ok)ok=false;
 }catch{ok=false}
 }));
 if(api&&from&&x.email){
 const out=await fetch("https://api.resend.com/emails",{method:"POST",headers:{Authorization:"Bearer "+api,"Content-Type":"application/json","Idempotency-Key":"faberio-"+x.id},body:JSON.stringify({from,to:[x.email],subject:"FABERio · "+x.title,text:x.body+"\n\nApri FABERio per i dettagli → https://faberio.it/?avvisi=1\n\nAmbiente di prova. Nessun movimento di denaro reale."}),signal:AbortSignal.timeout(8000)});
 if(!out.ok)ok=false;
 }
 }
 const end=await db.rpc("finish_alert",{token:ticket,ok,expired,keys_in,mail_ok});
 if(end.error)throw new Error();
 return json({ok,probe:!!x.probe,mail_ok},ok?200:502);
 }catch{return json({error:"Verifica consegna"},500)}
});