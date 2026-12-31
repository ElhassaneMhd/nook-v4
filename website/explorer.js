// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui
import { icon, playScene } from './features.js';

// Every feature: the plain list in the page becomes one you can search. Scroll
// through it or pick a feature, and the picture beside it acts that one out.
const all = document.querySelector('.all');
const plain = all.querySelector('.plain');
const rooms = [...plain.querySelectorAll('.shelf')].map(shelf => ({ id: shelf.dataset.page, name: shelf.querySelector('h3').textContent }));
const features = [...plain.querySelectorAll('dl > div')].map(item => ({
  room: item.closest('.shelf').dataset.page, name: item.firstChild.textContent, text: item.lastChild.textContent,
}));
// What the short list starts with: something from every room.
const FEW = ['Video', 'Browser', 'Clipboard history', 'Shelf', 'AI Agents', 'Calendar', 'Now Playing', 'Volume mixer',
  'Window layouts', 'Window switcher', 'Screenshots', 'Halo', 'Cleaner', 'Uninstaller', 'Keep awake', 'Command Bar'];

const finder = document.createElement('div');
finder.className = 'finder';
finder.innerHTML = `<p class="status" role="status"></p><div class="stand"><div class="frame"><div class="art" aria-hidden="true"></div></div><h3></h3><p></p></div>
  <div class="items"></div><button type="button" class="more">Show all ${features.length}</button>`;
plain.replaceWith(finder);
const part = name => finder.querySelector(name);
const [items, more, stand] = ['.items', '.more', '.stand'].map(part);
const find = all.querySelector('.find');
const search = find.querySelector('input');
find.hidden = false;

const calm = matchMedia('(prefers-reduced-motion: reduce)');
const phone = matchMedia('(max-width: 760px)');
let shown = null, inView = false, whole = false, pickedAt = null;

const play = () => shown && playScene(part('.art'), shown.name, inView && !calm.matches);
function pick(feature) {
  for (const button of items.querySelectorAll('button')) button.setAttribute('aria-pressed', button.dataset.name === feature.name);
  if (feature === shown) return;
  shown = feature;
  stand.dataset.page = feature.room;
  stand.querySelector('h3').textContent = feature.name;
  stand.querySelector('p').textContent = feature.text;
  play();
}

const row = ({ name, text, room }) => `<button type="button" class="item" data-name="${name}" data-page="${room}" aria-pressed="false">
  <span class="ic">${icon(name)}</span><span><b>${name}</b><small>${text}</small></span></button>`;
const simple = text => text.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/’/g, "'");

function fill() {
  const typed = simple(search.value).split(/\s+/).filter(Boolean);
  const found = typed.length
    ? features.filter(({ name, text, room }) => {
      const words = simple(`${name} ${text} ${rooms.find(one => one.id === room).name}`);
      return typed.every(word => words.includes(word));
    })
    : whole ? features : FEW.map(name => features.find(feature => feature.name === name));
  items.innerHTML = whole && !typed.length
    ? rooms.map(({ id, name }) => `<h3>${name}</h3>${found.filter(({ room }) => room === id).map(row).join('')}`).join('')
    : found.map(row).join('');
  part('.status').textContent = !typed.length ? (whole ? `All ${features.length}, room by room` : `Showing ${found.length} of ${features.length}`)
    : found.length ? `${found.length} ${found.length === 1 ? 'feature' : 'features'}` : 'Nothing by that name. Try a shorter word.';
  stand.style.visibility = found.length ? '' : 'hidden';
  more.hidden = typed.length > 0;
  more.textContent = whole ? 'Show fewer' : `Show all ${features.length}`;
  // What you were looking at stays, if it's still in the list.
  if (found.length) pick(!typed.length && found.includes(shown) ? shown : found[0]);
  pickedAt = scrollY;
}

// The feature in the middle of the window plays as the list goes by. Two on
// one row take turns, left then right.
function follow() {
  if (!inView || (pickedAt !== null && Math.abs(scrollY - pickedAt) < 70)) return;
  pickedAt = null;
  const top = phone.matches ? stand.getBoundingClientRect().bottom : 0;
  const middle = top + (innerHeight - top) / 2;
  let best = null, least = Infinity;
  for (const button of items.querySelectorAll('button')) {
    const box = button.getBoundingClientRect();
    const side = items.clientWidth < box.width * 1.5 ? 0 : button.offsetLeft > items.offsetLeft + box.width / 2 ? 1 : -1;
    const far = Math.abs(box.top + box.height / 2 + side * box.height / 4 - middle);
    if (far < least) { least = far; best = button; }
  }
  if (best && best.dataset.name !== shown?.name) pick(features.find(({ name }) => name === best.dataset.name));
}

items.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (!button) return;
  pickedAt = scrollY;
  pick(features.find(({ name }) => name === button.dataset.name));
});
// Arrows move through the list, as in the app.
items.addEventListener('keydown', event => {
  const buttons = [...items.querySelectorAll('button')];
  const move = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key];
  const next = move && buttons[buttons.indexOf(event.target) + move];
  if (!next) return;
  event.preventDefault();
  next.focus();
  next.click();
});
search.addEventListener('input', fill);
more.addEventListener('click', () => {
  whole = !whole;
  fill();
  if (!whole) all.scrollIntoView({ behavior: 'instant' });
});

/** Shows one feature, for links elsewhere on the page. */
export function openFeature(name) {
  search.value = name;
  fill();
}

new ResizeObserver(([{ contentRect }]) => part('.art').style.setProperty('--fit', contentRect.width / 540)).observe(part('.frame'));
new IntersectionObserver(([entry]) => {
  const was = inView;
  inView = entry.isIntersecting;
  if (inView && !was) { follow(); play(); }
}, { threshold: .4 }).observe(part('.frame'));
let waiting = 0;
addEventListener('scroll', () => { waiting ||= requestAnimationFrame(() => { waiting = 0; follow(); }); }, { passive: true });
fill();

// The settings sidebar borrows the same icons.
const pageIcons = {
  general: 'Volume mixer', features: 'Quick panel', notch: 'The island', shortcuts: 'Super key', advanced: 'Quick toggles',
  clipboard: 'Clipboard history', screenshot: 'Screenshots', switcher: 'Window switcher', mouse: 'Mouse scroll direction',
  energy: 'Keep awake', cleaner: 'Cleaner', radialmenu: 'Radial menu',
};
for (const [id, name] of Object.entries(pageIcons)) {
  document.querySelector(`label[for="set-${id}"]`).insertAdjacentHTML('afterbegin', `<span class="ic">${icon(name)}</span>`);
}
