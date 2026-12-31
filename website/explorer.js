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
explorer.innerHTML = `<div class="top"><div class="rooms" role="group" aria-label="Rooms">${rooms.map(room =>
  `<button type="button" data-room="${room.id}">${room.name}</button>`).join('')}</div></div>
  <div class="inside"><div class="choose"><p class="count" role="status"></p><div class="list"></div></div>
  <div class="show"><div class="frame"><div class="art" aria-hidden="true"></div></div>
  <div class="say" aria-live="polite"><h3></h3><p></p></div>
  <p class="at"><span></span><a href="#settings">Skip to the settings</a></p></div></div>`;
// The panel stays in view while the space around it scrolls by.
const walk = document.createElement('div');
walk.className = 'walk';
walk.append(explorer);
index.append(walk);
index.classList.add('ready');
const part = name => explorer.querySelector(name);
const find = index.querySelector('.find');
const search = find.querySelector('input');
part('.top').append(find);
const calm = matchMedia('(prefers-reduced-motion: reduce)');
let shown = null;
let inView = false;
const play = () => shown && playScene(part('.art'), shown.name, inView && !calm.matches);
const pick = feature => {
  if (feature === shown) return;
  shown = feature;
  index.dataset.page = feature.room;
  part('.say h3').textContent = feature.name;
  part('.say p').textContent = feature.text;
  const list = part('.list');
  for (const button of list.children) {
    const chosen = button.dataset.name === feature.name;
    button.setAttribute('aria-pressed', chosen);
    // When the list is taller than its space, it follows along.
    if (chosen) list.scrollTop = button.offsetTop - (list.clientHeight - button.offsetHeight) / 2;
  }
  const number = every.indexOf(feature);
  part('.at span').textContent = `${number + 1} of ${every.length}`;
  const room = rooms.find(room => room.id === feature.room);
  const first = every.findIndex(other => other.room === feature.room);
  part('.rooms').style.setProperty('--done', (number - first + 1) / room.features.length);
  play();
};
const fill = (features, status) => {
  part('.count').textContent = status;
  part('.list').classList.toggle('few', features.length < 8);
  part('.list').innerHTML = features.map(({ name, text, room }) => `<button type="button" data-name="${name}" data-page="${room}">
    <span class="ic">${icon(name)}</span><span>${name}<small>${text}</small></span></button>`).join('');
  for (const button of explorer.querySelectorAll('.rooms button')) button.setAttribute('aria-pressed', !search.value.trim() && features[0]?.room === button.dataset.room);
  explorer.classList.toggle('empty', !features.length);
};
// Opens a feature together with its room.
const open = feature => {
  if (search.value || part('.list').dataset.room !== feature.room) {
    search.value = '';
    fill(every.filter(other => other.room === feature.room), rooms.find(room => room.id === feature.room).line);
    part('.list').dataset.room = feature.room;
    const tab = part(`[data-room="${feature.room}"]`);
    part('.rooms').scrollLeft = tab.offsetLeft - 20;
    shown = null;
  }
  pick(feature);
};

// Scrolling and picking share one position, so each always follows the other.
let linked = false;
let step = 130;
let rest = 0;
const measure = () => {
  linked = innerHeight >= 600;
  step = innerWidth <= 760 ? 90 : 130;
  explorer.classList.toggle('linked', linked);
  index.querySelector('.how').hidden = !linked;
  rest = Math.max(8, (innerHeight - explorer.offsetHeight) / 2);
  explorer.style.top = `${rest}px`;
  walk.style.height = linked ? `${explorer.offsetHeight + step * every.length}px` : '';
};
const start = () => walk.getBoundingClientRect().top + scrollY - rest;
const follow = () => {
  if (!linked || search.value.trim()) return;
  const number = Math.floor((scrollY - start()) / step);
  open(every[Math.min(every.length - 1, Math.max(0, number))]);
};
const goTo = feature => {
  open(feature);
  if (!linked) return;
  const before = explorer.getBoundingClientRect().top;
  scrollTo({ top: start() + (every.indexOf(feature) + .5) * step, behavior: 'instant' });
  const moved = before - explorer.getBoundingClientRect().top;
  if (Math.abs(moved) > 1 && !calm.matches) {
    explorer.animate([{ transform: `translateY(${moved}px)` }, { transform: 'none' }], { duration: 350, easing: 'cubic-bezier(.3,.7,.2,1)' });
  }
};
const plainText = text => text.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/’/g, "'");
find.hidden = false;
search.addEventListener('input', () => {
  const typed = plainText(search.value).split(/\s+/).filter(Boolean);
  if (!typed.length) {
    part('.list').dataset.room = '';
    return goTo(shown);
  }
  const found = every.filter(({ name, text, where }) => {
    const all = plainText(`${name} ${text} ${where}`);
    return typed.every(word => all.includes(word));
  });
  fill(found, found.length ? `${found.length} ${found.length === 1 ? 'feature' : 'features'} found` : 'Nothing matches. Try another word.');
  part('.list').dataset.room = '';
  shown = found.length ? null : shown;
  if (found.length) pick(every.find(feature => feature.name === found[0].name));
});
explorer.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (button?.dataset.room) goTo(every.find(feature => feature.room === button.dataset.room));
  else if (button) {
    const feature = every.find(feature => feature.name === button.dataset.name);
    if (search.value.trim()) pick(feature);
    else goTo(feature);
  }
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
  next.focus({ preventScroll: true });
  next.click();
});
new ResizeObserver(([{ contentRect }]) => part('.art').style.setProperty('--fit', contentRect.width / 540)).observe(part('.frame'));
new IntersectionObserver(([entry]) => { inView = entry.isIntersecting; if (inView) play(); }, { threshold: .4 }).observe(part('.frame'));
open(every[0]);
measure();
follow();
addEventListener('resize', () => { measure(); follow(); });
addEventListener('scroll', follow, { passive: true });

// The settings sidebar borrows the same icons.
const pageIcons = {
  general: 'Volume mixer', features: 'Quick panel', notch: 'The island', shortcuts: 'Super key', advanced: 'Quick toggles',
  clipboard: 'Clipboard history', screenshot: 'Screenshots', switcher: 'Window switcher', mouse: 'Mouse scroll direction',
  energy: 'Keep awake', cleaner: 'Cleaner', radialmenu: 'Radial menu',
};
for (const [id, name] of Object.entries(pageIcons)) {
  document.querySelector(`label[for="set-${id}"]`).insertAdjacentHTML('afterbegin', `<span class="ic">${icon(name)}</span>`);
}
