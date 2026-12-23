// Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
'use strict';
const $ = id => document.getElementById(id);
const svg = name => `<svg viewBox="0 0 24 24"><path d="${ICONS[name]}"/></svg>`;
const LOGO = `<svg class="logo" viewBox="0 0 780 1000"><path d="${LOGO_PATH}"/></svg>`;
const ACCENTS = { mint: '25,227,177', sky: '77,184,255', violet: '167,139,255', rose: '255,122,172', amber: '255,190,61', white: '240,244,245' };
// x and y work like background-position: 0 = left/top edge, 100 = right/bottom edge, so a block can never leave the screen
const PLACES = { info: { x: 98.200, y: 3 }, compass: { x: 50, y: 2.500 }, vehicle: { x: 98.200, y: 96.500 }, status: { x: 1.500, y: 96.500 } };

let conf = null, settings = null, menuOpen = false;
const sounds = {};
const state = { status: {}, info: {}, vehicle: {}, compass: {}, view: {} };
const t = key => conf.strings[key] || key;

async function post(name, data) {
  try {
    const res = await fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data || {}) });
    return await res.json();
  } catch { return null; }
}

const text = (node, value) => { if (node.textContent !== value) node.textContent = value; };

/* ---------------------------------------------------------------- status */
const tiles = {};
function buildStatus() {
  $('status').innerHTML = '';
  for (const def of conf.status) {
    if (def.name !== 'voice' && !ICONS[def.name]) continue;
    const icon = def.name === 'voice' ? 'mic' : def.name;
    const node = document.createElement('div');
    node.className = `tile ${def.name} gone`;
    node.innerHTML = `${svg(icon)}<div class="fill">${svg(icon)}</div><b></b>`;
    $('status').append(node);
    tiles[def.name] = { def, node, fill: node.querySelector('.fill'), label: node.querySelector('b'), icon };
  }
}

function level(fill, value) {
  const dip = 16, y = 100 - value / 100 * (100 + dip);          // at 100 the V disappears over the edge
  fill.style.clipPath = `polygon(0 ${y}%, 28% ${y + dip}%, 56% ${y}%, 100% ${y}%, 100% 101%, 0 101%)`;
}

/** Voice: the level is the range, the tile lights up while talking. */
function drawVoice(tile) {
  const { node, fill, label } = tile, s = state.status;
  const count = Math.max(1, s.ranges || 3), range = Math.min(count, Math.max(1, s.range || 2));
  const icon = s.muted ? 'mic-off' : s.radio ? 'radio' : 'mic';
  if (tile.icon !== icon) { tile.icon = icon; node.querySelectorAll('path').forEach(p => p.setAttribute('d', ICONS[icon])); }
  node.classList.remove('gone');
  node.classList.toggle('talk', !!(s.talking || s.radio) && !s.muted);
  node.classList.toggle('radio', !!s.radio && !s.muted);
  node.classList.toggle('off', !!s.muted);
  text(label, settings.numbers ? `${range}/${count}` : '');
  level(fill, range / count * 100);
}

function drawTile(name) {
  const tile = tiles[name]; if (!tile) return;
  if (name === 'voice') return drawVoice(tile);
  const { def, node } = tile, s = state.status;
  const value = s[name], known = typeof value === 'number';
  const idle = settings.autohide && (def.hide === 'empty' ? value <= 0 : def.hide === 'full' && value >= 100);
  node.classList.toggle('gone', (!known || idle) && !document.body.classList.contains('editing'));
  if (!known) return;
  node.classList.toggle('low', (def.low !== undefined && value <= def.low) || (def.high !== undefined && value >= def.high));
  text(tile.label, settings.numbers ? String(value) : '');
  level(tile.fill, value);
}

/* ---------------------------------------------------------------- info */
const rows = {};
function buildInfo() {
  $('info').innerHTML = '';
  for (const [name, icon, plain] of [['name', 'pin', true], ['cash', 'cash'], ['bank', 'bank'], ['job', 'job', true], ['id', 'id', true]]) {
    const node = document.createElement('div');
    node.className = `row ${name}${plain ? ' plain' : ''} gone`;
    node.innerHTML = `<div class="ico">${svg(icon)}</div><div class="val"><span></span><small></small></div>`;
    $('info').append(node);
    rows[name] = { node, main: node.querySelector('span'), sub: node.querySelector('small'), shown: null, timer: 0 };
  }
}

function money(value) {
  const { symbol, after } = conf.currency, number = Math.abs(value).toLocaleString(after ? conf.locale : 'en-US');
  return (value < 0 ? '-' : '') + (after ? `${number} ${symbol}` : symbol + number);
}

function drawMoney(name, value) {
  const row = rows[name], from = row.shown;
  if (typeof value !== 'number') { row.shown = null; return; }
  clearInterval(row.timer);
  row.shown = value;
  if (from === null || from === value) { text(row.main, money(value)); return; }

  row.node.querySelector('.delta')?.remove();
  const delta = document.createElement('div');
  delta.className = value < from ? 'delta minus' : 'delta';
  delta.textContent = (value > from ? '+' : '') + money(value - from);
  delta.onanimationend = () => delta.remove();
  row.node.append(delta);

  let step = 0;
  row.timer = setInterval(() => {
    step++;
    text(row.main, money(Math.round(from + (value - from) * step / 12)));
    if (step >= 12) clearInterval(row.timer);
  }, 40);
}

function drawInfo(changed) {
  const s = state.info, secret = settings.privacy;
  for (const name of ['cash', 'bank']) {
    if (name in changed) drawMoney(name, s[name]);
    rows[name].node.classList.toggle('gone', secret || typeof s[name] !== 'number');
  }
  text(rows.name.main, conf.server || '');
  rows.name.node.classList.toggle('gone', !conf.server);
  text(rows.job.main, s.job || '');
  text(rows.job.sub, s.grade || '');
  rows.job.sub.hidden = !s.grade;
  rows.job.node.classList.toggle('gone', !s.job);
  text(rows.id.main, String(s.id || ''));
  rows.id.sub.hidden = true;
  rows.id.node.classList.toggle('gone', secret || !s.id);
}

/* ---------------------------------------------------------------- compass */
const DEG = .34;                                                  // rem per degree
let lastHeading = 0;
function buildCompass() {
  const names = ['n', 'ne', 'e', 'se', 's', 'sw', 'w', 'nw'];
  let html = '';
  for (let d = -75; d <= 435; d += 15) {
    const a = (d + 360) % 360, x = `left:${(d * DEG).toFixed(2)}rem`;
    html += a % 45 ? `<i style="${x}"></i>` : `<span class="${a % 90 ? '' : 'main'}" style="${x}"></span>`;
  }
  $('strip').innerHTML = html;
  let i = 0;
  for (let d = -45; d <= 405; d += 45) $('strip').querySelectorAll('span')[i++].textContent = t('dir_' + names[((d + 360) % 360) / 45]);
}

function drawCompass(changed) {
  const s = state.compass;
  if ('on' in changed) place();
  if ('heading' in changed) {
    const jump = Math.abs(s.heading - lastHeading) > 180;
    lastHeading = s.heading;
    $('strip').style.transition = jump ? 'none' : '';
    $('strip').style.transform = `translateX(${(-s.heading * DEG).toFixed(2)}rem)`;
  }
  text($('street'), s.crossing ? `${s.street} / ${s.crossing}` : s.street || '');
  text($('zone'), s.zone || '');
}

/* ---------------------------------------------------------------- vehicle */
// what each kind of vehicle shows: icon instead of a gear number, engine = RPM and fuel, height row, lamps
const ROAD = ['left', 'engine', 'belt', 'lights', 'lock', 'right'];
const KINDS = {
  car: { engine: true, lamps: ROAD },
  bike: { engine: true, lamps: ROAD },
  bicycle: { icon: 'bicycle', lamps: [] },
  boat: { icon: 'boat', engine: true, lamps: ['engine', 'anchor', 'lights', 'lock'] },
  submarine: { icon: 'submarine', engine: true, height: 'depth', lamps: ['engine', 'lights', 'lock'] },
  heli: { icon: 'heli', engine: true, height: 'altitude', lamps: ['engine', 'lights', 'lock'] },
  plane: { icon: 'plane', engine: true, height: 'altitude', lamps: ['engine', 'wheels', 'lights', 'lock'] },
  train: { icon: 'train', lamps: [] },
  parachute: { icon: 'parachute', height: 'altitude', lamps: [] },
};
const BARS = 26, lamps = {};
let bars = [], lit = 0;
function buildVehicle() {
  $('rpm').innerHTML = Array.from({ length: BARS }, (_, i) => `<i class="${i >= BARS - 4 ? 'red' : ''}" style="height:${(26 + 74 * (i / (BARS - 1)) ** 1.6).toFixed(1)}%"></i>`).join('');
  bars = [...$('rpm').children]; lit = 0;
  $('signals').innerHTML = '';
  for (const name of ['left', 'engine', 'belt', 'wheels', 'anchor', 'lights', 'lock', 'right']) {
    const node = document.createElement('span');
    node.innerHTML = svg(name);
    $('signals').append(node);
    lamps[name] = node;
  }
  $('fuel').querySelector('svg')?.remove();
  $('fuel').insertAdjacentHTML('afterbegin', svg('fuel'));
  $('height').querySelector('i').innerHTML = svg('up');
}

function drawVehicle(changed) {
  const s = state.vehicle;
  if ('on' in changed) place();
  if ('rpm' in changed) {
    const next = Math.round((s.rpm || 0) / 100 * BARS);
    for (let i = Math.min(lit, next); i < Math.max(lit, next); i++) bars[i].className = `${i >= BARS - 4 ? 'red ' : ''}${i < next ? 'on' : ''}`;
    lit = next;
  }
  if ('speed' in changed) {
    const digits = String(s.speed || 0), zeros = '0'.repeat(Math.max(0, 3 - digits.length));
    $('speed').innerHTML = zeros ? `<em>${zeros}</em>${digits}` : digits;
  }
  const kind = KINDS[s.kind] || KINDS.car;
  if ('kind' in changed || 'gear' in changed) {
    if ($('gear').parentNode.classList.toggle('pic', !!kind.icon)) $('gear').innerHTML = svg(kind.icon);
    else text($('gear'), s.gear || 'N');
  }
  if ('kind' in changed) {
    for (const id of ['fuel', 'rpm']) $(id).classList.toggle('gone', !kind.engine);
    $('signals').classList.toggle('gone', !kind.lamps.length);
    $('height').classList.toggle('gone', !kind.height);
    if (kind.height) $('height').querySelector('span').innerHTML = svg(kind.height);
  }
  if ('electric' in changed) $('fuel').querySelector('path').setAttribute('d', ICONS[s.electric ? 'stamina' : 'fuel']);
  if ('height' in changed) drawUnit();
  if ('trend' in changed) $('height').querySelector('i').className = s.trend > 0 ? 'rise' : s.trend < 0 ? 'sink' : '';
  if ('fuel' in changed) {
    $('fuel').querySelector('i').style.transform = `scaleX(${(s.fuel || 0) / 100})`;
    text($('fuel').querySelector('b'), `${s.fuel || 0}%`);
  }
  $('fuel').classList.toggle('low', !!s.fuelLow);
  const look = {
    left: s.left ? 'blink' : '', right: s.right ? 'blink' : '',
    engine: s.engineLow ? 'bad' : s.engine ? 'on' : '',
    belt: !s.hasBelt ? 'gone' : s.belt ? 'on' : 'bad',
    wheels: { down: 'on', moving: 'blink', broken: 'bad', up: '' }[s.wheels] ?? 'gone',     // fixed landing gear has no lamp
    anchor: s.anchor ? 'on' : 'gone',                               // GTA has no anchor key, only some boat scripts use it
    lights: s.lights === 2 ? 'full' : s.lights === 1 ? 'on' : '',
    lock: s.locked ? 'on' : 'gone',                                  // only shown while the doors are locked
  };
  for (const name in lamps) lamps[name].className = kind.lamps.includes(name) ? look[name] : 'gone';
}

function drawUnit() {
  const mph = settings.unit === 'mph', height = state.vehicle.height || 0;
  text($('unit'), t(settings.unit));
  text($('height').querySelector('b'), mph ? `${Math.round(height * 3.281)} ft` : `${height} m`);
}

let hintTimer = 0;
function beltHint() {
  text($('hint'), t('belt_locked'));
  $('hint').classList.add('on');
  clearTimeout(hintTimer);
  hintTimer = setTimeout(() => $('hint').classList.remove('on'), 1800);
}

/* ---------------------------------------------------------------- layout and settings */
function place() {
  const editing = document.body.classList.contains('editing');
  for (const id in PLACES) {
    const node = $(id), own = settings.layout[id], spot = own || PLACES[id];
    node.style.setProperty('--x', spot.x);
    node.style.setProperty('--y', spot.y);
    if (id === 'status') node.classList.toggle('auto', !own);
    const live = id === 'status' || id === 'info' || state[id].on;
    node.classList.toggle('gone', !settings.show[id] || !(live || editing));
  }
  // while moving things the space of the minimap is always kept free, unless it never shows
  const map = editing ? settings.minimap !== 'never' : !!state.view.map;
  $('status').classList.toggle('map', map);
  $('mapframe').classList.toggle('on', map);
  text($('mapframe'), t('minimap'));
}

function applySettings() {
  const root = document.documentElement.style;
  root.setProperty('--brim', ACCENTS[settings.accent]);
  root.setProperty('--scale', settings.scale / 100);
  place();
  $('status').classList.toggle('numbers', settings.numbers);
  Object.keys(tiles).forEach(drawTile);
  drawInfo({});
  drawUnit();
}

const handlers = {
  view(changed) {
    $('hud').classList.toggle('off', !state.view.visible);
    $('bars').classList.toggle('on', !!state.view.cinema);
    if ('map' in changed) place();
  },
  map(changed) { for (const key in changed) document.documentElement.style.setProperty(`--map-${key}`, changed[key]); },
  status(changed) {
    for (const key in changed) if (tiles[key]) drawTile(key);
    if (['range', 'ranges', 'talking', 'radio', 'muted'].some(key => key in changed)) drawTile('voice');
  },
  info: drawInfo, compass: drawCompass, vehicle: drawVehicle, beltHint,
  sound({ name, volume }) {
    const sound = sounds[name] || (sounds[name] = new Audio(`sounds/${name}.ogg`));
    sound.volume = volume;
    sound.currentTime = 0;
    sound.play().catch(() => {});
  },
  menu(data) { data.open ? openMenu() : closeMenu(false); },
};

window.addEventListener('message', ({ data }) => {
  const run = conf && data && handlers[data.type];
  if (!run) return;
  if (state[data.type]) Object.assign(state[data.type], data.data);
  run(data.data);
});

(async () => {
  const data = await post('ready');
  if (!data) return;
  conf = data; settings = data.settings;
  if (Array.isArray(settings.layout)) settings.layout = {};        // an empty Lua table arrives as []
  document.documentElement.lang = conf.locale;
  buildStatus(); buildInfo(); buildCompass(); buildVehicle();
  applySettings();
  drawVehicle({ speed: 0, on: false, kind: 'car' });
})();
