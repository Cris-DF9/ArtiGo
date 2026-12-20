// Nessuna connessione esterna. Il modulo HTML usa un adattatore locale che esegue le RPC vere.
import { JSDOM } from 'jsdom';
import { strict as assert } from 'node:assert';
import { as, db, rows, rpc, read, uuid } from './db.mjs';
let n=0;
function ok(message){console.log('OK '+(++n)+' · '+message)}
const day = delta => new Date(Date.now()+delta*86400000).toISOString().slice(0,10);
let userId=1, saved, id, fail=false, count=0;
const api = {
  async rpc(name,args) {
    if(name==='create_second_home_request'){
      count++;
      if(fail)return {error:{message:'messaggio interno da non mostrare'}};
      saved=args;
    }
    const data=await rpc(name,args);
    if(name==='create_second_home_request')id=data;
    return {data};
  },
  from(table){
    let own=false;
    const chain={
      select(){return chain}, eq(){own=true;return chain}, in(){return chain},
      maybeSingle(){return chain.single()},
      async single(){
        return {data:(await rows('select * from '+table+' where '+(table==='profiles'?'id':'user_id')+'=auth.uid()'))[0]};
      },
      async order(){
        if(table==='pro_documents') return {data:[]};
        const where=own?'client_id=auth.uid()':"status in ('open','offers_received')";
        return {data:await rows('select * from job_requests where '+where+' order by created_at desc')};
      },
      async insert(r){
        assert.equal(table,'job_requests');
        assert.deepEqual(Object.keys(r).sort(),['category','client_id','description','municipality','postal_code','urgent']);
        await rows('insert into job_requests(client_id,category,description,municipality,postal_code,urgent) values ($1,$2,$3,$4,$5,$6)',Object.values(r));
        return {error:null};
      }
    };
    return chain;
  },
  auth:{
    onAuthStateChange(){},
    async getSession(){return {data:{session:{user:{id:uuid(userId)}}}}}
  }
};
const raw=read('../../index.html');
const html=raw.replace(/<script src="[^"]+"><\/script>/g,s=>s.includes('second-home.js')?'<script>'+read('../../second-home.js')+'</script>':'')
  .replace(/const sb=window\.supabase\.createClient\([^;]+\);/,'const sb=window.localApi;')
  .replace("sb.auth.onAuthStateChange(()=>setTimeout(init,0));init();","window.testHome=SecondHome;");
assert(!html.includes('.supabase.co'));
const app=()=>new JSDOM(html,{
  runScripts:'dangerously', url:'https://test.invalid/',
  beforeParse(w){w.localApi=api;w.scrollTo=()=>{}}
}).window;
let w=app();
const el=k=>w.document.getElementById(k);
const input=(k,v)=>{el(k).value=v;el(k).dispatchEvent(new w.Event('change',{bubbles:true}))};
const pause=()=>new Promise(resolve=>setTimeout(resolve,10));
async function waitFor(fn){
  for(let i=0;i<200;i++){if(fn())return;await pause()}
  throw Error('Attesa scaduta: '+String(fn));
}
async function asUser(i){userId=i;await as(i);await w.init()}
const details=()=>rpc('get_second_home_details',{p_request_ids:[id]});
const accepted=()=>rpc('get_accepted_job_contacts');
async function run(){
  await asUser(1); await waitFor(()=>el('requests').textContent.includes('Non hai ancora'));
  w.newReq('Elettricista');
  assert(el('awayFields').hidden);
  input('desc','Le due prese del soggiorno non funzionano. Vorrei farle controllare prima dell’arrivo degli ospiti.');
  input('mun','Jesolo');input('cap','30016');el('urg').click();
  el('secondHome').click();
  assert(!el('awayFields').hidden);
  await w.saveRequest(); assert.match(el('reqmsg').textContent,/presente/);
  w.document.querySelector('[value="remote"]').click();
  input('availableOn',day(-2));await w.saveRequest();assert.match(el('reqmsg').textContent,/data/);
  input('availableOn',day(24));input('availableFrom','09:00');input('availableTo','08:00');
  await w.saveRequest();assert.match(el('reqmsg').textContent,/successiva/);
  input('availableTo','12:00');input('keyHolder','agency');input('workDate',day(20));
  await w.saveRequest();assert.match(el('reqmsg').textContent,/precedere/);
  input('workDate',day(26));input('keyAddress','Via di Prova 8, interno 2');input('keyName','Agenzia Laguna Demo');
  input('keyPhone','11');await w.saveRequest(); assert.match(el('reqmsg').textContent,/telefono/);
  input('keyPhone','000 000 0000');
  const description=el('desc').value;
  for(const s of ['Via di Prova 8','000 000 0000','Agenzia Laguna Demo','esempio@example.invalid','PIN 1234']){
    input('desc',s); await w.saveRequest();assert.match(el('reqmsg').textContent,/campi visibili/);
  }
  input('desc',description);assert.equal(count,0);
  ok('Modulo, orari, date, recapiti e campi pubblici validati prima dell’invio');
  fail=true;await w.saveRequest();assert(!el('submitRequest').disabled);
  assert(!el('reqmsg').textContent.includes('interno'));assert.equal(el('keyHolder').value,'agency');
  assert.equal((await rows('select id from job_requests')).length,0);fail=false;
  ok('Errore di salvataggio senza perdita del modulo né invio parziale');
  el('submitRequest').click(); el('submitRequest').click();
  await waitFor(()=>el('requests').textContent.includes('Agenzia Laguna Demo'));
  assert.equal(count,2);assert(!el('secondHome').checked);assert(!el('keyName').value);
  assert.equal(el('keyPhone').value,'');
  const base=await rows('select * from job_requests');
  assert.equal(base.length,1);assert.equal(base[0].client_id,uuid(1));assert(base[0].urgent);
  assert.equal(base[0].description,description);assert.equal(base[0].municipality,'Jesolo');
  assert.equal(base[0].postal_code,'30016');
  assert.doesNotMatch(JSON.stringify(base),/Laguna|Prova 8|000 000|remote|agency/);
  const a=(await details())[0];
  assert.equal(a.presence,'remote');assert.equal(a.available_on.slice(0,10),day(24));
  assert.equal(a.available_from,'09:00:00');assert.equal(a.available_to,'12:00:00');
  assert.equal(a.holder,'agency');assert.equal(a.deadline.slice(0,10),day(26));assert(a.photos);
  assert.equal(a.property_address,saved.p_property_address);assert.equal(a.contact_phone,saved.p_contact_phone);
  assert.equal(a.contact_name,saved.p_contact_name);
  ok('Invio dal modulo, doppio clic e rilettura di richiesta, fascia e dati separati');
  w.close();w=app();await asUser(1);await waitFor(()=>el('requests').textContent.includes('Via di Prova'));
  assert.match(el('requests').textContent,/09:00–12:00/);
  ok('Nuova sessione cliente, riepilogo riletto dal database');
  for(const bad of [{p_contact_phone:'a'},{p_available_to:'07:00'},{p_presence:'?'},{p_available_on:day(-1)},
      {p_deadline:day(5)},{p_property_address:'   '},{p_holder:'none'},{p_contact_name:null},
      {p_description:'Telefono 3331230000'},{p_municipality:'Via Fittizia 1'},{p_postal_code:'00000 VIA PROVA 8'},
      {p_category:'Elettricista - indirizzo'}]){
    await assert.rejects(rpc('create_second_home_request',{...saved,...bad}));
  }
  for(const t of ['public.job_requests','faberio_access.second_homes','faberio_access.entry_contacts'])
    assert.equal((await rows('select * from '+t)).length,1);
  ok('12 input rifiutati da PostgreSQL, compreso un errore al terzo inserimento senza righe residue');
  await assert.rejects(rpc('create_second_home_request',{...saved,p_property_address:'Via di Prova 8 PIN 1234'}),/codici/);
  await assert.rejects(rpc('create_second_home_request',{...saved,p_contact_name:'Codice chiavi 1234'}),/codici/);
  ok('Istruzioni con PIN o codice bloccate anche nei campi privati');
  await as(0);await assert.rejects(details(),/permission denied/);await assert.rejects(accepted(),/permission denied/);
  await assert.rejects(rpc('create_second_home_request',saved),/permission denied/);
  ok('Nessuna RPC per utenti anonimi');
  for(const i of [2,5,6,7,8]){
    await as(i);assert.deepEqual(await details(),[]);
    assert.deepEqual(await rows('select * from faberio_access.entry_contacts'),[]);
  }
  ok('Cliente estraneo, pro in verifica, altra categoria, incassi inattivi e admin senza accesso');
  await asUser(3);await waitFor(()=>el('probox').textContent.includes('Agenzia immobiliare'));
  assert.equal(el('requests').textContent,'');assert.match(el('probox').textContent,/A distanza/);
  assert.doesNotMatch(el('probox').innerHTML,/Laguna|Prova 8|000 000|Residenza/);
  const b=(await details())[0];
  assert.deepEqual(b,{...a,property_address:null,contact_phone:null,contact_name:null});
  assert.deepEqual(await rows('select * from faberio_access.entry_contacts'),[]);
  await assert.rejects(rows('update faberio_access.second_homes set photos=false'),/permission denied/);
  ok('Pro abilitato, sola logistica, nessun accesso diretto ai recapiti o alla modifica');
  const offer=async i=>{
    await as(i);
    return (await rows('insert into offers(pro_id,request_id,amount,first_availability) values(auth.uid(),$1,100,now()) returning id',[id]))[0].id;
  };
  await offer(4);const chosen=await offer(3);
  assert.equal((await details())[0].contact_name,null);
  await as(null);
  const pay=(await rows("insert into payments(offer_id,request_id,pro_id,client_id,status) values($1,$2,$3,$4,'checkout_created') returning id",[chosen,id,uuid(3),uuid(1)]))[0].id;
  await rows("update offers set status='accepted' where id=$1",[chosen]);
  await rows("update job_requests set status='accepted' where id=$1",[id]);
  await as(3);assert.deepEqual(await details(),[]);assert.deepEqual(await accepted(),[]);
  ok('Offerte inviate e accettazione senza pagamento, indirizzo e referente bloccati');
  await as(null);
  await rows("select public.finalize_stripe_payment($1,'sessione_di_test','pagamento_di_test')",[pay]);
  await as(4);assert.deepEqual(await details(),[]);assert.deepEqual(await accepted(),[]);
  await as(2);assert.deepEqual(await details(),[]);assert.deepEqual(await accepted(),[]);
  await as(null);await rows('update payments set pro_id=$1',[uuid(4)]);
  await as(3);assert.deepEqual(await details(),[]);assert.deepEqual(await accepted(),[]);
  await as(null);await rows('update payments set pro_id=$1',[uuid(3)]);
  ok('Un pagamento relativo a un altro professionista non sblocca i dati');
  await as(3);assert.deepEqual((await details())[0],a);
  const j=(await accepted())[0];assert.equal(j.client_address,a.property_address);
  assert.equal(j.client_phone,null);assert.equal(j.client_name,null);
  await w.loadPro();
  assert.match(el('probox').innerHTML,/Agenzia Laguna Demo/);
  assert.match(el('probox').innerHTML,/Via di Prova/);
  assert.doesNotMatch(el('probox').innerHTML,/Residenza demo/);
  ok('Conferma pagamento simulata con la funzione di Faberio, solo l’incaricato vede l’accesso corretto');
  for(const status of ['failed','refunded','partially_refunded','disputed','transferred','cancelled']){
    await as(null);await rows('update payments set status=$1',[status]);
    await as(3);assert.deepEqual(await details(),[]);assert.deepEqual(await accepted(),[]);
  }
  await as(null);await rows("update payments set status='paid'");
  await rows("update job_requests set status='cancelled'");await as(3);assert.deepEqual(await details(),[]);
  await as(null);await rows("update job_requests set status='in_progress'");await as(3);assert.deepEqual((await details())[0],a);
  await as(null);await rows("update profiles set pro_status='suspended' where id=$1",[uuid(3)]);
  await as(3);assert.deepEqual(await accepted(),[]);assert.deepEqual(await details(),[]);
  ok('Revoca dopo rimborso, contestazione, trasferimento, annullamento o sospensione');
  await as(1);
  const second=await rpc('create_second_home_request',{...saved,p_available_on:null,p_available_from:null,p_available_to:null,p_deadline:null,
    p_holder:'none',p_presence:'present',p_contact_name:null,p_contact_phone:null,p_photos:false});
  const readOne=async k=>(await rpc('get_second_home_details',{p_request_ids:[k]}))[0];
  const noHolder=await readOne(second);assert.equal(noHolder.contact_name,null);assert.equal(noHolder.available_on,null);
  assert.equal(noHolder.photos,false);
  const third=await rpc('create_second_home_request',{...saved,p_holder:'delegate',p_contact_name:'Anna <i>Test</i>'});
  const delegate=await readOne(third);assert.equal(delegate.holder,'delegate');
  const html=w.testHome.summary(new Map([[third,delegate]]),third,'owner');
  assert(!html.includes('<i>'));assert(html.includes('&lt;i&gt;'));
  const fourth=await rpc('create_second_home_request',{...saved,p_presence:'remote',p_holder:'none',p_contact_name:null,p_contact_phone:null});
  assert.equal((await readOne(fourth)).holder,'none');
  await rows('delete from job_requests where id=$1',[fourth]);assert(!await readOne(fourth));
  ok('Presenza senza delega, orario flessibile, delegato, assenza senza referente, testo sicuro e cancellazione');
  await as(null);await rows("update job_requests set status='accepted' where id=$1",[second]);
  const noHolderOffer=(await rows("insert into offers(pro_id,request_id,status) values($1,$2,'accepted') returning id",[uuid(4),second]))[0].id;
  await rows("insert into payments(offer_id,request_id,pro_id,client_id,status,paid_at) values($1,$2,$3,$4,'paid',now())",[noHolderOffer,second,uuid(4),uuid(1)]);
  await as(4);
  const ownJob=(await accepted()).find(r=>r.request_id===second);
  assert.equal(ownJob.client_address,saved.p_property_address);
  assert.equal(ownJob.client_name,'Cliente demo');assert.equal(ownJob.client_phone,'0000000000');
  assert.equal((await readOne(second)).contact_name,null);
  ok('Senza delega, incaricato pagato con recapito del cliente e indirizzo dell’intervento');
  await asUser(1);await waitFor(()=>el('requests').textContent.includes('Agenzia Laguna Demo'));
  w.newReq('Idraulico');el('secondHome').click();input('keyHolder','delegate');input('keyName','Demo');
  input('keyPhone','0000000000');input('keyAddress','Via test 5');
  input('keyHolder','none');assert.equal(el('keyName').value,'');assert(el('delegateBlock').disabled);
  el('secondHome').click();assert.equal(el('keyAddress').value,'');assert(el('awayFields').disabled);
  input('desc','Rubinetto che perde');input('mun','Jesolo');
  await w.saveRequest();await waitFor(()=>el('requests').textContent.includes('Rubinetto che perde'));
  const regular=(await rows("select * from job_requests where category='Idraulico'"))[0];
  assert.equal(regular.postal_code,null);assert(!await readOne(regular.id));
  await as(null);await rows("update job_requests set status='accepted' where id=$1",[regular.id]);
  await rows("insert into offers(pro_id,request_id,status) values($1,$2,'accepted')",[uuid(6),regular.id]);
  await as(6);assert.equal((await accepted())[0].client_address,'Residenza demo 71');
  ok('Disattivazione e richiesta ordinaria, flusso di salvataggio e contatti preesistenti invariati');
}
try {await run(); console.log('Totale verifiche superate: '+n)}catch(e){console.error(e.message,e.where||'',e.stack.slice(0,800));process.exitCode=1}
finally {w.close();await db.close()}
