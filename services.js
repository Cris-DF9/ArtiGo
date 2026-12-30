const Services=(()=>{
  let code='',filter='all',section='request';
  const names={i:'Interventi',m:'Manutenzioni',h:'Controlla la mia seconda casa'};
  const kind=c=>catalog[c]?c[0]:'i';
  const fixed=c=>!!catalog[c]&&catalog[c][4]!==12;
  const visit=c=>catalog[c]?.[4]>20;
  const feeLabel=c=>visit(c)?(catalog[c][6]?'Prenotazione e quote ore extra':'Prenotazione inclusa'):'FABERio (3% IVA inclusa)';
  function base(c){
    const [,p,,,rate,,n,h]=catalog[c];
    return rate>20?(100*(p-rate)-n*Math.round(h*300/103))/100:Math.round(p*10000/103)/100;
  }
  function split(value,c){
    const [,,,,rate=12,,n=0,h=0]=catalog[c]||[],s=Math.round(value*100);
    const hourly=Math.round(h*10000/103),f=Math.round(hourly*20/100);
    const fee=rate>20?n*f:Math.round(s*rate/100),vat=rate>20?n*Math.round(f*22/100):Math.round(fee*22/100);
    const client=rate>20?rate*100+n*(h*100-hourly):Math.round(s*3/100);
    return {service:s/100,fee:fee/100,vat:vat/100,client:client/100,total:(s+client)/100,payout:(s-fee-vat)/100};
  }
  function detail(value,c){
    if(!(Number(value)>=1))return 'Inserisci il prezzo per vedere il tuo accredito.';
    const x=split(value,c),r=catalog[c]?.[4]||12;
    const rows=visit(c)?[['Totale cliente',x.total],['Prenotazione IVA inclusa',-r],...(catalog[c][6]?[['Quota cliente sulle ore extra',-Math.round((x.client-r)*100)/100],['Commissione ore extra (20%)',-x.fee],['IVA sulla commissione',-x.vat]]:[])]:[['Prezzo del servizio',x.service],['Commissione PRO ('+r+'%)',-x.fee],['IVA sulla commissione (22%)',-x.vat],['Totale cliente con il 3%',x.total]];
    return '<div class="priceBreakdown">'+rows.map(([k,a])=>'<span>'+k+'</span><span>'+money(a)+' €</span>').join('')+'<strong>A te</strong><strong>'+money(x.payout)+' €</strong></div>';
  }
  document.addEventListener('input',ev=>{
    if(ev.target.id?.startsWith('amt_'))document.getElementById('split_'+ev.target.id.slice(4)).innerHTML=detail(ev.target.value,ev.target.dataset.service);
  });
  const price=c=>!catalog[c][1]?'Su preventivo':(fixed(c)?'':'da ')+catalog[c][1]+' €';
  const entries=Object.entries(catalog).filter(([c])=>!c.includes('_'));
  function list(){
    const term=e('svSearch').value.toLowerCase().trim(),group=e('svGroup').value;
    const items=entries.filter(([c,[title,,d,tr,rate,g]])=>
      (group?g===group:term?true:section==='casa'?kind(c)==='h':section==='catalog'?kind(c)==='m':kind(c)==='i')&&
      (title+' '+d+' '+tr+' '+g).toLowerCase().includes(term));
    e('svResults').innerHTML=items.map(([c,[title,,d,tr,r,g]])=>`<button class="svItem" onclick="Services.start('${c}')"><span><small>${g} · ${visit(c)?'Uscita con prima ora':fixed(c)?'Prezzo fisso':'Preventivo'}</small><strong>${title}</strong><small>${d}</small></span><b>${price(c)} ›</b></button>`).join('')||'<p>Nessun risultato. Prova con un altro termine.</p>';
  }
  function menu(k){
    section=k;show('services');
    const h=k==='casa';
    e('serviceList').innerHTML='<h1>'+(h?names.h:k==='catalog'?'Manutenzioni a prezzo fisso':'Richiedi un intervento')+'</h1><p>'+(h?'Visita singola con foto e resoconto. Concorda l’accesso prima della visita.':k==='catalog'?'I pacchetti comprendono l’uscita e il servizio indicato.':'Scegli un’uscita con la prima ora inclusa o chiedi un preventivo. Il minimo è dovuto anche se il problema resta irrisolto.')+' Prezzi finali, quote incluse. Ricambi ed extra solo previa approvazione.</p>'+
      (k==='request'?`<button class="btn primary" onclick="Services.start('')">Descrivi il lavoro e chiedi offerte</button>`:'')+
      `<label>Cerca in tutto il catalogo<input type="search" id="svSearch" placeholder="Es. muffa, caldaia, cancello" oninput="Services.list()"></label><label>Categoria<select id="svGroup" onchange="Services.list()"><option value="">${h?'Controlli casa':k==='catalog'?'Pacchetti fissi':'Uscite e preventivi'} · ricerca globale</option>${[...new Set(entries.map(x=>x[1][5]))].map(g=>'<option>'+g+'</option>').join('')}</select></label>
      <button class="svItem" style="background:#e1f3e8;color:#143f32" onclick="document.getElementById('svGroup').value='Pittori e muffa';document.getElementById('svSearch').value='';Services.list()"><strong>Pittori e muffa</strong> Vedi servizi ›</button><div id="svResults"></div>`+
      (h?`<button class="btn secondary" onclick="Services.start('access')">Chiedi un preventivo per predisporre l’accesso</button>`:'');
    list();window.scrollTo(0,0);
  }
  function configure(root){
    const k=+e('svBand').value,n=+e('svHours').value;
    code=n===0&&(root.startsWith('iu')||k===0)?root:root+'_'+k+'_'+n;
    const item=catalog[code];
    e('svTerms').textContent='Prima ora inclusa. Ogni ora aggiuntiva costa '+item[7]+' €. Prenotazione di '+item[4]+' € inclusa una sola volta. Totale '+price(code)+'.';
    e('submitRequest').textContent='Richiedi disponibilità · '+price(code);
    e('urg').checked=k===1;
  }
  function options(c){
    e('svOptions')?.remove();
    if(!visit(c))return;
    const root=catalog[c][9],i=root.startsWith('iu')?Number(root.slice(2)):0;
    e('planning').insertAdjacentHTML('beforebegin',`<div class="ap" style="grid-column:1/-1" id="svOptions"><label>Tipo di uscita<select id="svBand" onchange="Services.configure('${root}')" ${root.startsWith('iu')?'disabled':''}><option value="0">Ordinaria · 99 €</option><option value="1">Urgente feriale · 119 €</option><option value="2">Notturna o festiva · 149 €</option></select></label><small>Feriale diurno da lunedì a sabato, 8–20, festivi esclusi. Disponibilità da confermare.</small><label>Ore aggiuntive da prenotare<select id="svHours" onchange="Services.configure('${root}')">${Array.from({length:8},(_,n)=>'<option value="'+n+'">'+(n||'Nessuna')+'</option>').join('')}</select></label><p id="svTerms"></p></div>`);
    e('svBand').value=i;configure(root);
  }
  function resume(){
    let next;
    try{next=sessionStorage.getItem('svNext');sessionStorage.removeItem('svNext')}catch{}
    if(next==='access'||next==='request'||Object.hasOwn(catalog,next))start(next==='request'?'':next);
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
    e('request').querySelector('.sectionHead p').textContent=item?(visit(c)?'':price(c)+' · ')+item[2]+(visit(c)?' Extra solo su approvazione.':' Quota cliente del 3% inclusa nel totale. Uscita inclusa, extra solo su approvazione.')+(h?' Foto e resoconto inclusi.':''):'Confronta le offerte. Al prezzo del servizio si aggiunge il 3% per FABERio, IVA inclusa.';
    e('askPhotos').disabled=h;e('askPhotos').checked=true;
    e('apMode').disabled=h;e('secondHome').disabled=h;
    e('apMode').value=h?'home':'flex';
    e('apWhen').value=c==='hv79'?'before':h?'remote':'stay';
    e('apMode').dispatchEvent(new Event('change',{bubbles:true}));
    e('urg').checked=c==='hv81';
    e('svBack').onclick=()=>item?menu(section):show('home');
    e('svBack').textContent=item?'← Cambia servizio':'← Torna alla Home';
    e('submitRequest').textContent=item?(fixed(c)?'Richiedi disponibilità · '+price(c):'Chiedi preventivo'):'Invia richiesta';
    options(c);
    e('apMode').querySelector('[value=urgent]').disabled=visit(c);
    e('urg').disabled=visit(c);
    e('urg').closest('label').style.display=visit(c)?'none':'';
    show('request');
  }
  function prepare(row){
    if(!code)return;
    const [title,,desc]=catalog[code];
    if(visit(code))row.urgent=catalog[code][4]===35;
    row.description=(visit(code)?catalog[code][8]+' · '+(1+catalog[code][6])+' h · ':'')+title+' · '+price(code)+' · '+desc+(row.description?' — '+row.description:'');
  }
  function input(r){
    const c=r.service_code, isFixed=fixed(c);
    const amount=catalog[c]?.[1]?base(c):'';
    return (catalog[c]?'<p class="svPay">Cliente '+price(c)+'</p><p>Il servizio è pagato anche senza riparazioni. Extra solo su preventivo separato.</p>':'')+
      (isFixed?'':'<label for="amt_'+r.id+'">Prezzo del servizio in euro, prima delle commissioni</label>')+
      `<input aria-label="Importo in euro" data-service="${c||''}" id="amt_${r.id}" type="${isFixed?'hidden':'number'}" min="${amount||1}" step="0.01" value="${amount}" placeholder="Importo €"><div aria-live="polite" id="split_${r.id}">${detail(amount,c)}</div>`;
  }
  function proCatalog(){
    const groups=[...new Set(entries.map(x=>x[1][5]))];
    return '<details class="card"><summary style="cursor:pointer;font-weight:bold">Tariffario PRO · Consulta i compensi</summary><p>Prezzi finali e accrediti prima di costi e imposte. Le cifre “da” si riferiscono al minimo indicato.</p>'+
      groups.map(g=>'<details style="padding:12px 0;border-top:1px solid #d6e5db"><summary style="cursor:pointer">'+g+'</summary>'+entries.filter(x=>x[1][5]===g).map(([c,[name,p,d]])=>
      '<p><strong>'+name+'</strong><br>'+d+'<br>Cliente '+price(c)+' · '+(p?'A te '+(fixed(c)?'':'da ')+money(split(base(c),c).payout)+' €':'12% più IVA sul prezzo del servizio')+'</p>').join('')+'</details>').join('')+
      '<p>Ore extra · Cliente / A te</p><p>Ordinaria 59 € / 43,30 €<br>Urgente 69 € / 50,64 €<br>Notturna o festiva 79 € / 57,99 €</p></details>';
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
  return {proCatalog,fixed,visit,feeLabel,configure,list,split,detail,start,resume,menu,prepare,input,tabs,pick,kind,names,report,readReport,sendReport,get code(){return code},get filter(){return filter}};
})();

