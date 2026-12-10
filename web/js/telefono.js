// Il telefono del giocatore: entra nella stanza con il QR code e decide da qui.
// Il tabellone resta sullo schermo grande (TV, iPad o computer): qui niente mappa, solo elenchi.
// Robin Hood vede su questo telefono dove si nasconde; sulla TV resta segreto.
import { creaRete, RADICE, unisci } from './rete.js';

const q = new URLSearchParams(location.search);
const app = document.getElementById('app');
const NOMI = { retford: 'Retford', blyth: 'Blyth', tuxford: 'Tuxford', newark: 'Newark', mansfield: 'Mansfield',
  nottingham: 'Nottingham', bingham: 'Bingham', remston: 'Remston', shire: 'Shire Wood', southwell: 'Southwell Forest' };
const PIANI = { recluta: 'Reclutare', furtivo: 'Muovere Furtivamente', rapina: 'Rapina', assolda: 'Reclutare', pattuglia: 'Pattugliare', cattura: 'Catturare' };
const GESTA = { voltagabbana: 'Voltagabbana', donare: 'Donare', spavalderia: 'Spavalderia', ispirare: 'Ispirare', cavalcata: 'Cavalcata', confisca: 'Confisca', disperdere: 'Disperdere' };
const CARRI = { tal: 'Tallage', tri: 'Tributi', tra: 'Trappola' };
const BOX = { singolo: 'Piano Singolo', evento: 'Evento', pd: 'Piani e Azioni' };

let rete = null;
let uid = '';
let codice = (q.get('s') || '').toUpperCase().slice(0, 4);
let latoVoluto = q.get('lato') || '';
let nome = '';
try { nome = localStorage.getItem('robinhood_nome') || ''; } catch (e) { /* ok */ }
let pac = null;
let dentro = false;
let inviata = -1;
let errore = '';
let sel = {};
let ultimaChiave = '';

function el(tag, attr, figli) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attr || {})) {
    if (k === 'testo') e.textContent = v;
    else if (k === 'html') e.innerHTML = v;
    else if (k === 'tocca') e.addEventListener('click', v);
    else if (k === 'classe') e.className = v;
    else if (k === 'spento') { if (v) e.disabled = true; }
    else e.setAttribute(k, v);
  }
  for (const f of figli || []) if (f) e.appendChild(typeof f === 'string' ? document.createTextNode(f) : f);
  return e;
}
const tasto = (t, cb, classe = '', spento = false) => el('button', { testo: t, tocca: cb, classe, spento });
function passo(t, v, mn, mx, cb) {
  return el('div', { classe: 'passo' }, [
    el('div', { classe: 't', testo: t }),
    tasto('-', () => cb(Math.max(mn, v - 1)), '', v <= mn),
    el('div', { classe: 'q', testo: String(v) }),
    tasto('+', () => cb(Math.min(mx, v + 1)), '', v >= mx),
  ]);
}

async function entra() {
  errore = '';
  try {
    if (!rete) { rete = creaRete(); uid = await rete.init(); }
    const h = await rete.get(`${RADICE}/${codice}/host`);
    if (!h) { errore = 'La stanza ' + codice + ' non esiste. Controlla il codice sulla TV.'; disegna(); return; }
    try { localStorage.setItem('robinhood_nome', nome); } catch (e) { /* ok */ }
    await rete.set(`${RADICE}/${codice}/seats/${uid}`, { uid, name: nome.slice(0, 16) || 'Giocatore', lato: latoVoluto });
    dentro = true;
    rete.on(`${RADICE}/${codice}/game`, (v) => {
      const j = unisci(v);
      if (!j) return;
      try { pac = JSON.parse(j); } catch (e) { return; }
      disegna();
    });
  } catch (e) {
    errore = 'Non riesco a collegarmi: ' + (e?.message || e);
  }
  disegna();
}

function manda(cmd, ia = false) {
  if (!pac || inviata === pac.n) return;
  const n = pac.n;
  inviata = n;
  rete.push(`${RADICE}/${codice}/acts`, { s: uid, k: 'a', v: JSON.stringify({ n, cmd, ia }) });
  sel = {};
  disegna();
  setTimeout(() => { if (pac && pac.n === n && inviata === n) { inviata = -1; disegna(); } }, 12000);
}

function mioLato() {
  if (!pac || !pac.posti) return '';
  return pac.posti[uid]?.lato || '';
}

function nomeLato(l) { return l === 'rh' ? 'Robin Hood' : 'lo Sceriffo'; }
function favore(f) { return f > 0 ? 'Giustizia ' + f : 'Ordine ' + (-f); }

function infoSpazio(v, id, lato) {
  const d = v.sp[id];
  const parti = [];
  let h = d.h;
  const rhQui = v.rh.dove === id;
  if (d.acc) parti.push(d.acc + ' Accamp.');
  if (h || d.r || rhQui) {
    let t = (h + d.r + (rhQui ? 1 : 0)) + ' Compari';
    if (d.r || (rhQui && !v.rh.nasc)) t += ' (' + (d.r + (rhQui && !v.rh.nasc ? 1 : 0)) + ' Riv.)';
    parti.push(t);
  }
  if (rhQui && lato === 'rh') parti.push(v.rh.nasc ? 'Robin Hood (Nascosto)' : 'Robin Hood');
  if (d.sc) parti.push(d.sc + ' Scagnozzi');
  if (d.carri.length) parti.push(d.carri.length + ' Carr' + (d.carri.length > 1 ? 'i' : 'o'));
  if (d.st === 'sub') parti.push('Sottomesso');
  if (d.st === 'riv') parti.push('In Rivolta');
  if (d.st === 'pas') parti.push('Passivo');
  return parti.join(' · ') || 'vuoto';
}

function tastoSpazio(v, id, lato, acceso, cb) {
  const b = el('button', { tocca: cb, classe: acceso ? 'acceso' : '' }, [el('b', { testo: NOMI[id] }), el('span', { classe: 'spazio', testo: infoSpazio(v, id, lato) })]);
  return b;
}

function griglia(figli) { return el('div', { classe: 'griglia' }, figli); }

// ---------------------------------------------------------------- disegno

function disegna() {
  app.innerHTML = '';
  app.appendChild(el('h1', { testo: 'Robin Hood' }));
  if (!dentro) {
    app.appendChild(el('div', { classe: 'sotto', testo: "Un'Impresa di Robin Hood · il tuo telefono" }));
    const box = el('div', { classe: 'box' });
    box.appendChild(el('div', { testo: 'Codice della stanza (sulla TV):' }));
    const ic = el('input', { value: codice, maxlength: '4', autocapitalize: 'characters' });
    ic.addEventListener('input', () => { codice = ic.value.toUpperCase(); });
    box.appendChild(ic);
    box.appendChild(el('div', { testo: 'Il tuo nome:' }));
    const inn = el('input', { value: nome, maxlength: '16' });
    inn.addEventListener('input', () => { nome = inn.value; });
    box.appendChild(inn);
    box.appendChild(el('div', { classe: 'riga' }, [
      tasto('Robin Hood', () => { latoVoluto = 'rh'; disegna(); }, latoVoluto === 'rh' ? 'acceso' : ''),
      tasto('Sceriffo', () => { latoVoluto = 'sh'; disegna(); }, latoVoluto === 'sh' ? 'acceso' : ''),
    ]));
    box.appendChild(tasto('Entra', () => { if (codice.length === 4) entra(); }, 'prin'));
    if (errore) box.appendChild(el('div', { classe: 'errore', testo: errore }));
    app.appendChild(box);
    return;
  }
  if (!pac) { app.appendChild(el('div', { classe: 'sotto', testo: 'Collegato. Aspetto il tavolo...' })); return; }
  const lato = mioLato();
  if (!lato) { app.appendChild(el('div', { classe: 'sotto', testo: 'Aspetto che la TV ti assegni un lato...' })); return; }
  const v = pac.lati[lato];
  const at = v.attesa || {};
  const tocca = at.chi === lato;
  const chiave = pac.n + '/' + lato;
  if (chiave !== ultimaChiave) { ultimaChiave = chiave; sel = {}; }
  // testata
  const testa = el('div', { classe: 'box scuro ' + lato + (tocca ? ' mio' : '') });
  testa.appendChild(el('h2', { testo: (lato === 'rh' ? 'Robin Hood' : 'Lo Sceriffo') + (tocca ? ' · tocca a te' : '') }));
  const dati = lato === 'rh'
    ? [['Scellini', v.soldi.rh], ['Compari disp.', v.disp.mm], ['Accamp. disp.', v.disp.acc], ['Prigione', v.prigione + (v.rh.dove === 'prigione' ? 1 : 0)]]
    : [['Scellini', v.soldi.sh], ['Scagnozzi disp.', v.disp.sc], ['Carri disp.', v.disp.carri.length], ['Robin Hood', v.soldi.rh + ' Sc.']];
  dati.push(['Favore', favore(v.favore)]);
  testa.appendChild(el('div', { classe: 'dati' }, dati.map(([t, x]) => el('div', { classe: 'dato' }, [el('b', { testo: String(x) }), t]))));
  if (lato === 'rh') {
    const dove = v.rh.dove;
    const t = dove === 'prigione' ? 'Robin Hood è in Prigione' : dove === 'disp' ? 'Robin Hood è fuori mappa (tornerà in una Foresta)' : dove === 'fuori' ? 'Robin Hood si è ritirato' : 'Robin Hood è a ' + NOMI[dove] + (v.rh.nasc ? ', Nascosto' : ', Rivelato');
    testa.appendChild(el('div', { testo: t, style: 'margin-top:8px;color:#f0c95a' }));
  }
  app.appendChild(testa);
  if (v.fine && v.fine.v) {
    const b = el('div', { classe: 'box' });
    b.appendChild(el('h2', { testo: v.fine.v === lato ? 'Hai vinto!' : 'Hai perso' }));
    b.appendChild(el('div', { testo: v.fine.motivo }));
    app.appendChild(b);
    return;
  }
  // carta
  if (v.carta > 0) {
    const img = el('img', { classe: 'carta', src: 'img/carte/E' + String(v.carta).padStart(2, '0') + '.webp' });
    img.addEventListener('click', () => grande(img.src));
    app.appendChild(img);
  }
  if (!tocca) {
    const b = el('div', { classe: 'box scuro' });
    b.appendChild(el('div', { testo: at.chi ? 'Tocca a ' + nomeLato(at.chi) + '. Guarda la TV.' : 'Guarda la TV.' }));
    app.appendChild(b);
    registro(v);
    return;
  }
  const box = el('div', { classe: 'box' });
  box.appendChild(el('div', { testo: at.testo || '' }));
  if (inviata === pac.n) {
    box.appendChild(el('div', { classe: 'piccolo', testo: 'Scelta inviata, aspetto il tavolo...' }));
    app.appendChild(box);
    return;
  }
  const aiuto = (pac.aiuto || {})[lato] || {};
  try {
    decisione(box, v, at, lato, aiuto);
  } catch (e) {
    console.error(e);
    box.appendChild(el('div', { classe: 'errore', testo: 'Errore: ' + e.message }));
  }
  box.appendChild(el('hr'));
  box.appendChild(tasto('Lascia scegliere all\'IA', () => manda({}, true)));
  app.appendChild(box);
  registro(v);
}

function registro(v) {
  const r = el('div', { classe: 'box scuro registro' });
  r.appendChild(el('h2', { testo: 'Registro' }));
  for (const l of (v.log || []).slice(-10)) r.appendChild(el('div', { testo: l.t }));
  app.appendChild(r);
}

function grande(src) {
  const g = el('div', { id: 'grande', tocca: () => g.remove() }, [el('img', { src })]);
  document.body.appendChild(g);
}

// ---------------------------------------------------------------- decisioni

function decisione(box, v, at, lato, aiuto) {
  const add = (x) => box.appendChild(x);
  switch (at.tipo) {
    case 'piazzamento': {
      if (!sel.pos) sel = { pos: { shire: 1, southwell: 1, remston: 1 }, rh: 'shire' };
      const tot = sel.pos.shire + sel.pos.southwell + sel.pos.remston;
      for (const k of ['shire', 'southwell', 'remston']) {
        add(passo(NOMI[k], sel.pos[k], 0, sel.pos[k] + 3 - tot, (x) => { sel.pos[k] = x; disegna(); }));
        add(tasto('Robin Hood a ' + NOMI[k], () => { sel.rh = k; disegna(); }, sel.rh === k ? 'acceso' : ''));
      }
      add(tasto('Conferma la banda', () => manda({ pos: sel.pos, rh: sel.rh }), 'prin', tot !== 3));
      break;
    }
    case 'carri': {
      if (!sel.c) sel = { c: {} };
      for (const c of aiuto.carri || []) {
        const k = c.sp + '/' + c.i;
        const on = !!sel.c[k];
        add(tasto('Carro ' + CARRI[c.t] + ' a ' + NOMI[c.sp] + ' → ' + (NOMI[c.verso] || c.verso), () => {
          if (on) delete sel.c[k]; else sel.c[k] = { sp: c.sp, i: c.i, scorta: c.sc > 0 };
          disegna();
        }, on ? 'acceso' : ''));
        if (on && c.sc > 0) add(tasto(sel.c[k].scorta ? 'Con scorta (tocca per togliere)' : 'Senza scorta (tocca per aggiungere)', () => { sel.c[k].scorta = !sel.c[k].scorta; disegna(); }));
      }
      const n = Object.keys(sel.c).length;
      add(tasto('Muovi i Carri (' + n + '/' + at.n + ')', () => manda({ mosse: Object.values(sel.c) }), 'prin', n !== at.n));
      break;
    }
    case 'azione': {
      const lb = lato === 'rh' ? 'u' : 's';
      if (at.box.includes('evento')) {
        add(tasto(aiuto.evento_ok ? 'Evento: ' + (aiuto.evento_titolo || '') : 'Evento (nessun effetto per te)', () => manda({ op: 'evento' }), '', !aiuto.evento_ok));
        if (aiuto.evento_ok) add(el('div', { classe: 'piccolo', testo: aiuto.evento_testo || '' }));
      }
      if (at.box.includes('pd')) add(tasto('Piani e Azioni', () => manda({ op: 'pd' }), 'prin'));
      if (at.box.includes('singolo')) add(tasto('Piano Singolo', () => manda({ op: 'singolo' })));
      add(el('h2', { testo: 'Oppure passa' }));
      add(el('div', { classe: 'riga' }, at.box.map((b) => tasto(BOX[b] + ' +' + (lato === 'rh' ? 1 : ['singolo', 'evento', 'pd'].indexOf(b) + 1), () => manda({ op: 'passa', box: b })))));
      void lb;
      break;
    }
    case 'piano': pianoUI(add, v, at, lato, aiuto); break;
    case 'gesta': gestaUI(add, v, at, lato, aiuto); break;
    case 'viaggiatore': {
      const id = at.carta;
      const c = aiuto.viaggiatore || {};
      const img = el('img', { classe: 'carta', src: 'img/carte/T' + String(id).padStart(2, '0') + '.webp' });
      img.addEventListener('click', () => grande(img.src));
      add(img);
      add(tasto((c.u_titolo || 'Opzione sicura'), () => manda({ opz: 'u' })));
      if (c.s_testo) add(tasto((c.s_titolo || 'Opzione rischiosa'), () => manda({ opz: 's' }), 'prin'));
      break;
    }
    case 'evento': case 'ev_scelta': eventoUI(add, v, at, lato, at.tipo === 'ev_scelta'); break;
    case 'rischiera_sh': case 'rischiera_rh': {
      const p = aiuto.proposta || {};
      add(el('h2', { testo: 'Proposta' }));
      for (const m of p.mosse || []) if (m.n > 0 || m.rh) add(el('div', { testo: NOMI[m.da] + ' → ' + NOMI[m.a] + ': ' + m.n + (m.rh ? ' + Robin Hood' : '') }));
      if (p.rh_foresta) add(el('div', { testo: 'Robin Hood torna a ' + NOMI[p.rh_foresta] }));
      if (p.scambio) add(el('div', { testo: 'Scambio segreto con un Compare a ' + NOMI[p.scambio] }));
      add(tasto('Accetta', () => manda(p), 'prin'));
      break;
    }
    default:
      add(el('div', { testo: 'Decisione non gestita sul telefono: usa «Lascia scegliere all\'IA».' }));
  }
}

function pianoUI(add, v, at, lato, aiuto) {
  const piani = Object.keys(aiuto.piani || {});
  if (!piani.length) return;
  if (!sel.piano || !piani.includes(sel.piano)) sel = { piano: piani[0], spazi: [], det: {}, mosse: [], da: '' };
  add(el('div', { classe: 'riga' }, piani.map((p) => tasto(PIANI[p], () => { sel = { piano: p, spazi: [], det: {}, mosse: [], da: '' }; disegna(); }, sel.piano === p ? 'acceso' : ''))));
  const pi = sel.piano;
  const ammessi = aiuto.piani[pi];
  const mx = at.max || 3;
  if (pi === 'furtivo') {
    const orig = new Set(sel.mosse.map((m) => m.da));
    if (!sel.da) {
      add(el('h2', { testo: 'Da dove parte?' }));
      add(griglia(ammessi.filter((x) => orig.has(x) || orig.size < mx).map((id) => tastoSpazio(v, id, lato, false, () => { sel.da = id; disegna(); }))));
    } else {
      add(el('h2', { testo: 'Da ' + NOMI[sel.da] + ' verso:' }));
      add(griglia((aiuto.vicini[sel.da] || []).map((id) => tastoSpazio(v, id, lato, false, () => {
        let n = v.sp[sel.da].h + v.sp[sel.da].r;
        for (const m of sel.mosse) if (m.da === sel.da) n -= m.n;
        const rhLibero = lato === 'rh' && v.rh.dove === sel.da && !sel.mosse.some((m) => m.rh);
        sel.mosse.push({ da: sel.da, a: id, n: Math.max(0, n), rh: rhLibero && n <= 0 });
        sel.da = '';
        disegna();
      }))));
      add(tasto('Cambia partenza', () => { sel.da = ''; disegna(); }));
    }
    sel.mosse.forEach((m, i) => {
      let disp = v.sp[m.da].h + v.sp[m.da].r;
      for (const m2 of sel.mosse) if (m2 !== m && m2.da === m.da) disp -= m2.n;
      add(el('div', { classe: 'piccolo', testo: NOMI[m.da] + ' → ' + NOMI[m.a] }));
      add(passo('Compari', m.n, 0, Math.max(0, disp), (x) => { m.n = x; disegna(); }));
      if (lato === 'rh' && v.rh.dove === m.da) add(tasto(m.rh ? 'Con Robin Hood' : 'Senza Robin Hood', () => { sel.mosse.forEach((y) => { y.rh = false; }); m.rh = !m.rh; disegna(); }, m.rh ? 'acceso' : ''));
      add(tasto('Togli', () => { sel.mosse.splice(i, 1); disegna(); }));
    });
    const n = new Set(sel.mosse.map((m) => m.da)).size;
    add(tasto('Esegui (costo ' + (at.gratis ? 0 : n) + ')', () => manda({ piano: pi, det: { mosse: sel.mosse.filter((m) => m.n > 0 || m.rh) } }), 'prin', !n));
  } else if (pi === 'pattuglia') {
    add(griglia(ammessi.map((id) => tastoSpazio(v, id, lato, sel.spazi.includes(id), () => {
      if (sel.spazi.includes(id)) { sel.spazi = sel.spazi.filter((x) => x !== id); sel.mosse = sel.mosse.filter((m) => m.a !== id); } else if (sel.spazi.length < mx) sel.spazi.push(id);
      disegna();
    }))));
    for (const a of sel.spazi) {
      add(el('h2', { testo: 'Verso ' + NOMI[a] }));
      for (const da of aiuto.vicini_sh[a] || []) {
        if (!v.sp[da].sc) continue;
        const m = sel.mosse.find((x) => x.da === da && x.a === a);
        let usati = 0;
        for (const x of sel.mosse) if (x.da === da && x.a !== a) usati += x.n;
        add(passo('da ' + NOMI[da], m ? m.n : 0, 0, v.sp[da].sc - usati, (x) => {
          sel.mosse = sel.mosse.filter((y) => !(y.da === da && y.a === a));
          if (x > 0) sel.mosse.push({ da, a, n: x });
          disegna();
        }));
      }
    }
    add(tasto('Esegui (costo ' + (at.gratis ? 0 : 2 * sel.spazi.length) + ')', () => manda({ piano: pi, spazi: sel.spazi, det: { mosse: sel.mosse } }), 'prin', !sel.spazi.length));
  } else {
    add(griglia(ammessi.map((id) => tastoSpazio(v, id, lato, sel.spazi.includes(id), () => {
      if (sel.spazi.includes(id)) { sel.spazi = sel.spazi.filter((x) => x !== id); delete sel.det[id]; } else if (sel.spazi.length < mx) {
        sel.spazi.push(id);
        if (pi === 'recluta') sel.det[id] = (v.sp[id].acc === 0 && v.sp[id].h + v.sp[id].r > 0 && v.disp.acc > 0) ? 'campo' : 'mm';
        if (pi === 'rapina') sel.det[id] = { b: v.sp[id].carri.length ? 'carro' : 'viaggiatore', ci: 0, rivela: v.sp[id].h, rh: v.rh.dove === id && !v.rh.nasc };
      }
      disegna();
    }))));
    for (const id of sel.spazi) {
      add(el('h2', { testo: NOMI[id] }));
      if (pi === 'recluta') {
        const d = v.sp[id];
        const opz = [['mm', d.acc ? 'Compari +2' : 'Compare +1']];
        if (!d.acc && d.h + d.r > 0 && v.disp.acc > 0) opz.push(['campo', 'Accampamento']);
        if (d.acc) opz.push(['nascondi', 'Nascondi tutti']);
        add(el('div', { classe: 'riga' }, opz.map(([k, t]) => tasto(t, () => { sel.det[id] = k; disegna(); }, sel.det[id] === k ? 'acceso' : ''))));
      }
      if (pi === 'rapina') {
        const r = sel.det[id];
        const b = [tasto('Viaggiatore', () => { r.b = 'viaggiatore'; disegna(); }, r.b === 'viaggiatore' ? 'acceso' : '')];
        v.sp[id].carri.forEach((c, i) => b.push(tasto(c.riv ? 'Carro ' + CARRI[c.t] : 'Carro', () => { r.b = 'carro'; r.ci = i; disegna(); }, r.b === 'carro' && r.ci === i ? 'acceso' : '')));
        if (id === 'nottingham') b.push(tasto('Tesoro', () => { r.b = 'tesoro'; disegna(); }, r.b === 'tesoro' ? 'acceso' : ''));
        add(el('div', { classe: 'riga' }, b));
        add(passo('Compari da Rivelare', r.rivela, 0, v.sp[id].h, (x) => { r.rivela = x; disegna(); }));
        if (lato === 'rh' && v.rh.dove === id) add(tasto(r.rh ? 'Partecipa Robin Hood' : 'Robin Hood non partecipa', () => { r.rh = !r.rh; disegna(); }, r.rh ? 'acceso' : ''));
      }
    }
    const costo = at.gratis ? 0 : ({ recluta: 1, assolda: 2 }[pi] || 0) * sel.spazi.length;
    add(tasto('Esegui ' + PIANI[pi] + ' (costo ' + costo + ')', () => manda({ piano: pi, spazi: sel.spazi, det: sel.det }), 'prin', !sel.spazi.length));
  }
  if (at.opz) add(tasto('Rinuncia', () => manda({ salta: true })));
}

function gestaUI(add, v, at, lato, aiuto) {
  const g = Object.keys(aiuto.gesta || {});
  if (!sel.g || !g.includes(sel.g)) sel = { g: '', spazi: [], tipi: {}, n: 4 };
  add(el('div', { classe: 'riga' }, g.map((x) => tasto(GESTA[x], () => { sel = { g: x, spazi: [], tipi: {}, n: 4 }; disegna(); }, sel.g === x ? 'acceso' : ''))));
  const ge = sel.g;
  if (ge) {
    const spazi = aiuto.gesta[ge];
    if (['voltagabbana', 'ispirare', 'disperdere'].includes(ge)) {
      add(griglia(spazi.map((id) => tastoSpazio(v, id, lato, false, () => manda({ g: ge, sp: id })))));
    } else if (ge === 'cavalcata') {
      const mx = Math.min(4, v.sp.nottingham.sc);
      sel.n = Math.max(1, Math.min(sel.n, mx));
      add(passo('Scagnozzi', sel.n, 1, mx, (x) => { sel.n = x; disegna(); }));
      add(griglia(spazi.map((id) => tastoSpazio(v, id, lato, false, () => manda({ g: ge, sp: id, n: sel.n })))));
    } else if (ge === 'donare' || ge === 'confisca') {
      const mx = ge === 'donare' ? (at.max_donare || 2) : 2;
      add(griglia(spazi.map((id) => tastoSpazio(v, id, lato, sel.spazi.includes(id), () => {
        if (sel.spazi.includes(id)) sel.spazi = sel.spazi.filter((x) => x !== id); else if (sel.spazi.length < mx) { sel.spazi.push(id); sel.tipi[id] = v.disp.carri.find((t) => !Object.values(sel.tipi).includes(t)) || v.disp.carri[0]; }
        disegna();
      }))));
      if (ge === 'confisca') {
        for (const id of sel.spazi) add(el('div', { classe: 'riga' }, ['tal', 'tri', 'tra'].filter((t) => v.disp.carri.includes(t)).map((t) => tasto(NOMI[id] + ': ' + CARRI[t], () => { sel.tipi[id] = t; disegna(); }, sel.tipi[id] === t ? 'acceso' : ''))));
        add(tasto('Confisca', () => manda({ g: ge, conf: sel.spazi.map((id) => ({ sp: id, t: sel.tipi[id] })) }), 'prin', !sel.spazi.length));
      } else add(tasto('Dona', () => manda({ g: ge, spazi: sel.spazi }), 'prin', !sel.spazi.length));
    } else if (ge === 'spavalderia') {
      if (v.rh.dove === 'prigione' && !at.qualsiasi_mm) {
        add(griglia(['nottingham'].concat(aiuto.vicini.nottingham || []).map((id) => tastoSpazio(v, id, lato, false, () => manda({ g: ge, rh_a: id })))));
      } else {
        if (!sel.da) sel.da = at.qualsiasi_mm ? '' : v.rh.dove;
        if (!sel.da) {
          add(el('h2', { testo: 'Chi agisce?' }));
          add(griglia(spazi.map((id) => tastoSpazio(v, id, lato, false, () => { sel.da = id; disegna(); }))));
        } else if (!sel.rh_a) {
          add(el('h2', { testo: 'Da ' + NOMI[sel.da] + ' salta a:' }));
          add(griglia((aiuto.vicini[sel.da] || []).map((id) => tastoSpazio(v, id, lato, false, () => { sel.rh_a = id; disegna(); }))));
        } else {
          add(el('div', { testo: 'Salta a ' + NOMI[sel.rh_a] + '. Un compagno?' }));
          add(griglia((aiuto.vicini[sel.da] || []).map((id) => tastoSpazio(v, id, lato, sel.comp_a === id, () => { sel.comp_a = sel.comp_a === id ? '' : id; disegna(); }))));
          add(tasto('Spavalderia!', () => manda({ g: ge, da: sel.da, rh_a: sel.rh_a, comp_a: sel.comp_a || '' }), 'prin'));
        }
      }
    }
  }
  add(tasto('Nessuna Azione', () => manda({ g: 'nessuna' })));
}

function eventoUI(add, v, at, lato, facoltativo) {
  if (at.pioggia) {
    add(tasto('Piano Singolo', () => manda({ op: 'piano' }), 'prin'));
    add(tasto('Prendi 2 Scellini', () => manda({ op: 'soldi' })));
    return;
  }
  if (!sel.p) sel = { p: {} };
  const p = sel.p;
  for (const f of at.campi || []) {
    add(el('h2', { testo: f.testo }));
    const k = f.k;
    if (f.tipo === 'spazio') add(griglia(f.opzioni.map((id) => tastoSpazio(v, id, lato, p[k] === id, () => { p[k] = id; disegna(); }))));
    else if (f.tipo === 'spazi') {
      p[k] = p[k] || [];
      add(griglia(f.opzioni.map((id) => tastoSpazio(v, id, lato, p[k].includes(id), () => {
        if (p[k].includes(id)) p[k] = p[k].filter((x) => x !== id); else if (p[k].length < f.max) p[k].push(id);
        disegna();
      }))));
    } else if (f.tipo === 'numero') {
      if (p[k] === undefined) p[k] = f.max;
      add(passo('Quanti', p[k], f.min, f.max, (x) => { p[k] = x; disegna(); }));
    } else if (f.tipo === 'si_no') {
      if (p[k] === undefined) p[k] = true;
      add(el('div', { classe: 'riga' }, [tasto('Sì', () => { p[k] = true; disegna(); }, p[k] ? 'acceso' : ''), tasto('No', () => { p[k] = false; disegna(); }, !p[k] ? 'acceso' : '')]));
    } else if (f.tipo === 'confine') {
      add(griglia(f.opzioni.map((i) => tasto((pac.fiumi || [])[i] ? NOMI[pac.fiumi[i][0]] + ' - ' + NOMI[pac.fiumi[i][1]] : 'Confine ' + i, () => { p[k] = i; disegna(); }, p[k] === i ? 'acceso' : ''))));
    } else if (f.tipo === 'carri') {
      p[k] = p[k] || [];
      const l = p.spazi || [];
      l.forEach((id, i) => {
        if (!p[k][i]) p[k][i] = v.disp.carri[0] || 'tal';
        add(el('div', { classe: 'riga' }, ['tal', 'tri', 'tra'].filter((t) => v.disp.carri.includes(t)).map((t) => tasto(NOMI[id] + ': ' + CARRI[t], () => { p[k][i] = t; disegna(); }, p[k][i] === t ? 'acceso' : ''))));
      });
    } else if (f.tipo === 'prendi') {
      p[k] = p[k] || {};
      let tot = Object.values(p[k]).reduce((a, b) => a + b, 0) + (p.rh ? 1 : 0);
      for (const id of f.opzioni) {
        let disp = f.max;
        if (!f.nuovi) {
          if (/Scagnozzi/.test(f.testo)) disp = v.sp[id].sc;
          else if (/Rivelati/.test(f.testo)) disp = v.sp[id].r;
          else disp = v.sp[id].h + v.sp[id].r;
        }
        if (disp <= 0) continue;
        const val = p[k][id] || 0;
        add(passo(NOMI[id], val, 0, Math.min(disp, val + f.max - tot), (x) => { if (x) p[k][id] = x; else delete p[k][id]; disegna(); }));
      }
      if (f.rh && lato === 'rh') add(tasto(p.rh ? 'Anche Robin Hood' : 'Senza Robin Hood', () => { p.rh = !p.rh; disegna(); }, p.rh ? 'acceso' : ''));
    }
  }
  add(tasto(facoltativo ? 'Conferma' : 'Esegui l\'Evento', () => manda({ p }), 'prin'));
  if (facoltativo) add(tasto('Rinuncia', () => manda({ p: {} })));
}

if (codice.length === 4 && nome) entra(); else disegna();
