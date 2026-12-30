const Services=(()=>{
  let code='',filter='all';
  const names={i:'Interventi',m:'Manutenzioni',h:'Controlla la mia casa'};
  const kind=c=>catalog[c]?c[0]:'i';
  const base=c=>Math.round(catalog[c][1]*10000/103)/100;
  // Round each line in cents, including VAT on the rounded commission.
  function split(value){
    const cents=Math.round(Number(value)*100);
    const fee=Math.round(cents*12/100),vat=Math.round(fee*22/100),client=Math.round(cents*3/100);
    return {service:cents/100,fee:fee/100,vat:vat/100,client:client/100,total:(cents+client)/100,payout:(cents-fee-vat)/100};
  }
  function detail(value){
    if(!(Number(value)>=1))return 'Inserisci il prezzo del servizio per vedere il tuo accredito.';
    const x=split(value);
    return '<div class="priceBreakdown">'+
      ['Prezzo del servizio','Commissione FABERio (12%)','IVA sulla commissione (22%)','A te','Totale cliente con il 3%'].map((label,i)=>
      '<span class="'+(i===3?'total':'')+'">'+label+'</span><span class="'+(i===3?'total':'')+'">'+money([x.service,-x.fee,-x.vat,x.payout,x.total][i])+' €</span>').join('')+'</div>';
  }
  document.addEventListener('input',ev=>{
    if(ev.target.id?.startsWith('amt_'))document.getElementById('split_'+ev.target.id.slice(4)).innerHTML=detail(ev.target.value);
  });
  const price=c=>c==='h5'?'da 159 €':catalog[c][1]+' €';
  function menu(k){
    if(k==='request')return start('');
    show('services');
    const h=k==='casa';
    e('serviceList').innerHTML='<h1>'+(h?names.h:'Manutenzioni a prezzo fisso')+'</h1><p>'+(h?'Un controllo su richiesta, senza abbonamento. Ricevi foto e resoconto. Scegli come far entrare il professionista.':'Il prezzo comprende uscita e servizio indicato, anche quando non servono riparazioni.')+' I prezzi includono il 3% di FABERio (IVA inclusa). Ricambi e lavori extra richiedono un preventivo separato e la tua approvazione.</p>'+
      Object.entries(catalog).filter(([c])=>c[0]===(h?'h':'m')).map(([c,[title,,detail]])=>`<button class="svItem" onclick="Services.start('${c}')"><span><strong>${title}</strong><small>${detail}</small></span><b>${price(c)} ›</b></button>`).join('')+
      (h?'<div class="card"><h3>Non hai nessuno in zona?</h3>Puoi far predisporre un accesso prima della visita. Serve una prima apertura autorizzata.<button class="btn secondary" onclick="Services.start(\'access\')">Chiedi un preventivo per l’accesso</button></div>':'');
    window.scrollTo(0,0);
  }
  function resume(){
    let next;
    try{next=sessionStorage.getItem('svNext');sessionStorage.removeItem('svNext')}catch{}
    if(next==='access'||next==='request'||catalog[next])start(next==='request'?'':next);
  }
  function start(c){
    if(!user){
      try{sessionStorage.setItem('svNext',c||'request')}catch{}
      show('auth');window.scrollTo(0,0);return;
    }
    SecondHome.reset();
    const item=catalog[c],h=kind(c)==='h';
    code=item?c:'';
    e('cat').disabled=!!item?.[3];
    e('cat').value=item?.[3]||(c==='access'?'Fabbro':'Elettricista');
    e('desc').required=!item;
    if(c==='access')e('desc').value='Vorrei predisporre un accesso autorizzato per i futuri sopralluoghi.';
    e('desc').labels[0].textContent=item?'Note per il professionista (facoltative)':'Cosa bisogna fare?';
    e('cat').labels[0].textContent=h?'Quale professionista vuoi incaricare?':'Servizio';
    e('request').querySelector('h1').textContent=item?item[0]:'Raccontaci il lavoro';
    e('request').querySelector('.sectionHead p').textContent=item?price(c)+' · '+item[2]+' Quota FABERio del 3% già inclusa. Extra solo su preventivo separato.'+(h?' Foto e resoconto inclusi.':''):'Confronta le offerte. Al prezzo del servizio si aggiunge il 3% per FABERio, IVA inclusa.';
    e('askPhotos').disabled=h;e('askPhotos').checked=true;
    e('apMode').disabled=h;e('secondHome').disabled=h;
    e('apMode').value=h?'home':'flex';
    e('apWhen').value=c==='h2'?'before':h?'remote':'stay';
    e('apMode').dispatchEvent(new Event('change',{bubbles:true}));
    e('urg').checked=c==='h4';
    e('svBack').onclick=()=>item?menu(h?'casa':'catalog'):show('home');
    e('svBack').textContent=item?'← Cambia servizio':'← Torna alla Home';
    e('submitRequest').textContent=item?'Richiedi disponibilità · '+price(c):'Invia richiesta';
    show('request');
  }
  function prepare(row){
    if(!code)return;
    const [title,,desc]=catalog[code];
    row.description=title+' · '+price(code)+' · '+desc+(row.description?' — '+row.description:'');
  }
  function input(r){
    const c=r.service_code, fixed=catalog[c]&&c!=='h5';
    const amount=catalog[c]?base(c):'';
    return (catalog[c]?'<p class="svPay">Cliente '+price(c)+'</p><p>Il servizio è pagato anche senza riparazioni. Extra solo su preventivo separato.</p>':'')+
      (fixed?'':'<label for="amt_'+r.id+'">Prezzo del servizio in euro, prima delle commissioni</label>')+
      `<input aria-label="Importo in euro" id="amt_${r.id}" type="${fixed?'hidden':'number'}" min="${c==='h5'?amount:1}" step="0.01" value="${amount}" placeholder="Importo €"><div aria-live="polite" id="split_${r.id}">${detail(amount)}</div>`;
  }
  function tabs(open){
    return '<div class="svTabs">'+Object.entries({all:'Tutte',...names}).map(([k,label])=>`<button aria-pressed="${filter===k}" onclick="Services.pick('${k}')">${label} · ${open.filter(x=>k==='all'||kind(x.service_code)===k).length}</button>`).join('')+'</div>';
  }
  function pick(k){
    filter=k;
    document.querySelectorAll('#probox [data-kind]').forEach(x=>x.hidden=k!=='all'&&x.dataset.kind!==k);
    document.querySelectorAll('.svTabs button').forEach((b,i)=>b.setAttribute('aria-pressed',['all','i','m','h'][i]===k));
    e('svEmpty').hidden=!!document.querySelector('#probox [data-kind]:not([hidden])');
  }
  function report(id,pro){
    return `<section class="svReport"><button class="btn secondary" onclick="Services.readReport(this,'${id}',${pro})">${pro?'Compila o leggi il resoconto':'Vedi foto e resoconto'}</button><div aria-live="polite"></div></section>`;
  }
  function render(out,data){
    out.innerHTML='<h3>Resoconto del sopralluogo</h3><p style="white-space:pre-wrap">'+esc(data.summary)+'</p>';
    for(const src of data.photos){const im=new Image();im.alt='Foto del sopralluogo';im.src=src;im.style.width='100%';out.append(im)}
  }
  async function readReport(btn,id,pro){
    const out=btn.nextElementSibling;
    if(out.children.length){out.replaceChildren();return}
    const r=await sb.rpc('visit_report',{p_id:id});
    if(r.error){out.textContent='Resoconto non disponibile. Riprova.';return}
    if(r.data)return render(out,r.data);
    out.innerHTML=pro?`<label>Resoconto<textarea maxlength="3000"></textarea></label><label>Da 1 a 5 foto, senza persone o codici di accesso<input type="file" accept="image/*" multiple></label><button class="btn primary" onclick="Services.sendReport(this,'${id}')">Invia al cliente</button>`:'<p>Il professionista deve ancora inviare il resoconto.</p>';
  }
  async function sendReport(btn,id){
    const box=btn.parentNode,files=box.querySelector('input').files,msg=box.querySelector('textarea').value.trim();
    if(msg.length<3||!files.length||files.length>5)return alert('Scrivi il resoconto e allega da 1 a 5 foto.');
    btn.disabled=true;
    try{
      const photos=[];
      for(const file of files){
        const bitmap=await createImageBitmap(file),canvas=document.createElement('canvas'),s=Math.min(1,1100/Math.max(bitmap.width,bitmap.height));
        canvas.width=bitmap.width*s;canvas.height=bitmap.height*s;
        canvas.getContext('2d').drawImage(bitmap,0,0,canvas.width,canvas.height);bitmap.close();
        photos.push(canvas.toDataURL('image/jpeg',.72));
      }
      const r=await sb.rpc('visit_report',{p_id:id,p_text:msg,p_images:photos});
      if(r.error)throw r.error;
      render(box,r.data);
    }catch{alert('Invio non riuscito. Verifica le foto e riprova.')}finally{btn.disabled=false}
  }
  return {split,detail,start,resume,menu,prepare,input,tabs,pick,kind,names,report,readReport,sendReport,get code(){return code},get filter(){return filter}};
})();
