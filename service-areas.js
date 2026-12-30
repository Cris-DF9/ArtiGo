(() => {
  const groups = [
    ['Milano e Bologna', ['Milano e dintorni', 'Bologna e dintorni']],
    ['Alto Adriatico · Veneto', ['Jesolo', 'Cavallino-Treporti', 'Caorle', 'Bibione']],
    ['Alto Adriatico · Friuli Venezia Giulia', ['Lignano Sabbiadoro', 'Grado']],
    ['Altre zone del Nord-Est', ['Belluno e provincia', 'Vittorio Veneto e dintorni',
      'Conegliano e dintorni', 'Treviso e dintorni', 'Pordenone e dintorni', 'Udine e dintorni']]
  ];
  const catalog = new Set(groups.flatMap(([, names]) => names));

  // ISTAT, assetto territoriale 2026. Sigle sarde DPR 183/2026.
  const provinces = `AG Agrigento
AL Alessandria
AN Ancona
AO Valle d’Aosta
AR Arezzo
AP Ascoli Piceno
AT Asti
AV Avellino
BA Bari
BT Barletta-Andria-Trani
BL Belluno
BN Benevento
BG Bergamo
BI Biella
BO Bologna
BZ Bolzano
BS Brescia
BR Brindisi
CA Cagliari
CL Caltanissetta
CB Campobasso
CE Caserta
CT Catania
CZ Catanzaro
CH Chieti
CO Como
CS Cosenza
CR Cremona
KR Crotone
CN Cuneo
EN Enna
FM Fermo
FE Ferrara
FI Firenze
FG Foggia
FC Forlì-Cesena
FR Frosinone
OT Gallura Nord-Est Sardegna
GE Genova
GO Gorizia
GR Grosseto
IM Imperia
IS Isernia
SP La Spezia
AQ L’Aquila
LT Latina
LE Lecce
LC Lecco
LI Livorno
LO Lodi
LU Lucca
MC Macerata
MN Mantova
MS Massa-Carrara
MT Matera
VS Medio Campidano
ME Messina
MI Milano
MO Modena
MB Monza e Brianza
NA Napoli
NO Novara
NU Nuoro
OG Ogliastra
OR Oristano
PD Padova
PA Palermo
PR Parma
PV Pavia
PG Perugia
PU Pesaro e Urbino
PE Pescara
PC Piacenza
PI Pisa
PT Pistoia
PN Pordenone
PZ Potenza
PO Prato
RG Ragusa
RA Ravenna
RC Reggio Calabria
RE Reggio Emilia
RI Rieti
RN Rimini
RM Roma
RO Rovigo
SA Salerno
SS Sassari
SV Savona
SI Siena
SR Siracusa
SO Sondrio
SU Sulcis Iglesiente
TA Taranto
TE Teramo
TR Terni
TO Torino
TP Trapani
TN Trento
TV Treviso
TS Trieste
UD Udine
VA Varese
VE Venezia
VB Verbano-Cusio-Ossola
VC Vercelli
VR Verona
VV Vibo Valentia
VI Vicenza
VT Viterbo`.split('\n').map(line => {
    const code = line.slice(0, 2), name = line.slice(3);
    return {code, name, value: code === 'AO' ? name : name + ' e provincia'};
  });
  const normalize = text => text.normalize('NFD').toLowerCase().replace(/[^a-z0-9]/g, '');
  for (const province of provinces) catalog.add(province.value);

  class ServiceAreas extends HTMLElement {
    constructor() {
      super();
      this.attachShadow({mode:'open'});
      this.values = [];
    }

    set values(saved) {
      // Keep legacy labels (including embedded commas) and primary-first order.
      const list = Array.isArray(saved) ? saved : [saved];
      this.selected = new Set(list.filter(v => typeof v === 'string' && v.trim()));
      const legacy = [...this.selected].filter(v => !catalog.has(v));
      const root = this.shadowRoot;
      root.innerHTML = `<style>
        :host{display:block;min-width:0;margin:8px 0 16px;color:#172e22;text-align:left}
        fieldset{margin:0;padding:0;min-width:0;border:0}
        legend{padding:0;font-size:18px;font-weight:750}
        .help,output{display:block;font:14px/1.45 Arial,sans-serif;color:#52655a;margin-top:5px}
        h4{font:bold 12px/1.4 Arial,sans-serif;letter-spacing:.55px;text-transform:uppercase;color:#466353;margin:17px 0 7px}
        section{display:flex;flex-wrap:wrap;gap:7px}
        label{display:flex;align-items:center;gap:7px;border:1px solid #c9dbd0;background:white;
          border-radius:12px;padding:8px 11px;font:14px/1.3 Arial,sans-serif;cursor:pointer;
          min-height:42px;box-sizing:border-box;overflow-wrap:anywhere;max-width:100%}
        input{width:17px;height:17px;flex:none;margin:0;accent-color:#087a46}
        label:has(:checked){background:#e2f5e9;border-color:#087a46;color:#065f38}
        label:focus-within{outline:2px solid #087a46;outline-offset:1px}
        output{margin-top:14px;color:#065f38;font-weight:bold;overflow-wrap:anywhere}
        output.error{color:#aa251b}
        #search{display:block;width:100%;height:46px;box-sizing:border-box;padding:10px 12px;border:1px solid #97b6a5;border-radius:12px;font:16px Arial;color:inherit;background:white}
        button{font:14px Arial;cursor:pointer;border:none;color:#065f38;background:#e2f5e9;padding:12px;border-radius:11px;text-align:left;overflow-wrap:anywhere;max-width:100%}
        #results{max-height:210px;overflow:auto;display:grid;gap:3px;margin-top:5px;font:14px Arial}
        #results button{background:#f1f7f3;min-height:44px}
        #results button:hover{background:#d3eddf}
        #chosen{margin-top:9px}
        #all{padding:9px 0;background:none;text-decoration:underline}
        summary{cursor:pointer;font:bold 15px Arial;padding:12px 0}
        details{margin-top:6px;border-top:1px solid #dae7de}
      </style><fieldset><legend>Zone di lavoro</legend>
        <div class="help">Scegli una o più zone. La prima che selezioni sarà la principale.</div>
        <h4>Province di tutta Italia</h4>
        <input id="search" type="search" aria-label="Cerca provincia per nome o sigla" placeholder="Nome o sigla, es. Roma o RM" autocomplete="off">
        <button type="button" id="all" aria-expanded="false">Mostra tutte le province</button>
        <div id="results"></div>
        <output aria-live="polite"></output><section id="chosen"></section>
        <details><summary>Località e zone di lancio</summary><div id="options"></div></details></fieldset>`;
      const search = root.getElementById('search');
      const all = root.getElementById('all');
      const results = root.getElementById('results');
      const refresh = (expanded) => {
        results.replaceChildren();
        all.setAttribute('aria-expanded', String(expanded));
        all.textContent = expanded ? 'Chiudi elenco' : 'Mostra tutte le province';
        if (!expanded) return;
        const q = normalize(search.value);
        const matches = provinces.filter(p => p.code.toLowerCase() === q || normalize(p.name).includes(q));
        matches.sort((a,b) => Number(b.code.toLowerCase() === q) - Number(a.code.toLowerCase() === q));
        if (!matches.length) results.textContent = 'Nessuna provincia trovata. Prova con la sigla.';
        for (const {name,code,value} of matches) {
          const btn = document.createElement('button');
          btn.type = 'button';
          btn.disabled = this.selected.has(value);
          btn.textContent = (btn.disabled ? '✓ ' : '+ ') + name + ' (' + code + ')';
          btn.onclick = () => {
            this.selected.add(value);
            search.value = '';
            refresh(false);
            this.summary();
            search.focus({preventScroll:true});
          };
          results.append(btn);
        }
        results.scrollTop = 0;
      };
      this.syncResults = () => refresh(all.getAttribute('aria-expanded') === 'true');
      search.oninput = () => refresh(Boolean(search.value.trim()));
      all.onclick = () => {search.value = ''; refresh(all.getAttribute('aria-expanded') !== 'true')};
      const sections = legacy.length ? [['Zone già registrate', legacy], ...groups] : groups;
      for (const [title, names] of sections) {
        const heading = document.createElement('h4');
        heading.textContent = title;
        const row = document.createElement('section');
        root.getElementById('options').append(heading, row);
        for (const name of names) {
          const label = document.createElement('label');
          const box = document.createElement('input');
          box.type = 'checkbox';
          box.value = name;
          box.checked = this.selected.has(name);
          box.onchange = () => {
            if (box.checked) this.selected.add(name);
            else this.selected.delete(name);
            this.summary();
          };
          label.append(box, name);
          row.append(label);
        }
      }
      this.summary();
    }

    summary(error = false) {
      const chosen = this.shadowRoot.getElementById('chosen');
      chosen.replaceChildren();
      for (const area of this.selected) {
        const remove = document.createElement('button');
        remove.type = 'button';
        remove.textContent = area + '  ×';
        remove.setAttribute('aria-label', 'Rimuovi ' + area);
        remove.onclick = () => {
          this.selected.delete(area);
          this.summary();
          this.shadowRoot.getElementById('search').focus({preventScroll:true});
        };
        chosen.append(remove);
      }
      for (const box of this.shadowRoot.querySelectorAll('input[type=checkbox]')) {
        box.checked = this.selected.has(box.value);
      }
      this.syncResults();
      const out = this.shadowRoot.querySelector('output');
      const [first] = this.selected;
      const count = this.selected.size;
      out.classList.toggle('error', error);
      out.textContent = first ? (count === 1 ? '1 zona' : count + ' zone') + ' · Principale: ' + first
        : error ? 'Seleziona almeno una zona di lavoro.' : 'Nessuna zona selezionata';
    }

    read() {
      if (this.selected.size) return [...this.selected];
      this.summary(true);
      this.shadowRoot.querySelector('input').focus({preventScroll:true});
      this.scrollIntoView({block:'center'});
      return null;
    }
  }
  window.FaberioZones={
    options:()=>provinces.map(p=>'<option value="'+p.code+'">'+p.name+' ('+p.code+')</option>').join(''),
    matches(municipality,areas){
      const city=municipality.replace(/\s*\([A-Z]{2}\)$/,'').trim();
      const province=provinces.find(p=>municipality.endsWith('('+p.code+')'));
      return areas.some(v=>v===province?.value || normalize(city)===normalize(v.replace(/ e (dintorni|provincia)$/,'')));
    }
  };
  customElements.define('service-areas', ServiceAreas);
})();
