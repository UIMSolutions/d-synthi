/* D-Synthi – © 2026 Ozan Nurettin Süel, Apache-2.0 */
'use strict';
const $ = s => document.querySelector(s);

/* ---------- Kopfzeile, Dialog (alle Seiten) ---------- */
$('#language').addEventListener('change', () => $('#language-form').submit());
document.addEventListener('htmx:afterSwap', e => {
  if (e.detail.target.id === 'dialog-body' && !$('#dialog').open) $('#dialog').showModal();
});

/* ---------- Synthesizer (nur Startseite) ---------- */
if ($('#piano')) startSynth();

function startSynth() {
  const lang = document.documentElement.lang;
  const STORE = 'synthesizer.settings';
  let saved = {};
  try { saved = JSON.parse(localStorage.getItem(STORE)) || {}; } catch { /* Vorgaben verwenden */ }
  const save = () => { try { localStorage.setItem(STORE, JSON.stringify(state)); } catch { /* nicht speicherbar */ } };

  /* Regler: Grenzen und Startwerte liefert der Server in data-Attributen */
  const state = { wave: 'saw', target: 'off', values: {} };
  const params = {};
  const senders = { filter: sendFilter, lfo: sendLfo, env: () => { sendEnv(); drawEnv(); } };

  document.querySelectorAll('[data-param]').forEach(input => {
    const d = input.dataset, lo = +d.lo, hi = +d.hi, log = d.log === 'true', id = d.param;
    const number = new Intl.NumberFormat(lang, { minimumFractionDigits: +d.decimals, maximumFractionDigits: +d.decimals });
    const toPos = v => log ? 1000 * Math.log(v / lo) / Math.log(hi / lo) : 1000 * (v - lo) / (hi - lo);
    const update = () => {
      const x = input.value / 1000;
      state.values[id] = log ? lo * Math.pow(hi / lo, x) : lo + (hi - lo) * x;
      const text = number.format(state.values[id]) + (d.unit ? ' ' + d.unit : '');
      $('#v-' + id).textContent = text;
      input.setAttribute('aria-valuetext', text);
    };
    const old = saved.values && saved.values[id];
    input.value = toPos(old >= lo && old <= hi ? old : +d.initial);
    update();
    input.addEventListener('input', () => { update(); save(); senders[d.group](); });
    params[id] = () => state.values[id];
  });
  const val = id => params[id]();

  /* WebSocket */
  let ws;
  const send = o => { if (ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(o)); };
  function sendWave()   { send({ t: 'wave', value: state.wave }); }
  function sendFilter() { send({ t: 'filter', cutoff: val('cutoff'), resonance: val('res') }); }
  function sendLfo()    { send({ t: 'lfo', rate: val('rate'), depth: val('depth'), target: state.target }); }
  function sendEnv()    { send({ t: 'env', attack: val('atk'), decay: val('dec'), sustain: val('sus'), release: val('rel') }); }

  function showStatus(on) {
    const s = $('#status');
    s.textContent = on ? s.dataset.on : s.dataset.off;
    s.className = on ? 'badge bg-green text-green-fg' : 'badge bg-red text-red-fg';
  }
  function connect() {
    ws = new WebSocket(`${location.protocol === 'https:' ? 'wss' : 'ws'}://${location.host}/ws`);
    ws.onopen = () => { showStatus(true); sendWave(); sendFilter(); sendLfo(); sendEnv(); };
    ws.onmessage = e => { const m = JSON.parse(e.data); if (m.t === 'transport') showTransport(m); };
    ws.onclose = () => { showStatus(false); showTransport(null); releaseAll(); setTimeout(connect, 1000); };
  }

  /* Aufnahme und Wiedergabe: der Server kennt den Stand, die Knöpfe zeigen ihn nur an */
  const clock = s => Math.floor(s / 60) + ':' + String(s % 60).padStart(2, '0');
  function showTransport(m) { // null = keine Verbindung
    const recording = !!m && m.state === 'recording', playing = !!m && m.state === 'playing';
    const mark = (b, on) => { b.classList.toggle('active', on); b.setAttribute('aria-pressed', on); };
    mark($('#rec-record'), recording);
    mark($('#rec-play'), playing);
    $('#rec-record').disabled = !m;
    $('#rec-play').disabled = !m || recording || !m.hasRecording;
    $('#rec-stop').disabled = !recording && !playing;
    $('#rec-time').textContent = !m ? clock(0)
      : playing ? clock(m.elapsed) + ' / ' + clock(m.length) : clock(recording ? m.elapsed : m.length);
  }
  const isOn = b => b.getAttribute('aria-pressed') === 'true';
  $('#rec-record').addEventListener('click', e => send({ t: isOn(e.currentTarget) ? 'stop' : 'record' })); // zweiter Klick beendet
  $('#rec-play').addEventListener('click', () => send({ t: 'play' }));
  $('#rec-stop').addEventListener('click', () => send({ t: 'stop' }));

  /* Auswahlknöpfe */
  function group(sel, key, fn) {
    const buttons = [...$(sel).querySelectorAll('button')];
    const show = () => buttons.forEach(b => {
      b.classList.toggle('active', b.dataset.value === state[key]);
      b.setAttribute('aria-pressed', b.dataset.value === state[key]);
    });
    if (buttons.some(b => b.dataset.value === saved[key])) state[key] = saved[key];
    show();
    buttons.forEach(b => b.addEventListener('click', () => { state[key] = b.dataset.value; show(); save(); fn(); }));
  }
  group('#waves', 'wave', sendWave);
  group('#targets', 'target', sendLfo);

  /* Hüllkurven-Vorschau, höchstens einmal pro Bild gezeichnet */
  let frame = 0;
  function drawEnv() { if (!frame) frame = requestAnimationFrame(() => { frame = 0; paintEnv(); }); }
  function paintEnv() {
    const c = $('#env'), dpr = window.devicePixelRatio || 1;
    const W = c.clientWidth, H = c.clientHeight;
    c.width = W * dpr; c.height = H * dpr;
    const g = c.getContext('2d'); g.scale(dpr, dpr);
    const a = val('atk'), d = val('dec'), s = val('sus'), r = val('rel');
    const hold = Math.max(0.1, 0.25 * (a + d + r)), T = a + d + hold + r, pad = 8;
    const X = t => pad + (W - 2 * pad) * t / T, Y = v => pad + (H - 2 * pad) * (1 - v);
    const ts = [0, a, a + d, a + d + hold, T], vs = [0, 1, s, s, 0];

    g.strokeStyle = 'rgba(128,140,160,.45)'; g.lineWidth = 1;
    g.beginPath(); g.moveTo(pad, Y(0)); g.lineTo(W - pad, Y(0));
    for (let i = 1; i < 4; i++) { g.moveTo(X(ts[i]), pad); g.lineTo(X(ts[i]), Y(0)); }
    g.stroke();

    g.strokeStyle = '#4299e1'; g.lineWidth = 2; g.beginPath();
    g.moveTo(X(ts[0]), Y(vs[0]));
    for (let i = 1; i < 5; i++) g.lineTo(X(ts[i]), Y(vs[i]));
    g.stroke();
  }
  window.addEventListener('resize', drawEnv);

  /* Klaviatur: Tasten nach Position (e.code), damit sie auf QWERTY, QWERTZ und AZERTY gleich liegt */
  const CODES = ['KeyA', 'KeyW', 'KeyS', 'KeyE', 'KeyD', 'KeyF', 'KeyT', 'KeyG', 'KeyY', 'KeyH', 'KeyU', 'KeyJ', 'KeyK'];
  const BLACK = { 1: 1, 3: 2, 6: 4, 8: 5, 10: 6 }; // Halbton -> Grenze zwischen weißen Tasten
  const letters = $('#piano').dataset.letters.split(' ');
  const keyEl = {}, down = new Set();

  function press(n)   { if (down.has(n)) return; down.add(n); keyEl[n].classList.add('on');    send({ t: 'noteOn', note: n }); }
  function release(n) { if (!down.delete(n)) return;          keyEl[n].classList.remove('on'); send({ t: 'noteOff', note: n }); }
  function releaseAll() { [...down].forEach(release); }

  CODES.forEach((_, i) => {
    const n = 60 + i, el = document.createElement('div');
    el.className = i in BLACK ? 'bk' : 'wk';
    el.textContent = letters[i];
    if (i in BLACK) el.style.left = BLACK[i] * 12.5 + '%';
    el.addEventListener('pointerdown', e => { e.preventDefault(); el.setPointerCapture(e.pointerId); press(n); });
    el.addEventListener('pointerup', () => release(n));
    el.addEventListener('pointercancel', () => release(n));
    $('#piano').appendChild(el);
    keyEl[n] = el;
  });

  window.addEventListener('keydown', e => {
    const i = CODES.indexOf(e.code);
    if (i < 0 || e.repeat || e.ctrlKey || e.metaKey || e.altKey || e.target.tagName === 'SELECT' || $('#dialog').open) return;
    if (/^[a-z]$/i.test(e.key)) keyEl[60 + i].textContent = e.key.toUpperCase(); // tatsächliche Beschriftung übernehmen
    press(60 + i);
  });
  window.addEventListener('keyup', e => { const i = CODES.indexOf(e.code); if (i >= 0) release(60 + i); });
  window.addEventListener('blur', releaseAll);

  drawEnv();
  connect();
}
