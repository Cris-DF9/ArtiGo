const Booking = (() => {
  const get=id=>document.getElementById(id);
  const field=(id,label,type)=>`<label>${label}<input type="${type}" id="${id}"></label>`;
  const button=(action,label,main=false)=>`<button type="button" class="${main?'ap-main':''}" data-book="${action}">${label}</button>`;
  const modeLabels={flex:'Sono flessibile',slots:'Ho disponibilità precise',urgent:'È urgente',stay:'Durante il soggiorno',before:'Prima del mio arrivo',remote:'Da concordare a distanza'};
  const accessLabels={smart:'Serratura smart',box:'Cassetta portachiavi',delegate:'Persona autorizzata',agency:'Agenzia',present:'Apre il cliente',arrange:'Da concordare'};
  const fmt=d=>d.split('-').reverse().join('/');
  const now=()=>{
    const parts=Object.fromEntries(new Intl.DateTimeFormat('it-IT',{timeZone:'Europe/Rome',year:'numeric',month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit',hourCycle:'h23'}).formatToParts(new Date()).map(x=>[x.type,x.value]));
    return parts.year+'-'+parts.month+'-'+parts.day+'T'+parts.hour+':'+parts.minute;
  };
  const display=t=>fmt(t.slice(0,10))+' · '+t.slice(11,16)+'–'+t.slice(17);
  const intervals=(multiple=true)=>'<div class="ap-times"></div>'+(multiple?button('add','+ Aggiungi fascia'):'');
  function add(box){
    const target=box.querySelector('.ap-times');
    target.insertAdjacentHTML('beforeend',`<div class="ap-slot"><label>Giorno<input type="date" min="${now().slice(0,10)}"></label><div class="ap-grid"><label>Dalle<input type="time"></label><label>Alle<input type="time"></label></div>${button('remove','Rimuovi fascia')}</div>`);
  }
  function read(box,required=true){
    const result=[];
    for(const node of box.querySelectorAll('.ap-slot')){
      const [d,a,b]=[...node.querySelectorAll('input')].map(x=>x.value);
      if(!d&&!a&&!b&&!required)continue;
      if(!d||!a||!b||a>=b||d+'T'+a<=now())throw Error('Indica una data futura e un orario di fine successivo all’inizio.');
      const t=d+'T'+a+'/'+b;
      if(result.includes(t))throw Error('La stessa fascia è già presente.');
      result.push(t);
    }
    if(!result.length&&required)throw Error('Aggiungi almeno una fascia oraria.');
    return result.sort();
  }
  const form=get('requestForm');
  get('awaySection').insertAdjacentHTML('beforebegin',`<section class="ap" id="planning"><h3>Quando ti serve?</h3>
    <label>Disponibilità<select id="apMode"><option value="flex">Sono flessibile</option><option value="slots">Ho disponibilità precise</option><option value="home">È la mia seconda casa</option><option value="urgent">È urgente</option></select></label>
    <div id="apTrip" hidden><label>Quando deve passare il tecnico?<select id="apWhen"><option value="stay">Durante il soggiorno</option><option value="before">Prima del mio arrivo</option><option value="remote">Da concordare a distanza</option></select></label>
    <div class="ap-grid" id="apDates">${field('apIn','Arrivo','date')}${field('apOut','Partenza','date')}</div>
    <small id="apLimit"></small></div>
    <div id="apSlots" hidden><label>Giorni e orari preferiti</label>${intervals()}</div>
    <small>Ora italiana. Il professionista può proporre alternative. Scegli tu quale confermare. L’urgenza non garantisce un intervento immediato.</small></section>`);
  get('keyHolder').insertAdjacentHTML('afterend','<div class="ap" id="apEntry" hidden><label>Accesso in tua assenza<select id="apAccess"><option value="arrange">Nessun accesso disponibile</option><option value="smart">Serratura smart</option><option value="box">Cassetta portachiavi</option></select></label><small>Non scrivere codici. Concorda l’accesso in privato dopo la conferma.</small></div>');
  get('keyHolder').querySelector('[value="none"]').textContent='Nessun referente / apro io';
  form.querySelector('label[for=workDate] span').textContent='(obbligatoria prima dell’arrivo)';
  const mode=()=>get('secondHome').checked?get('apWhen').value:get('apMode').value;
  const beforeDay=d=>new Date(Date.parse(d+'T00:00Z')-86400000).toISOString().slice(0,10);
  function sync(source){
    if(source==='apMode'){
      get('secondHome').checked=get('apMode').value==='home';
      get('urg').checked=get('apMode').value==='urgent';
    }else if(source==='secondHome')get('apMode').value=get('secondHome').checked?'home':get('urg').checked?'urgent':'flex';
    else if(source==='urg'&&!get('secondHome').checked&&get('apMode').value!=='slots')get('apMode').value=get('urg').checked?'urgent':'flex';
    const home=get('secondHome').checked,m=mode(),trip=['stay','before'].includes(m);
    get('urg').closest('label').hidden=!(home||m==='slots');
    get('apOut').min=get('apIn').value||now().slice(0,10);
    get('apTrip').hidden=!home;get('apDates').hidden=!trip;
    get('apSlots').hidden=!home&&m!=='slots';
    get('apIn').min=m==='before'?now().slice(0,10):'';
    if(source==='apWhen'||source==='secondHome'||source==='apMode'||source==='reset')get('workDate').value='';
    get('workDate').required=m==='before';
    if(m==='before'&&get('apIn').value){
      const max=beforeDay(get('apIn').value);
      get('workDate').max=max;
      if(!get('workDate').value||get('workDate').value>max)get('workDate').value=max;
    }else get('workDate').removeAttribute('max');
    get('apLimit').textContent=m==='before'?'Indica chi può aprire. La scadenza è modificabile entro il giorno precedente l’arrivo.':m==='stay'?'Puoi aggiungere più fasce durante il soggiorno.':'Aggiungi eventuali disponibilità per il tecnico.';
    const pres=form.elements.presence;
    if(trip)pres.value=m==='stay'?'present':'remote';
    else if(m==='remote')pres.value='remote';
    get('awayFields').querySelector('.sh-options').hidden=home;
    get('flexible').checked=true;
    SecondHome.update();
    get('apEntry').hidden=!(home&&m!=='stay'&&get('keyHolder').value==='none');
    if(!get('apEntry').hidden)get('accessNote').hidden=true;
    if(home&&m==='stay'&&!get('keyHolder').value)get('keyHolder').value='none';
    if(get('apSlots').hidden)get('apSlots').querySelector('.ap-times').replaceChildren();
    if(m==='slots'&&!get('apSlots').querySelector('.ap-slot'))add(get('apSlots'));
  }
  form.addEventListener('change',ev=>sync(ev.target.id));
  form.addEventListener('reset',()=>{get('apSlots').querySelector('.ap-times').replaceChildren();queueMicrotask(()=>sync('reset'))});
  sync('reset');
  function preferences(){
    const m=mode(),trip=['before','stay'].includes(m);
    const arrival=trip?get('apIn').value:null,departure=trip?get('apOut').value:null;
    const access=get('apEntry').hidden?(get('keyHolder').value==='none'?'present':get('keyHolder').value||null):get('apAccess').value;
    if(trip&&(!arrival||!departure||departure<arrival||departure<now().slice(0,10)))return SecondHome.error('apOut','Controlla le date di arrivo e partenza.');
    if(m==='stay'&&get('workDate').value&&get('workDate').value<arrival)return SecondHome.error('workDate','La scadenza precede il tuo arrivo.');
    if(m==='before'&&(!get('workDate').value||get('workDate').value>=arrival||arrival<=now().slice(0,10)))return SecondHome.error('apIn','Scegli un arrivo futuro e una scadenza precedente.');
    if(m==='before'&&access==='arrange')return SecondHome.error('apAccess','Senza accesso autorizzato scegli il soggiorno o organizza prima l’accesso.');
    try{
      const slots=get('apSlots').hidden?[]:read(get('apSlots'),m==='slots');
      if(slots.some(t=>m==='stay'&&(t.slice(0,10)<arrival||t.slice(0,10)>departure)||get('secondHome').checked&&get('workDate').value&&t.slice(0,10)>get('workDate').value))throw Error('Le fasce devono rispettare il soggiorno e la scadenza.');
      return {mode:m,arrival,departure,access:get('secondHome').checked?access:null,slots};
    }catch(err){return SecondHome.error('apMode',err.message)}
  }
  async function load(ids){
    const res=await sb.rpc('booking_overview',{p_ids:[...new Set(ids)]});
    if(res.error||!res.data)return null;
    return res.data;
  }
  const alertBox=t=>'<p class="ap-alert">'+esc(t)+'</p>';
  const list=a=>a.map(t=>'<p class="ap-time">'+esc(display(t))+'</p>').join('');
  const clashes=(t,agenda,oid)=>agenda.some(a=>a.id!==oid&&t.slice(0,10)===a.slot.slice(0,10)&&t.slice(11,16)<a.slot.slice(17)&&a.slot.slice(11,16)<t.slice(17));
  function agenda(data,role){
    if(!data)return '<div class="ap">'+alertBox('Agenda non disponibile. Ricarica per verificare gli orari.')+button('refresh','Ricarica')+'</div>';
    const items=data.agenda.filter(a=>a.role===role).sort((a,b)=>a.slot.localeCompare(b.slot));
    return '<section class="ap ap-agenda"><h2>La mia agenda</h2>'+(!items.length?'<p>Nessun appuntamento in programma.</p>':'')+items.map(a=>{
      let own=a.by===role, move=a.move;
      return `<article data-oid="${a.id}" data-rev="${a.revision}"><b>${esc(a.category)} · ${esc(a.town)}</b>${list([a.slot])}
        <small>Appuntamento confermato · Ora italiana</small>
        ${move?'<p>Nuova proposta · '+esc(display(move))+'</p>'+alertBox('Resta valido l’orario confermato fino all’accordo di entrambi.')+
        (own?button('cancel','Ritira proposta'):button('accept','Accetta spostamento',true)+button('reject','Rifiuta')):
        '<details><summary>Chiedi di spostare</summary><p>Inserisci il nuovo orario già concordabile con chi apre la casa.</p><div class="ap-times"><div class="ap-slot"><label>Giorno<input type="date" min="'+now().slice(0,10)+'"></label><div class="ap-grid"><label>Dalle<input type="time"></label><label>Alle<input type="time"></label></div></div></div>'+button('move','Proponi spostamento',true)+'</details>'}
        </article>`;
    }).join('')+button('refresh','Aggiorna agenda')+'</section>';
  }
  function outside(t,p){
    if(!p)return false;
    const d=t.slice(0,10);
    return (p.mode==='stay'&&(d<p.arrival||d>p.departure))||(p.deadline&&d>p.deadline)||(p.slots.length&&!p.slots.some(v=>d===v.slice(0,10)&&t.slice(11,16)>=v.slice(11,16)&&t.slice(17)<=v.slice(17)));
  }
  function summary(data,id){
    const p=data?.prefs[id];
    if(!p)return '';
    return '<div class="ap"><strong>'+esc(modeLabels[p.mode])+'</strong>'+(p.mode==='stay'?'<p>Dal '+fmt(p.arrival)+' al '+fmt(p.departure)+'</p>':'')+
    (p.mode==='before'?'<p>Da completare entro il '+fmt(p.deadline)+'</p>':'')+
    (p.access?'<p>Accesso: '+esc(accessLabels[p.access])+'</p>':'')+list(p.slots)+'</div>';
  }
  function editor(data,id){
    const offer=data?.mine[id];
    if(!data)return '<p>Ricarica per proporre un orario.</p>';
    if(offer)return '<div class="ap"><b>Offerta inviata</b>'+list(offer)+'</div>';
    return '<div class="ap" id="book_'+id+'"><b>Proponi uno o più orari</b><small>Ora italiana. Il cliente sceglierà una delle opzioni. Puoi indicare anche alternative.</small>'+intervals()+'</div>';
  }
  function choose(data,o){
    if(!data)return alertBox('Ricarica per scegliere la data.');
    const a=data.times[o.id];
    if(!a)return '<p>Disponibilità: '+esc(new Date(o.first_availability).toLocaleString('it-IT',{timeZone:'Europe/Rome'}))+'</p>';
    return '<div class="ap"><label>Seleziona un orario · Ora italiana<select id="pick_'+o.id+'"><option value="">Scegli una proposta</option>'+a.slots.map(t=>{
      let old=t.slice(0,16)<=now();
      return '<option value="'+esc(t)+'" '+(old?'disabled':'')+'>'+esc(display(t))+(old?' · scaduta':clashes(t,data.agenda,o.id)?' · sovrapposizione':outside(t,data.prefs[o.request_id])?' · alternativa':'')+'</option>'
    }).join('')+'</select></label><small>Conferma dopo il pagamento. Verifica di poter garantire l’accesso anche se scegli un orario alternativo.</small></div>';
  }
  async function select(o){
    const pick=get('pick_'+o);
    if(!pick)return true;
    if(!pick.value){alert('Scegli la fascia da confermare.');return false}
    if(pick.selectedOptions[0].textContent.includes('alternativa')&&!confirm('Questa proposta è fuori dalle preferenze indicate. Confermi di poter garantire l’accesso in questa fascia?'))return false;
    const r=await sb.rpc('booking_select',{p_offer:o,p_slot:pick.value});
    if(r.error){alert(r.error.message);return false}
    return true;
  }
  async function send(id){
    const box=get('book_'+id);if(!box||box.dataset.busy)return;
    const visit=get('action_'+id)?.value==='visit';const amount=visit?70:Number(get('amt_'+id).value);
    if(!(amount>=1))return alert('Inserisci l’importo dell’offerta.');
    box.dataset.busy='1';
    try{
      const slots=read(box);
      const data=await load([id]);
      if(!data)throw Error('Impossibile controllare l’agenda. Riprova.');
      if(slots.some(t=>clashes(t,data.agenda)))throw Error('Una fascia si sovrappone a un tuo appuntamento. Scegli un altro orario.');
      if(slots.some(t=>outside(t,data.prefs[id]))&&!confirm('Stai proponendo un’alternativa alle preferenze del cliente. Vuoi continuare?'))return;
      const r=await sb.rpc(visit?'propose_visit':'booking_offer',{p_request:id,...(visit?{}:{p_amount:amount}),p_slots:slots,p_notes:get('no_'+id).value.trim()||null});
      if(r.error)throw r.error;
      alert('Proposta inviata. Il cliente sceglierà l’orario.');await loadPro();
    }catch(err){alert(err.message)}finally{delete box.dataset.busy}
  }
  document.addEventListener('click',async ev=>{
    const b=ev.target.closest('button[data-book]');if(!b)return;
    const k=b.dataset.book,box=b.closest('.ap');
    if(k==='add')return add(box);
    if(k==='remove')return b.closest('.ap-slot').remove();
    const reload=()=>get('pro').classList.contains('hide')?loadRequests():loadPro();
    if(k==='refresh')return reload();
    const a=b.closest('[data-oid]');if(!a)return;
    b.disabled=true;
    try{
      const slot=k==='move'?read(a)[0]:null;
      const r=await sb.rpc('booking_change',{p_offer:a.dataset.oid,p_revision:Number(a.dataset.rev),p_action:k,p_slot:slot});
      if(r.error)throw r.error;
      await reload();
    }catch(err){alert(err.message)}finally{b.disabled=false}
  });
  return {preferences,load,summary,agenda,editor,choose,select,send,add,display};
})();

