// I dati privati non vanno mai nei campi di job_requests, nei log o nello storage del browser.
const SecondHome = (() => {
  const el = id => document.getElementById(id);
  const form = el('requestForm');
  const val = id => el(id).value.trim();
  const presence = () => form.elements.presence.value;
  const localClock = () => {
    const parts = new Intl.DateTimeFormat('it-IT', {
      timeZone:'Europe/Rome', day:'2-digit', month:'2-digit', year:'numeric',
      hour:'2-digit', minute:'2-digit', hourCycle:'h23'
    }).formatToParts(new Date());
    const p = Object.fromEntries(parts.map(({type, value}) => [type,value]));
    return { day:[p.year,p.month,p.day].join('-'), time:p.hour+':'+p.minute };
  };
  const clear = (...ids) => ids.forEach(id => { el(id).value = ''; });
  const enable = (id, on) => {
    el(id).hidden = !on;
    el(id).disabled = !on;
  };
  const hasHolder = () => ['agency','delegate'].includes(val('keyHolder'));

  function update(event) {
    const on = el('secondHome').checked;
    if (event?.target === el('secondHome') && !on) {
      form.querySelectorAll('[name="presence"]').forEach(radio => {radio.checked = false;});
      clear('availableOn','availableFrom','availableTo','keyHolder','workDate','keyAddress','keyName','keyPhone');
      el('flexible').checked = false;
      el('askPhotos').checked = true;
    }
    const holder = val('keyHolder');
    const fixed = !el('flexible').checked;
    if (event?.target === el('keyHolder')) clear('keyName','keyPhone');
    if (!fixed) clear('availableOn','availableFrom','availableTo');
    enable('awayFields', on);
    enable('delegateBlock', on && hasHolder());
    el('keyLabel').textContent = holder === 'agency' ? 'Nome dell’agenzia' : 'Nome del referente';
    el('slotTitle').textContent = presence() === 'remote' ?
      'Quando sei disponibile a distanza?' : 'Quando sei disponibile?';
    el('accessNote').hidden = holder !== 'none' || presence() === 'present';
    el('slotFields').hidden = !fixed;
    for (const id of ['availableOn','availableFrom','availableTo']) el(id).disabled = !fixed;
    el('availableOn').min = localClock().day;
    el('workDate').min = val('availableOn') || el('availableOn').min;
    if (event) el('reqmsg').replaceChildren();
  }

  function reset() {
    form.reset();
    el('reqmsg').replaceChildren();
    update();
  }

  function error(id, text) {
    const p = document.createElement('p');
    p.className = 'err';
    p.textContent = text;
    el('reqmsg').replaceChildren(p);
    const target = id ? el(id) : form.querySelector('input[name="presence"]');
    target.focus({preventScroll:true});
    target.scrollIntoView?.({block:'center'});
    // Anche su schermi piccoli il messaggio deve restare vicino al campo.
    target.setCustomValidity(text);
    target.reportValidity();
    target.setCustomValidity('');
    return false;
  }

  function read(row) {
    if (!el('secondHome').checked) return null;
    const remoteContact = hasHolder();
    const name = remoteContact ? val('keyName') : null;
    const phone = remoteContact ? val('keyPhone') : null;
    const address = val('keyAddress');
    const fixed = !el('flexible').checked;
    const day = fixed ? val('availableOn') : null;
    const start = fixed ? val('availableFrom') : null;
    const end = fixed ? val('availableTo') : null;
    const deadline = val('workDate') || null;
    const now = localClock();
    if (row.description.length > 3000) return error('desc','Limita la descrizione a 3.000 caratteri.');
    if (row.municipality.length > 100) return error('mun','Controlla il Comune.');
    if (row.postal_code && !/^\d{5}$/.test(row.postal_code)) return error('cap','Indica le cinque cifre del CAP.');
    const sensitive = /@|https?:|www\.|(?:\d[\s()+./-]*){7,}|\b(via|piazza|viale|vicolo|largo|contrada|corso|piazzale)\s+\S+|\b(pin|codice|cassettina|keybox|password)\b/i;
    for (const id of ['desc','mun']) {
      const field = val(id).toLowerCase();
      if (sensitive.test(field) || [address,name].some(t => t && t.length>=3 && field.includes(t.toLowerCase()))) {
        return error(id,'Togli indirizzo, recapiti e codici dai campi visibili. Usa i dati riservati per il referente.');
      }
    }
    if (!presence()) return error(null,'Indica se sarai presente oppure scegli “Da definire”.');
    if (fixed) {
      if (!day || day < now.day) return error('availableOn','Scegli una data da oggi in poi o concordala più avanti.');
      if (!start) return error('availableFrom','Indica l’ora di inizio.');
      if (!end || end <= start) return error('availableTo','L’ora di fine deve essere successiva all’inizio.');
      if (day === now.day && end <= now.time) return error('availableTo','La fascia oraria è già terminata.');
    }
    if (!val('keyHolder')) return error('keyHolder','Indica se c’è una persona o un’agenzia sul posto.');
    if (deadline && (deadline < now.day || (day && deadline < day))) {
      return error('workDate','La fine lavori non può precedere la disponibilità o la data di oggi.');
    }
    if (address.length < 4) return error('keyAddress','Inserisci l’indirizzo dell’intervento.');
    for (const id of ['keyAddress','keyName']) {
      if (/\b(pin|codice|password|keybox|cassettina)\b/i.test(val(id))) {
        return error(id,'Non inserire codici o indicazioni su dove trovare le chiavi.');
      }
    }
    if (remoteContact && name.length < 2) return error('keyName','Inserisci il nome della persona o dell’agenzia.');
    if (remoteContact && (!/^\+?[0-9() .-]{6,30}$/.test(phone) || !/^\d{6,15}$/.test(phone.replace(/\D/g,'')))) {
      return error('keyPhone','Verifica il numero di telefono del referente.');
    }
    return {
      p_category:row.category, p_description:row.description, p_municipality:row.municipality,
      p_postal_code:row.postal_code, p_urgent:row.urgent,
      p_presence:presence(), p_available_on:day, p_available_from:start, p_available_to:end,
      p_holder:val('keyHolder'), p_deadline:deadline, p_photos:el('askPhotos').checked,
      p_property_address:address, p_contact_name:name, p_contact_phone:phone
    };
  }

  async function load(sb, requests) {
    const ids = [...new Set(requests.map(r => r.request_id || r.id).filter(Boolean))];
    if (!ids.length) return new Map();
    try {
      const {data,error} = await sb.rpc('get_second_home_details',{p_request_ids:ids});
      if (error || !Array.isArray(data)) return null;
      return new Map(data.map(row => [row.request_id,row]));
    } catch { return null; }
  }

  const date = value => new Intl.DateTimeFormat('it-IT',{
    day:'numeric', month:'long', year:'numeric', timeZone:'UTC'
  }).format(new Date(value.slice(0,10)+'T00:00:00Z'));

  function summary(map, id, view) {
    if (!map) return '<p class="sh-warn">Dettagli di accesso non disponibili. Ricarica la pagina per riprovare.</p>';
    const a = map.get(id);
    if (!a) return '';
    const line = (k,v) => '<dt>'+esc(k)+'</dt><dd>'+esc(v)+'</dd>';
    const present = {present:'Sul posto',remote:'A distanza',undecided:'Da definire'}[a.presence];
    const access = {agency:'Agenzia immobiliare',delegate:'Persona autorizzata',
      none:a.presence==='present' ? 'Apre il cliente' : 'Senza referente locale'}[a.holder];
    const slot = a.available_on ? date(a.available_on)+' · '+a.available_from.slice(0,5)+'–'+a.available_to.slice(0,5) : 'Da concordare';
    const privateData = view !== 'open' && a.property_address;
    let html = '<section class="sh-summary"><div class="sh-title"><span class="sh-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m3 10 9-7 9 7v9a2 2 0 0 1-2 2h-4v-8H9v8H5a2 2 0 0 1-2-2z"/></svg></span><h3>Seconda casa</h3></div><dl>'+
      line('Presenza',present)+(a.available_on ? line('Disponibilità',slot) : '')+line('Accesso',access)+
      (a.deadline ? line('Fine lavori','Entro il '+date(a.deadline)) : '')+
      (a.photos ? line('Foto richieste','Prima e dopo il lavoro') : '')+'</dl>';
    if (privateData) {
      html += '<details'+(view==='assigned'?' open':'')+'><summary>Indirizzo e accesso</summary><dl>'+
        line('Immobile',a.property_address)+(a.holder!=='none' ?
        line(a.holder==='agency'?'Agenzia':'Referente',a.contact_name)+line('Telefono',a.contact_phone) : '')+
        '</dl></details>';
    } else {
      html += '<p class="sh-lock"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="10" width="16" height="11" rx="3"/><path d="M7.5 10V7a4.5 4.5 0 0 1 9 0v3M12 14v3"/></svg> '+(view==='open' ?
        'Indirizzo e recapiti visibili solo a chi riceve l’incarico, dopo il pagamento.' :
        'Indirizzo e recapiti non disponibili.')+'</p>';
    }
    return html+'</section>';
  }

  form.addEventListener('change', update);
  form.addEventListener('input', () => el('reqmsg').replaceChildren());
  update();
  return {read,load,summary,reset,error,update};
})();

