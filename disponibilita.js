const fasce = {subito:'Subito',due_ore:'Entro 2 ore',oggi:'In giornata',domani:'Da domani',appuntamento:'Solo su appuntamento'};
function disponibilita(box,iniziale,save,preview=false){
 let stato=iniziale||'pausa', scelta=fasce[stato]?stato:'subito';
 box.innerHTML=`<section class="turno"><div class="turnoHead"><div><small>${preview?'PROVA IL PULSANTE':'NUOVE RICHIESTE'}</small><h2></h2></div>
 <button type="button" class="turnoBtn" role="switch" aria-label="Disponibile a ricevere interventi"><span></span></button></div>
 <label>Quando puoi intervenire?<select>${Object.entries(fasce).map(([v,t])=>'<option value="'+v+'">'+t+'</option>').join('')}</select></label>
 <p role="status"></p></section>`;
 const btn=box.querySelector('button'), sel=box.querySelector('select'), msg=box.querySelector('p');
 function render(){
  const on=stato!=='pausa';
  btn.setAttribute('aria-checked',String(on));
  box.querySelector('h2').textContent=on?'Disponibile':'Non disponibile';
  sel.value=scelta;
  msg.textContent=(on?'Ricevi nuove richieste · '+fasce[stato]:'Nuove richieste in pausa. I lavori accettati restano visibili.')+(preview?' Demo senza salvataggio.':'');
 }
 async function cambia(next){
  btn.disabled=sel.disabled=true;
  msg.textContent='Salvataggio…';
  try{await save(next);stato=next;if(fasce[next])scelta=next;render()}
  catch{render();msg.textContent='Modifica non salvata. Riprova.'}
  finally{btn.disabled=sel.disabled=false}
 }
 sel.onchange=()=>{if(stato==='pausa'){scelta=sel.value;msg.textContent='Attiva il pulsante per confermare la fascia.'}else cambia(sel.value)};
 btn.onclick=()=>cambia(stato==='pausa'?scelta:'pausa');
 render();
}