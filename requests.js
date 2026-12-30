const Requests=(()=>{
 const title='Sopralluogo · 99 € con prima ora inclusa';
 const hints={Pittore:'Ad esempio, presenza di muffa, tinteggiatura o ripristino. Indica i metri quadrati e lo stato delle pareti.',Elettricista:'Ad esempio, scatta il salvavita o non funziona il cancello.',Idraulico:'Ad esempio, perdita sotto il lavello o scarico ostruito.'};
 function hint(){e('desc').placeholder=hints[e('cat').value]||'Descrivi il lavoro senza inserire indirizzi o recapiti.'}
 function open(){
   if(user)return Services.start('');
   show('services');
   e('serviceList').innerHTML='<h1>Di cosa hai bisogno?</h1><p>Scegli il professionista e accedi per descrivere il lavoro. Puoi chiedere un intervento o un preventivo gratuito. Eventuale sopralluogo a 99 € solo dopo la tua conferma.</p>'+Array.from(e('cat').options).map(o=>`<button class="svItem" onclick="Requests.choose('${o.value}')"><strong>${o.textContent}</strong> ›</button>`).join('');
   window.scrollTo(0,0);
 }
 function choose(trade){try{sessionStorage.setItem('reqTrade',trade)}catch{}Services.start('')}
 function init(free){
   e('rqPanel')?.remove();e('cat').onchange=null;
   if(!free)return;
   try{const c=sessionStorage.getItem('reqTrade');if(c)e('cat').value=c;sessionStorage.removeItem('reqTrade')}catch{}
   e('cat').onchange=hint;hint();
   e('desc').insertAdjacentHTML('afterend',`<section class="ap" id="rqPanel" style="grid-column:1/-1">
    <label>Foto facoltative<input type="file" id="rqFiles" multiple accept="image/*"></label>
    <small>Fino a 3 foto visibili ai professionisti abilitati della categoria. Evita volti, indirizzi, documenti e codici.</small>
    <label>Cosa vuoi richiedere?<select id="rqType"><option value="intervento">Intervento con proposta di prezzo e orario</option><option value="preventivo">Preventivo gratuito</option></select></label>
    <label class="sh-check"><input type="checkbox" id="rqVisit">Sono disponibile a valutare un sopralluogo da 99 €</label>
    <small>Facoltativo. Comprende l’uscita e la prima ora. Nessun addebito ora. Sceglierai se confermare il sopralluogo proposto. Riparazioni e materiali a parte.</small></section>`);
   e('submitRequest').textContent='Invia richiesta gratuita';
 }
 async function attach(row){
   if(!e('rqPanel'))return true;
   row.intent=e('rqType').value;row.allow_visit=e('rqVisit').checked;row.photos=[];
   const files=e('rqFiles').files;
   if(files.length>3)return SecondHome.error('rqFiles','Seleziona al massimo tre foto.');
   try{
    for(const f of files){
     const im=await createImageBitmap(f),can=document.createElement('canvas'),s=Math.min(1,930/Math.max(im.width,im.height));
     can.width=im.width*s;can.height=im.height*s;can.getContext('2d').drawImage(im,0,0,can.width,can.height);im.close();
     const src=can.toDataURL('image/jpeg',.68);if(src.length>600000||!src.startsWith('data:image/jpeg;base64,/9j'))throw Error();
     row.photos.push(src);
    }
    return true;
   }catch{return SecondHome.error('rqFiles','Foto non leggibile. Prova con un JPEG o PNG.')}
 }
 async function context(rows){
   const ids=rows.filter(r=>!r.service_code).map(r=>r.id);
   if(!ids.length)return {};
   const r=await sb.rpc('job_context',{p_ids:ids});return r.data||{};
 }
 function info(r,d,pro){
   if(r.service_code)return '';
   if(!d)return '<p>Dettagli non disponibili. Aggiorna la pagina.</p>';
   return '<div class="ap"><b>'+(d.intent==='preventivo'?'Preventivo gratuito':'Intervento')+'</b>'+(d.visit?'<p>Disponibile a valutare un sopralluogo a 99 €.</p>':'')+
    (d.photos?`<button type="button" onclick="Requests.act(this,'${r.id}','photos')">Vedi foto (${d.photos})</button><div></div>`:'')+
    d.threads.map(t=>t.question?`<div><p>Domanda · ${esc(t.question)}</p>${t.answer?'<p>Risposta · '+esc(t.answer)+'</p>':pro?'In attesa di risposta':t.declined?'Richiesta chiusa':`<textarea maxlength="700" aria-label="Risposta" placeholder="Rispondi senza indicare recapiti"></textarea><button onclick="Requests.act(this,'${r.id}','reply','${t.pro}')">Invia risposta</button>`}</div>`:'').join('')+'</div>';
 }
 function controls(r,d){
   if(!d||r.service_code)return '';
   return `<div class="ap"><details><summary style="cursor:pointer">Richiedi maggiori informazioni</summary><textarea maxlength="700" aria-label="Domanda" placeholder="Scrivi una domanda senza recapiti"></textarea><button onclick="Requests.act(this,'${r.id}','ask')">Invia domanda</button></details>
    <button onclick="Requests.act(this,'${r.id}','decline')">Rifiuta richiesta</button>
    <label>La tua proposta<select id="action_${r.id}" onchange="Requests.change('${r.id}')"><option value="quote">Invia preventivo</option>${d.visit?'<option value="visit">Proponi sopralluogo a 99 €</option>':''}</select></label>
    <small>${d.visit?'Per il sopralluogo ricevi 70 €. Prenotazione inclusa di 29 €.':'Il cliente non ha richiesto la possibilità di un sopralluogo a pagamento.'}</small></div>`;
 }
 function change(id){
   const v=e('action_'+id).value==='visit';
   e('quote_'+id).hidden=v;e('send_'+id).textContent=v?'Proponi sopralluogo a 99 €':'Invia preventivo';
 }
 async function act(btn,id,action,p=null){
   if(action==='decline'&&!confirm('Nascondere questa richiesta solo nella tua area PRO?'))return;
   if(action==='photos'&&btn.nextElementSibling.children.length){btn.nextElementSibling.replaceChildren();return}
   btn.disabled=true;
   try{
    const r=await sb.rpc('job_action',{p_id:id,p_action:action,p_text:['ask','reply'].includes(action)?btn.previousElementSibling.value.trim():null,p_pro:p});
    if(r.error)throw r.error;
    if(action==='photos'){for(const src of r.data||[]){const img=new Image();img.style.width='100%';img.alt='Foto del lavoro';img.src=src;btn.nextElementSibling.append(img)}return}
    if(action==='reply')await loadRequests();else await loadPro();
   }catch(ex){alert(ex.message)}finally{btn.disabled=false}
 }
 function rejected(rows){
   return rows.length?'<details class="card"><summary>Richieste rifiutate ('+rows.length+')</summary>'+rows.map(r=>`<p>${esc(r.category)} · ${esc(r.municipality)} · ${esc(r.description)}</p><button class="btn secondary" onclick="Requests.act(this,'${r.id}','restore')">Ripristina</button>`).join('')+'</details>':'';
 }
 return {open,choose,init,attach,context,info,controls,change,act,rejected,title};
})();
