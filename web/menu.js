// Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
'use strict';
const menu = $('menu'), editor = $('editor');

const toggle = (key, on) => `<button class="opt" role="switch" aria-checked="${!!on}" data-toggle="${key}"><span>${t(key)}</span><i class="switch"></i></button>`;
const pick = (key, values) => `<div class="opt"><span>${t(key)}</span><div class="pick">${values.map(v => `<button data-pick="${key}" data-value="${v}" class="${settings[key] === v ? 'on' : ''}">${t(v)}</button>`).join('')}</div></div>`;

function renderMenu() {
  menu.innerHTML = `<header>${LOGO}<h1>${t('title')}</h1></header><div class="cols"><div>
    <h2>${t('elements')}</h2>${['status', 'info', 'compass', 'vehicle'].map(k => toggle('show_' + k, settings.show[k])).join('')}
    <h2>${t('behaviour')}</h2>${['autohide', 'numbers', 'privacy'].map(k => toggle(k, settings[k])).join('')}</div><div>
    <h2>${t('look')}</h2>
    <div class="opt"><span>${t('accent')}</span><div class="pick colors">${Object.keys(ACCENTS).map(a => `<button data-pick="accent" data-value="${a}" aria-label="${a}" class="${settings.accent === a ? 'on' : ''}" style="background:rgb(${ACCENTS[a]})"></button>`).join('')}</div></div>
    <div class="opt"><span>${t('scale')}</span><input type="range" min="70" max="130" step="5" value="${settings.scale}" aria-label="${t('scale')}"><output>${settings.scale}%</output></div>
    ${pick('unit', ['kmh', 'mph'])}
    ${conf.minimapChoice ? `<h2>${t('minimap')}</h2>
    <div class="opt"><span>${t('minimap_when')}</span><div class="pick">${['vehicle', 'always', 'never'].map(v => `<button data-pick="minimap" data-value="${v}" class="${settings.minimap === v ? 'on' : ''}">${t('map_' + v)}</button>`).join('')}</div></div>` : ''}
    </div></div>
    <footer><button class="btn" data-act="edit">${svg('move')}${t('edit')}</button><button class="btn" data-act="reset">${t('reset')}</button><button class="btn main" data-act="close">${svg('check')}${t('done')}</button></footer>`;
}

/** Updates the open menu in place, so switches slide instead of being redrawn. */
function syncMenu() {
  for (const node of menu.querySelectorAll('[data-toggle]')) {
    const key = node.dataset.toggle;
    node.setAttribute('aria-checked', !!(key.startsWith('show_') ? settings.show[key.slice(5)] : settings[key]));
  }
  for (const node of menu.querySelectorAll('[data-pick]')) node.classList.toggle('on', settings[node.dataset.pick] === node.dataset.value);
  menu.querySelector('input').value = settings.scale;
  menu.querySelector('output').textContent = `${settings.scale}%`;
}

async function store(next) {
  settings = next || settings;
  if (Array.isArray(settings.layout)) settings.layout = {};
  applySettings();
  if (!next) await post('save', settings);
}

function openMenu() { menuOpen = true; renderMenu(); menu.hidden = false; }
function closeMenu(tell = true) {
  if (!menuOpen) return;
  menuOpen = false; menu.hidden = true;
  stopEdit();
  if (tell) post('close');
}

menu.addEventListener('click', async e => {
  const node = e.target.closest('button'); if (!node) return;
  const { toggle: key, pick: field, value, act } = node.dataset;
  if (key) {
    if (key.startsWith('show_')) { const k = key.slice(5); settings.show[k] = !settings.show[k]; } else settings[key] = !settings[key];
    store();
  } else if (field) { settings[field] = value; store(); }
  else if (act === 'close') return closeMenu();
  else if (act === 'edit') return startEdit();
  else if (act === 'reset') store(await post('reset'));
  syncMenu();
});
menu.addEventListener('input', e => { settings.scale = Number(e.target.value); applySettings(); syncMenu(); });
menu.addEventListener('change', () => store());

/* drag and drop */
function startEdit() {
  menu.hidden = true; editor.hidden = false;
  editor.querySelector('p').textContent = t('edit_hint');
  editor.querySelector('[data-act=resetLayout]').textContent = t('edit_reset');
  editor.querySelector('[data-act=done]').textContent = t('done');
  document.body.classList.add('editing');
  applySettings();
}
function stopEdit() {
  if (editor.hidden) return;
  editor.hidden = true;
  document.body.classList.remove('editing');
  applySettings();
}
editor.addEventListener('click', e => {
  const act = e.target.dataset.act;
  if (act === 'resetLayout') { settings.layout = {}; store(); }
  if (act === 'done') { stopEdit(); renderMenu(); menu.hidden = false; }
});

let drag = null;
document.addEventListener('pointerdown', e => {
  if (editor.hidden) return;
  const node = e.target.closest('.block'); if (!node) return;
  const box = node.getBoundingClientRect();
  drag = { node, dx: e.clientX - box.left, dy: e.clientY - box.top, w: innerWidth - box.width, h: innerHeight - box.height };
  node.classList.add('drag');
});
document.addEventListener('pointermove', e => {
  if (!drag || (!e.clientX && !e.clientY)) return;      // a stray 0,0 would throw the element into the corner
  const at = (pos, room) => room <= 0 ? 0 : Math.round(Math.min(1, Math.max(0, pos / room)) * 1000) / 10;
  const spot = settings.layout[drag.node.id] = { x: at(e.clientX - drag.dx, drag.w), y: at(e.clientY - drag.dy, drag.h) };
  drag.node.classList.remove('auto');
  drag.node.style.setProperty('--x', spot.x);
  drag.node.style.setProperty('--y', spot.y);
});
document.addEventListener('pointerup', () => {
  if (!drag) return;
  drag.node.classList.remove('drag'); drag = null; store();
});
document.addEventListener('keydown', e => {
  if (e.key !== 'Escape' || !menuOpen) return;
  if (!editor.hidden) { stopEdit(); renderMenu(); menu.hidden = false; } else closeMenu();
});
