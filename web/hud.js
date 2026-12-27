'use strict';
{
const $ = i => document.getElementById(i), hud = $('hud'), body = document.body;
const GAME = typeof GetParentResourceName === 'function';
const post = (name, data) => GAME ? fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', body: JSON.stringify(data || {}) }).then(r => r.json()).catch(() => ({})) : Promise.resolve({});

/* ---------- what there is ---------- */
const ICON = { hunger: 'M4 11a8 7 0 0 1 16 0zM3 13h18v2H3zM4 17h16a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4z', thirst: 'M12 2c4 5 7 8.5 7 12.5a7 7 0 0 1-14 0C5 10.5 8 7 12 2z', stamina: 'M13 2 5 13h6l-1 9 9-12h-6z', stress: 'M2 11h5l2-6 4 13 3-9 1.5 4H22v2h-6l-.5-1L13 22 9 10l-.7 3H2z' };
const GROUPS = {
  'You': { job: 'Job', rank: 'Rank', sign: 'Callsign', duty: 'On or off duty', id: 'ID', clock: 'Time', weather: 'Weather', cash: 'Cash', bank: 'Bank' },
  'Where you are': { map: 'Minimap', trip: 'Distance and next turn', street: 'Street', cross: 'Cross street', zone: 'Area', postal: 'Postal', compass: 'Compass', marks: 'Markers on the compass' },
  'Your body': { health: 'Health', armor: 'Armor', hunger: 'Hunger', thirst: 'Thirst', stamina: 'Stamina', stress: 'Stress', voice: 'Voice' },
  'Vehicle and weapon': { speed: 'Speed', gear: 'Gear', rpm: 'Engine speed (RPM)', fuel: 'Fuel', engine: 'Engine health', belt: 'Seatbelt warning', nitro: 'Nitro', miles: 'Mileage', lights: 'Lights and turn signals', alt: 'Altitude (helicopter)', weapon: 'Ammo' },
};
const SMART = ['armor', 'hunger', 'thirst', 'stamina', 'stress', 'voice', 'fuel', 'engine', 'health'];
const NEED = { armor: v => v > 0, hunger: v => v < 50, thirst: v => v < 50, stamina: v => v < 95, stress: v => v > 0, fuel: v => v < 25, engine: v => v < 60, health: v => v < 90, voice: v => !!v };
const NAMES = { notes: 'Notifications', map: 'Minimap', life: 'Health and armor', needs: 'Hunger, thirst and more', place: 'Street and postal', voice: 'Voice', compass: 'Compass', who: 'Job and rank', money: 'Money', pid: 'Time and ID', gun: 'Ammo', car: 'Speedometer' };
const TURN = { 3: 'M9 3 2 10l7 7v-5h7v9h4V8H9z', 4: 'm15 3 7 7-7 7v-5H8v9H4V8h11z', 5: 'M12 2 5 10h5v12h4V10h5z', 1: 'M9 22V9a3 3 0 0 1 6 0v3h-4l6 7 6-7h-4V9A7 7 0 0 0 5 9v13z' };
TURN[6] = TURN[3]; TURN[7] = TURN[4];

$('needs').innerHTML = Object.entries(ICON).map(([k, d]) => `<div data-i="${k}"><span class="ring"></span><svg viewBox="0 0 24 24"><path d="${d}"/></svg><span class="line"><i></i></span></div>`).join('');
let tape = '';
for (let d = -180; d <= 540; d += 15) { const n = (d + 360) % 360, m = { 0: 'N', 45: 'NE', 90: 'E', 135: 'SE', 180: 'S', 225: 'SW', 270: 'W', 315: 'NW' }[n]; tape += `<span class="${m ? 'm' : ''}" style="left:${d * .2 / (m ? 1.2 : 1)}em">${m || n}</span>`; }
$('strip').innerHTML = tape + '<div id="mks" data-i="marks"></div>';

/* ---------- what each player picked ---------- */
let START = { speedo: 'round', life: 'rings', unit: 'mph', map: 'on', size: 100, dark: true, notifications: 'on', sound: true, show: {} }, most = 4, room = false, space = 0, edge = -1, never = [], sign = '$';
const fresh = () => ({ all: num(START.size, 70, 140, 100), notes: one(START.notifications, ['on', 'big', 'off'], 'on'), ding: START.sound !== false, speedo: START.speedo, life: START.life, unit: START.unit, map: START.map, col: '', dark: START.dark !== false, fix: { x: 0, y: 0, w: 100, h: 100 }, show: { armor: 'need', hunger: 'need', thirst: 'need', stamina: 'need', stress: 'need', engine: 'need', ...START.show }, pos: {} });
const one = (v, list, def) => list.includes(v) ? v : def, num = (v, lo, hi, def) => Number.isFinite(+v) && v !== null && v !== '' ? Math.min(hi, Math.max(lo, +v)) : def;
let P = fresh();
function load(raw) { // only takes what makes sense, so a broken save can't break the HUD
  const f = fresh(); raw = raw && typeof raw === 'object' ? raw : {};
  const o = { all: num(raw.all, 70, 140, f.all), notes: one(raw.notes, ['on', 'big', 'off'], f.notes), ding: raw.ding ?? f.ding, dark: raw.dark ?? f.dark, speedo: one(raw.speedo, ['clean', 'round', 'wide'], f.speedo), life: one(raw.life, ['lines', 'blocks', 'rings'], f.life), unit: one(raw.unit, ['mph', 'km/h'], f.unit), map: one(raw.map, ['on', 'car', 'off'], f.map), col: /^#[0-9a-f]{6}$/i.test(raw.col) ? raw.col : '', fix: {}, show: { ...f.show }, pos: {} };
  const x = raw.fix || {}; o.fix = { x: num(x.x, -6, 6, 0), y: num(x.y, -6, 6, 0), w: num(x.w, 80, 120, 100), h: num(x.h, 80, 120, 100) };
  for (const g of Object.values(GROUPS)) for (const k in g) { const v = raw.show?.[k]; if (v === 'on' || v === 'off' || v === 'need' && SMART.includes(k)) o.show[k] = v; }
  for (const id in NAMES) { const q = raw.pos?.[id]; if (q) o.pos[id] = { k: num(q.k, .6, 1.7, 1), x: num(q.x, -100, 100, 0), y: num(q.y, -100, 100, 0) }; }
  return o;
}
let saver; const save = () => { clearTimeout(saver); saver = setTimeout(() => post('save', P), 300); };

/* ---------- what the game says ---------- */
const S = { login: false, health: 100, armor: 0, hunger: 100, thirst: 100, stamina: 100, stress: 0, fuel: 100, engine: 100, nitro: 0, voice: '' };
const V = { hud: false, car: false, map: false, notes: true, low: false };
let edit = false, sel = null, marks = '', tapeFor = '';
const cash = n => (n < 0 ? '-' : '') + sign + Math.abs(n || 0).toLocaleString('en-US');
const dist = m => P.unit === 'mph' ? (m < 305 ? Math.round(m * 3.281 / 25) * 25 + ' ft' : (m / 1609.34).toFixed(1) + ' mi') : (m < 1000 ? Math.round(m / 10) * 10 + ' m' : (m / 1000).toFixed(1) + ' km');
const text = (e, t) => { t = String(t ?? ''); if (e.textContent !== t) e.textContent = t; };
const items = [...hud.querySelectorAll('[data-i]')], parts = Object.fromEntries(items.map(e => [e.dataset.i, e])), part = k => parts[k];
const gone = k => never.includes(k) || room && (k === 'map' || k === 'trip'); // another map script has the map
let measured = ''; // measuring the screen is slow: only when something moved

function draw() {
  const mode = k => gone(k) ? 'off' : k === 'map' ? (P.map === 'off' ? 'off' : 'on') : P.show[k] || 'on', big = $('car');
  body.style.setProperty('--c', P.col || S.color || '#e8edf1'); body.style.setProperty('--s', P.all / 100);
  body.className = [edit && 'edit', drag && 'dragging', (!P.dark || !V.hud) && 'noshade', V.low && 'low', room && 'room', P.life].filter(Boolean).join(' ');
  for (const k of ['job', 'rank', 'sign', 'duty']) text(part(k), S[k]);
  text(part('street'), S.street); text(part('cross'), S.cross && 'near ' + S.cross); text(part('zone'), S.zone); text(part('postal'), S.postal && 'Postal ' + S.postal);
  text(part('clock'), S.clock); text(part('weather'), S.weather); text($('sid'), S.id); text($('cash'), cash(S.cash)); text($('bank'), cash(S.bank));
  const words = { job: S.job, rank: S.rank, sign: S.sign, duty: S.duty, cross: S.cross, zone: S.zone, postal: S.postal, weather: S.weather, street: S.street };
  const vis = {};
  for (const e of items) {
    const k = e.dataset.i; let on = mode(k) === 'on' || mode(k) === 'need' && (edit || NEED[k](S[k]));
    if (k in words && !words[k]) on = false;
    if (k === 'belt' && !S.belt && !edit || k === 'nitro' && !S.nitro && !edit || k === 'weapon' && !S.gun && !edit) on = false;
    if (k === 'trip' && !S.trip || k === 'alt' && !S.air || S.air && (k === 'gear' || k === 'miles') || k === 'miles' && !(S.miles >= 0) || S.bike && ['gear', 'rpm', 'fuel', 'engine', 'lights', 'belt'].includes(k)) on = false;
    vis[k] = on; if (e.classList.contains('p')) continue;
    e.toggleAttribute('hidden', !on);
    const bar = e.classList.contains('line') ? e.firstElementChild : e.querySelector('.line i');
    if (bar && k !== 'rpm') {
      const v = S[k] ?? 0; bar.style.transform = `scaleX(${v / 100})`;
      e.classList.toggle('low', k === 'stress' ? v > 50 : k !== 'nitro' && v < (k === 'engine' ? 60 : k === 'fuel' ? 25 : 50));
      e.style.setProperty('--v', v); e.style.setProperty('--g', v);
      const lost = e.querySelector('em'); if (lost) { lost.style.transform = `scaleX(${v / 100})`; text(e.querySelector('b'), Math.round(v)); e.classList.remove('low'); e.classList.toggle('crit', k === 'health' && v < 30); }
    }
  }
  $('dot').hidden = !(vis.zone && vis.postal); $('dot2').hidden = !((vis.rank || vis.sign) && vis.duty); $('dot3').hidden = !(vis.rank && vis.sign);
  // voice
  const reach = S.reach || 2; $('voice').className = 'p beside ' + (S.voice || '');
  $('voice').querySelectorAll('u').forEach((u, i) => u.classList.toggle('on', i < reach));
  text($('vt'), S.voice === 'radio' ? 'Radio' + (S.channel ? ', channel ' + S.channel : '') : S.voice === 'talk' ? 'Talking' + (S.range ? ', ' + S.range.toLowerCase() : '') : S.range || '');
  // the way
  $('turn').setAttribute('d', TURN[S.turn] || TURN[5]);
  text($('nx'), S.next > 0 && TURN[S.turn] && S.turn !== 1 && S.turn !== 5 ? dist(S.next) : ''); text($('far'), S.trip ? `${dist(S.far)}, ${S.mins} min` : '');
  // compass markers
  if (marks !== S.marks) { marks = S.marks; const m = $('mks'); m.textContent = ''; for (const x of (marks || '').split(',').filter(Boolean)) { const [h, c] = x.split('|'); for (const o of [-360, 0, 360]) { if (+h + o < -180 || +h + o > 540) continue; const i = document.createElement('i'); i.className = 'mk'; i.style.left = (+h + o) * .2 + 'em'; i.style.background = c || 'var(--c)'; m.append(i); } } }
  // ammo
  if (S.gun || edit) {
    const G = S.gun || { label: 'Pistol', clip: 12, size: 12, rest: 36, percent: -1 }, can = G.percent >= 0;
    text($('gname'), G.label); text($('clip'), can ? G.percent + '%' : G.size ? G.clip : 'x' + G.clip); text($('rest'), can || !G.size ? '' : '/ ' + G.rest);
    $('clip').style.color = (can ? G.percent <= 15 : G.size && (!G.clip || G.size > 3 && G.clip <= G.size * .2)) ? '#ff5a4d' : '';
    const n = can ? 20 : Math.min(30, G.size), full = can ? G.percent / 5 : G.size > 30 ? G.clip / G.size * 30 : G.clip, mag = $('mag');
    if (mag.childElementCount !== n) mag.innerHTML = '<i></i>'.repeat(n);
    [...mag.children].forEach((i, x) => i.className = x < Math.ceil(full) ? '' : 'e');
  }
  // vehicle
  const any = (...k) => k.some(x => vis[x]), mi = P.unit === 'mph', driving = S.drive || edit;
  big.className = 'p r ' + P.speedo; body.style.setProperty('--gh', { clean: 23, round: 38, wide: 26 }[P.speedo] + (S.air ? 7 : 0)); body.style.setProperty('--ck', driving ? P.pos.car?.k || 1 : .2);
  text(part('miles'), Math.floor((S.miles || 0) * (mi ? 1 : 1.609)).toLocaleString('en-US') + (mi ? ' mi' : ' km'));
  for (const [i, o] of [['sl', S.left], ['sr', S.right], ['hb', S.beam]]) { $(i).classList.toggle('on', !!o); if (i !== 'hb') $(i).classList.toggle('blink', !!o); }
  for (const [id, k, m] of [['af', 'fuel', 25], ['ae', 'engine', 60]]) { const v = S[k] ?? 0; $(id).querySelector('.v').setAttribute('stroke-dasharray', v / 100 + ' 2'); $(id).style.color = v < m ? '#ffb84d' : '#fff'; }
  for (const u of document.querySelectorAll('.unit')) text(u, P.unit);
  // which pieces show
  const up = { notes: V.notes && (P.notes !== 'off' || live.length > 0), map: V.map, life: any('health', 'armor'), needs: any('hunger', 'thirst', 'stamina', 'stress'), place: any('street', 'cross', 'zone', 'postal'), voice: vis.voice, compass: vis.compass, who: any('job', 'rank', 'sign', 'duty'), money: any('cash', 'bank'), pid: any('id', 'clock', 'weather'), gun: vis.weapon, car: driving && any('speed', 'gear', 'rpm', 'fuel', 'engine', 'belt', 'nitro', 'miles', 'lights', 'alt') };
  // what sits beside the map starts here. Another script's map says where it ends (edge), or we leave room for the size Ryder's Map has
  body.style.setProperty('--after', room ? space > 0 ? space + 'vw' : edge > 0 ? `calc(${edge}vw + 2vh)` : edge === 0 ? '1.6vw' : 'calc(3vw + 30.5vh)' : V.map ? `calc(3vw + ${24.7 * (P.pos.map?.k || 1)}vh*var(--s))` : '1.6vw');
  body.style.setProperty('--lk', P.pos.life?.k || 1); body.style.setProperty('--lw', vis.health && vis.armor ? 14.6 : vis.health || vis.armor ? 7.6 : 0);
  for (const id in NAMES) {
    const e = $(id), q = P.pos[id] || {}, stage = id === 'notes' || id === 'map' ? true : id === 'compass' || id === 'car' ? V.car : V.hud;
    e.classList.toggle('gone', !up[id] || !(stage || edit)); e.style.display = edit && !up[id] ? 'none' : '';
    e.classList.toggle('sel', edit && sel === id); e.style.setProperty('--k', q.k || 1); e.style.setProperty('--x', q.x || 0); e.style.setProperty('--y', q.y || 0);
    e.tabIndex = edit ? 0 : -1;
  }
  const spotKey = [innerWidth, innerHeight, P.all, V.map, live.length, JSON.stringify(P.pos), JSON.stringify(P.fix)].join();
  if (edit || measured !== spotKey) { measured = spotKey;
  const b = $('notes').getBoundingClientRect(), q = P.pos.notes || {};
  $('notes').classList.toggle('moved', !!(q.x || q.y)); $('notes').classList.toggle('up', b.top + b.height / 2 > innerHeight * .55); $('notes').classList.toggle('rt', b.left + b.width / 2 > innerWidth * .6);
  $('map').classList.toggle('top', $('map').getBoundingClientRect().top < innerHeight * .04);
  hole(); }
  $('set').hidden = !menu || edit; $('tools').hidden = !edit;
  if (edit) { text($('oneName'), sel ? 'Size of ' + NAMES[sel].toLowerCase() : 'Click a piece to resize it'); $('size').disabled = $('back').disabled = !sel; $('size').value = (sel && P.pos[sel]?.k || 1) * 100; }
  smooth();
}
let queued = false; const soon = () => { if (!queued) { queued = true; requestAnimationFrame(() => { queued = false; draw(); }); } };

/* ---------- the needle and the numbers glide between updates ---------- */
const now = { speed: 0, rpm: 0, head: 0 }; let run = 0, before = 0;
const nums = [...$('car').querySelectorAll('.num')], gears = [...$('car').querySelectorAll('.gear')], lines = [...$('car').querySelectorAll('.rpm i')], sweep = $('car').querySelector('.sweep'), roll = document.querySelector('.tape div');
function strip() { if (tapeFor === P.unit) return; tapeFor = P.unit; const kmh = P.unit !== 'mph', step = kmh ? 10 : 5; let h = ''; for (let v = 0; v <= (kmh ? 480 : 300); v += step) { const m = v % (kmh ? 40 : 20) === 0, x = v * (kmh ? .15 : .24); h += `<span class="${m ? 'm' : ''}" style="left:${x}em"></span>` + (m ? `<b style="left:${x}em">${v}</b>` : ''); } roll.innerHTML = h; }
function frame(at) {
  const ms = Math.min(50, Math.max(4, at - before)); before = at; // by time, so it moves the same at any FPS
  const slow = 1 - Math.exp(-ms / 50), quick = 1 - Math.exp(-ms / 35);
  run = 0; let busy = false;
  const glide = (k, to, near) => { const d = to - now[k]; if (Math.abs(d) < near) now[k] = to; else { now[k] += d * slow; busy = true; } };
  let to = S.heading || 0; const turn = ((to - now.head) % 360 + 540) % 360 - 180;
  if (Math.abs(turn) < .03) now.head = to; else { now.head = (now.head + turn * quick + 360) % 360; busy = true; }
  $('strip').style.transform = `translateX(${-now.head * .2}em)`;
  if (S.drive || edit) {
    glide('speed', S.speed || 0, .05); glide('rpm', S.rpm || 0, .004); strip();
    const kmh = P.unit !== 'mph', v = Math.round(now.speed * (kmh ? 3.6 : 2.23694)), t = String(v), z = '0'.repeat(Math.max(0, 3 - t.length)), hot = now.rpm > .88 && !S.air, html = (z ? `<s>${z}</s>` : '') + t;
    for (const e of nums) if (e.dataset.v !== html) { e.dataset.v = html; e.innerHTML = html; }
    for (const e of gears) { text(e, S.gear); e.classList.toggle('red', hot); }
    for (const e of lines) { e.style.transform = `scaleX(${now.rpm})`; e.style.background = hot ? '#ff5a4d' : ''; }
    sweep.setAttribute('stroke-dasharray', now.rpm + ' 2'); sweep.setAttribute('stroke', hot ? '#ff5a4d' : 'var(--c)'); $('tip').setAttribute('transform', `rotate(${150 + 240 * now.rpm} 120 120)`);
    roll.style.transform = `translateX(${-now.speed * (kmh ? 3.6 * .15 : 2.23694 * .24)}em)`;
    if (S.air) { $('hz').setAttribute('transform', `rotate(${S.roll || 0} 24 24) translate(0 ${Math.max(-14, Math.min(14, (S.pitch || 0) * .4))})`); text($('alt'), P.unit === 'mph' ? Math.round((S.high || 0) * 3.281).toLocaleString('en-US') + ' ft' : Math.round(S.high || 0) + ' m'); }
  }
  if (busy) smooth();
}
function smooth() { if (!run) run = requestAnimationFrame(frame); }

/* ---------- the map: tell the game where the frame is ---------- */
let mapSent = '', mapTimer;
function mapRect() { // parts of the screen, 0 to 1
  const k = P.all / 100 * (P.pos.map?.k || 1), vh = innerHeight / 100, w = 24.7 * k * vh, h = 20 * k * vh, q = P.pos.map || {};
  const left = innerWidth * .016 + (q.x || 0) / 100 * innerWidth, bottom = 5.75 * vh - (q.y || 0) * vh, f = P.fix;
  return { left: left / innerWidth + f.x / 100, bottom: bottom / innerHeight + f.y / 100, wide: w / innerWidth * f.w / 100, high: h / innerHeight * f.h / 100 };
}
/* the dark corners stay off the map, so it keeps its full brightness */
function hole() {
  if (!V.map) { $('shade').style.clipPath = ''; return; }
  const r = mapRect(), W = innerWidth, H = innerHeight, x = r.left * W, y = (1 - r.bottom - r.high) * H, x2 = x + r.wide * W, y2 = (1 - r.bottom) * H;
  $('shade').style.clipPath = `path(evenodd,"M0 0H${W}V${H}H0ZM${x} ${y}H${x2}V${y2}H${x}Z")`;
}
function placeMap() {
  hole();
  clearTimeout(mapTimer); mapTimer = setTimeout(() => {
    const r = mapRect(), key = JSON.stringify(r);
    if (key !== mapSent) { mapSent = key; post('map', r); }
  }, 120);
}

/* ---------- moving ---------- */
let drag = null;
const spot = id => P.pos[id] ||= { k: 1, x: 0, y: 0 };
function keep(id) { const r = $(id).getBoundingClientRect(); if (!r.width) return; const dx = Math.max(-r.left, 0) || Math.min(innerWidth - r.right, 0), dy = Math.max(-r.top, 0) || Math.min(innerHeight - r.bottom, 0); if (Math.abs(dx) > .5) spot(id).x += dx / innerWidth * 100; if (Math.abs(dy) > .5) spot(id).y += dy / innerHeight * 100; }
const settle = () => { draw(); for (const id in P.pos) keep(id); draw(); placeMap(); save(); };
hud.addEventListener('pointerdown', e => { const p = e.target.closest('.p'); if (!edit || !p) return; e.preventDefault(); p.focus(); sel = p.id; const q = spot(sel); drag = { x: e.clientX, y: e.clientY, ox: q.x, oy: q.y }; p.setPointerCapture(e.pointerId); draw(); });
hud.addEventListener('pointermove', e => { if (!drag) return; const q = spot(sel); q.x = drag.ox + (e.clientX - drag.x) / innerWidth * 100; q.y = drag.oy + (e.clientY - drag.y) / innerHeight * 100; draw(); keep(sel); draw(); });
for (const t of ['pointerup', 'pointercancel']) hud.addEventListener(t, () => { if (drag) { drag = null; draw(); placeMap(); save(); } });
hud.addEventListener('focusin', e => { const p = e.target.closest('.p'); if (edit && p && sel !== p.id) { sel = p.id; draw(); } });
hud.addEventListener('keydown', e => { const m = { ArrowLeft: [-.2, 0], ArrowRight: [.2, 0], ArrowUp: [0, -.35], ArrowDown: [0, .35] }[e.key]; if (!edit || !sel || !m) return; e.preventDefault(); const q = spot(sel); q.x += m[0]; q.y += m[1]; draw(); keep(sel); draw(); placeMap(); save(); });

/* ---------- the settings menu ---------- */
let menu = false;
function form() {
  $('all').value = P.all; $('col').value = P.col; $('dark').checked = P.dark; $('nmode').value = P.notes; $('ding').checked = P.ding; $('speedo').value = P.speedo; $('lifeSel').value = P.life; $('unit').value = P.unit;
  for (const k of 'xywh') $('f' + k).value = P.fix[k];
  $('mapfit').hidden = gone('map');
  $('list').innerHTML = Object.entries(GROUPS).map(([g, l]) => `<h2>${g}</h2>` + Object.entries(l).filter(([k]) => !gone(k)).map(([k, n]) => `<div class="row"><label for="s-${k}">${n}</label><select id="s-${k}" data-k="${k}"><option value="on">On</option>${k === 'map' ? '<option value="car">Only in a vehicle</option>' : ''}${SMART.includes(k) ? '<option value="need">When it matters</option>' : ''}<option value="off">Off</option></select></div>`).join('')).join('');
  for (const x of $('list').querySelectorAll('select')) x.value = x.dataset.k === 'map' ? P.map : P.show[x.dataset.k] || 'on';
}
$('list').addEventListener('change', e => { const k = e.target.dataset.k; if (k === 'map') P.map = e.target.value; else P.show[k] = e.target.value; settle(); });
$('all').oninput = e => { P.all = +e.target.value; settle(); };
$('col').onchange = e => { P.col = e.target.value; settle(); };
$('dark').onchange = e => { P.dark = e.target.checked; settle(); };
$('ding').onchange = e => { P.ding = e.target.checked; save(); };
for (const [id, k] of [['nmode', 'notes'], ['speedo', 'speedo'], ['lifeSel', 'life'], ['unit', 'unit']]) $(id).onchange = e => { P[k] = e.target.value; settle(); };
for (const k of 'xywh') $('f' + k).oninput = e => { P.fix[k] = +e.target.value; placeMap(); save(); };
$('move').onclick = () => { edit = true; sel = null; draw(); if (P.notes !== 'off' && !live.length) notify({ type: 'info', title: 'A notification', text: 'This is where they show up.', time: 600000, quiet: true, id: 'sample' }); };
const stopEdit = () => { edit = false; sel = null; drag = null; const n = live.find(x => x.key === 'sample'); if (n) drop(n); document.activeElement?.blur(); draw(); };
$('done').onclick = stopEdit;
$('back').onclick = () => { if (sel) { delete P.pos[sel]; settle(); } };
$('size').oninput = e => { if (sel) { spot(sel).k = e.target.value / 100; settle(); } };
$('reset').onclick = () => { P = fresh(); form(); settle(); };
const close = () => { menu = false; stopEdit(); post('close'); };
$('close').onclick = close;
addEventListener('keydown', e => { if (e.key === 'Escape' && menu) edit ? stopEdit() : close(); });

/* ---------- notifications ---------- */
const KIND = { info: ['#5aa2ff'], success: ['#6fce8b'], warning: ['#ffb84d'], error: ['#ff5a4d'] };
const list = $('notes').firstElementChild; let live = [], audio;
function ding(type, sound) {
  if (!P.ding) return;
  if (GAME) return post('sound', { type, sound });
  // in a browser there are no GTA sounds: a stand-in
  try {
    audio ||= new AudioContext(); if (audio.state === 'suspended') audio.resume(); const t = audio.currentTime;
    ({ error: [330, 247], warning: [440, 440], success: [523, 784] }[type] || [659]).forEach((f, i) => { const o = audio.createOscillator(), g = audio.createGain(), at = t + i * .09; o.frequency.value = f; g.gain.setValueAtTime(0, at); g.gain.linearRampToValueAtTime(.06, at + .01); g.gain.exponentialRampToValueAtTime(.0001, at + .5); o.connect(g).connect(audio.destination); o.start(at); o.stop(at + .55); });
  } catch {}
}
/* ox_lib texts may have **bold** and line breaks. Built from text, never as HTML, so nobody can sneak code in */
function write(e, t) { e.textContent = ''; String(t).replace(/<br\s*\/?>/gi, '\n').split('\n').forEach((l, i) => { if (i) e.append(document.createElement('br')); l.trim().split(/\*\*(.+?)\*\*/).forEach((s, j) => { if (!s) return; if (j % 2) { const b = document.createElement('strong'); b.textContent = s; e.append(b); } else e.append(s); }); }); }
/* rows: { k, v } = a name and what it is, on = this one is yours, { h } = a small heading */
function table(e, rows) {
  e.textContent = ''; e.closest('.nt').classList.toggle('big', (rows || []).length > 26);
  for (const r of rows || []) { const d = document.createElement('div'); d.className = r.h ? 'h' : r.on ? 'on' : ''; for (const t of r.h ? [r.h] : [r.k, r.v]) { const s = document.createElement('span'); s.textContent = t ?? ''; d.append(s); } e.append(d); }
}
function drop(n) { clearTimeout(n.timer); live = live.filter(x => x !== n); soon(); n.el.classList.add('off'); setTimeout(() => n.el.remove(), 420); }
function notify({ id, type = 'info', title, text: words, rows, time = 5000, quiet, sound, force }) {
  if (!force && (P.notes === 'off' || P.notes === 'big' && type !== 'warning' && type !== 'error')) return;
  if (!KIND[type]) type = 'info';
  const same = type + '|' + (title || '') + '|' + (words || '') + (rows ? '|rows' : ''), key = id || same;
  let n = live.find(x => x.key === key || x.same === same);
  const el = n ? n.el : document.createElement('div');
  if (!n) { el.className = 'nt'; el.innerHTML = '<div><b></b><p></p><div class="rows"></div></div><span class="x" hidden></span>'; n = { el, key, count: 0 }; live.push(n); list.prepend(el); if (live.length > most) drop(live[0]); }
  else if (n.same !== same) n.count = 0; // the same id with new words: it changes in place
  n.same = same; n.count = rows ? 1 : n.count + 1;
  el.style.setProperty('--nc', KIND[type][0]);
  const b = el.querySelector('b'), p = el.querySelector('p'), x = el.querySelector('.x');
  b.hidden = !title; p.hidden = !words; write(b, title || ''); write(p, words || '');
  if (rows || n.rows) table(el.querySelector('.rows'), n.rows = rows);
  x.hidden = n.count < 2; x.textContent = 'x' + n.count;
  clearTimeout(n.timer); n.timer = setTimeout(() => drop(n), time);
  soon();
  if (!quiet) ding(type, sound);
}

const SAMPLES = [['info', 'Info', 'Your shift starts in 5 minutes.'], ['success', 'Success', 'Your vehicle is parked.'], ['warning', 'Warning', 'You are low on fuel.'], ['error', 'Error', 'You don\'t have enough cash.']];
function samples() { SAMPLES.forEach(([type, title, words], i) => setTimeout(() => notify({ id: 'sample-' + type, type, title, text: words, time: 8000, force: true }), i * 900)); }
$('try').onclick = samples;

/* ---------- messages from the game ---------- */
const pay = $('paid'); let paid = 0;
const ON = {
  show(d) { const was = V.map; Object.assign(V, d); if (V.map && !was) placeMap(); soon(); },
  stats(d) {
    if ('login' in d && !d.login) S.login = false;
    for (const k of ['cash', 'bank']) if (S[k] !== undefined && k in d && d[k] !== S[k] && S.login) { // what you got or paid, next to the money
      const n = d[k] - S[k]; pay.textContent = (n > 0 ? '+' : '') + cash(n); pay.style.color = n > 0 ? '' : '#ff8a80'; pay.classList.remove('go'); void pay.offsetWidth; pay.classList.add('go');
    }
    Object.assign(S, d); soon();
  },
  place(d) { Object.assign(S, d); soon(); },
  trip(d) { const { on, ...x } = d; if (on !== undefined) S.trip = on; Object.assign(S, x); soon(); },
  marks(d) { S.marks = d.list; soon(); },
  car(d) { Object.assign(S, d); soon(); },
  drive(d) { const { on, ...x } = d; Object.assign(S, x); if (on !== undefined && on !== S.drive) { S.drive = on; soon(); } else smooth(); },
  look(d) { if ('heading' in d) S.heading = d.heading; if ('talk' in d) { S.voice = d.talk; soon(); } else smooth(); },
  gun(d) { G = { ...G, ...d }; S.gun = G.on ? G : null; soon(); },
  room(d) { if ('edge' in d) edge = d.edge; if ('on' in d) { room = !!d.on; mapSent = ''; if (menu) form(); } draw(); placeMap(); },
  menu(d) { menu = d.on; if (menu) form(); else stopEdit(); draw(); },
  notify, samples,
};
let G = {};
addEventListener('message', ({ data: m }) => { if (m && ON[m.action]) ON[m.action](m.data || {}); });
addEventListener('resize', () => { mapSent = ''; settle(); });
post('ready').then(r => { Object.assign(START, r.start); most = r.most || 4; never = Array.isArray(r.never) ? r.never : []; room = !!r.room; space = +r.space || 0; sign = r.currency ?? '$'; for (const k in r.colors || {}) if (KIND[k]) KIND[k][0] = r.colors[k]; P = load(r.prefs); mapSent = ''; draw(); placeMap(); });
draw();
}
