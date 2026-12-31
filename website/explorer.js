// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui
import { icon, playScene } from './features.js';

// Every feature: the plain list in the page becomes a browser. Pick a room,
// pick a feature, watch it work. Without this script the list stays.
const index = document.querySelector('.index');
const rooms = [...index.querySelectorAll('.shelf')].map(shelf => ({
  id: shelf.dataset.page,
  name: shelf.querySelector('h3').textContent,
  line: shelf.querySelector('.head p').textContent,
  features: [...shelf.querySelectorAll('dl > div')].map(item => ({
    room: shelf.dataset.page, name: item.firstChild.textContent, text: item.lastChild.textContent,
  })),
}));
const every = rooms.flatMap(room => room.features.map(feature => ({ ...feature, where: room.name })));
const explorer = document.createElement('div');
explorer.className = 'explorer';
explorer.innerHTML = `<div class="rooms" role="group" aria-label="Rooms">${rooms.map(room =>
  `<button type="button" data-room="${room.id}">${room.name}</button>`).join('')}</div>
  <div class="inside"><div class="choose"><p class="count" role="status"></p><div class="list"></div></div>
  <div class="show"><div class="frame"><div class="art" aria-hidden="true"></div></div>
  <div class="say" aria-live="polite"><h3></h3><p></p></div></div></div>`;
index.append(explorer);
index.classList.add('ready');
const part = name => explorer.querySelector(name);
const find = index.querySelector('.find');
const search = find.querySelector('input');
const calm = matchMedia('(prefers-reduced-motion: reduce)');
let shown = null;
let inView = false;
const play = () => shown && playScene(part('.art'), shown.name, inView && !calm.matches);
const pick = feature => {
  shown = feature;
  index.dataset.page = feature.room;
  part('.say h3').textContent = feature.name;
  part('.say p').textContent = feature.text;
  for (const button of explorer.querySelectorAll('.list button')) button.setAttribute('aria-pressed', button.dataset.name === feature.name);
  play();
};
const fill = (features, status) => {
  part('.count').textContent = status;
  part('.list').classList.toggle('few', features.length < 8);
  part('.list').innerHTML = features.map(({ name, text, room }) => `<button type="button" data-name="${name}" data-page="${room}">
    <span class="ic">${icon(name)}</span><span>${name}<small>${text}</small></span></button>`).join('');
  for (const button of explorer.querySelectorAll('.rooms button')) button.setAttribute('aria-pressed', !search.value.trim() && features[0]?.room === button.dataset.room);
  explorer.classList.toggle('empty', !features.length);
  if (features.length) pick(features[0]);
};
const openRoom = id => {
  search.value = '';
  const room = rooms.find(room => room.id === id);
  fill(room.features, room.line);
};
const plainText = text => text.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/’/g, "'");
find.hidden = false;
search.addEventListener('input', () => {
  const typed = plainText(search.value).split(/\s+/).filter(Boolean);
  if (!typed.length) return openRoom(shown.room);
  const found = every.filter(({ name, text, where }) => {
    const all = plainText(`${name} ${text} ${where}`);
    return typed.every(word => all.includes(word));
  });
  fill(found, found.length ? `${found.length} ${found.length === 1 ? 'feature' : 'features'} found` : 'Nothing matches. Try another word.');
});
explorer.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (button?.dataset.room) openRoom(button.dataset.room);
  else if (button) pick(every.find(feature => feature.name === button.dataset.name));
});
// Arrows move through the list, as in the app.
explorer.addEventListener('keydown', event => {
  const group = event.target.closest('.list, .rooms');
  if (!group || !event.key.startsWith('Arrow')) return;
  const buttons = [...group.children];
  const here = buttons.indexOf(event.target.closest('button'));
  const columns = getComputedStyle(group).gridTemplateColumns.split(' ').length;
  const down = group.matches('.list') ? columns : 1;
  const next = buttons[here + { ArrowRight: 1, ArrowLeft: -1, ArrowDown: down, ArrowUp: -down }[event.key]];
  if (!next) return;
  event.preventDefault();
  next.focus();
  next.click();
});
new ResizeObserver(([{ contentRect }]) => part('.art').style.setProperty('--fit', contentRect.width / 540)).observe(part('.frame'));
new IntersectionObserver(([entry]) => { inView = entry.isIntersecting; if (inView) play(); }, { threshold: .4 }).observe(part('.frame'));
openRoom('now');

// The settings sidebar borrows the same icons.
const pageIcons = {
  general: 'Volume mixer', features: 'Quick panel', notch: 'The island', shortcuts: 'Super key', advanced: 'Quick toggles',
  clipboard: 'Clipboard history', screenshot: 'Screenshots', switcher: 'Window switcher', mouse: 'Mouse scroll direction',
  energy: 'Keep awake', cleaner: 'Cleaner', radialmenu: 'Radial menu',
};
for (const [id, name] of Object.entries(pageIcons)) {
  document.querySelector(`label[for="set-${id}"]`).insertAdjacentHTML('afterbegin', `<span class="ic">${icon(name)}</span>`);
}
