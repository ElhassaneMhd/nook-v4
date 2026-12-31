// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

// The sentence: choose what you want and what you're doing, and the screen
// above it shows both. Without this script the page keeps its first sentence.
import { openPage, fileNames, filePlace } from './island.js';
import { openFeature } from './explorer.js';

// Each want: its words, its room, its picture (or a drawn scene) and what Nook does.
const wants = {
  follow: { say: 'watch a lesson', room: 'play', tab: 'video', how: 'Search YouTube with a word or two and play the lesson above your work.', tip: 'Type “ferry” or “sky” in the search, or drag along the film.' },
  drop: { say: 'check a clip', room: 'play', tab: 'video', how: 'Drop a video file on the island and it starts playing. You can also paste a link.', tip: 'Pause the film, or drag along it.' },
  lookup: { say: 'look something up', room: 'play', tab: 'browser', how: 'Type a question or an address. The page is still there when you open the island again.', tip: 'Click a result, then go back.' },
  local: { say: 'preview my site', room: 'play', tab: 'browser', how: 'Open localhost in the island and reload after each change.', tip: 'Order a coffee, or type another address.' },
  signed: { say: 'keep a chat open', room: 'play', tab: 'browser', how: 'Sign in to a web app you check all day. Its logins stay on your Mac.', tip: 'Write a message and press Return.' },
  music: { say: 'change the song', room: 'play', shot: 'play-music', tall: 260, how: 'Play has the controls for whatever is playing, and a volume slider for each app.', tip: 'Press pause, skip a song or drag the bar.' },
  clipboard: { say: 'find what I copied', room: 'keep', shot: 'keep-clipboard', tall: 378, how: 'Search your clipboard history and pin the lines you paste every day.', tip: 'Click a line and it lands in the work below.' },
  files: { say: 'set some files down', room: 'keep', shot: 'keep-files', tall: 378, how: 'Drop files on the notch, then drag them out when you know where they go.', tip: 'Drag a file out onto the screen, then back in.' },
  calendar: { say: 'see what’s next', room: 'now', shot: 'now-calendar', tall: 378, how: 'Your calendar is one glance away, with a reminder before each event.', tip: 'Pick another day.' },
  agents: { say: 'check on my agents', room: 'now', shot: 'now-agents', tall: 378, how: 'See which AI coding tasks are running and how much of your limit is left.', tip: 'Watch both tasks run, or open another tab.' },
  windows: { say: 'line up my windows', room: 'desk', shot: 'desk-windows', tall: 324, how: 'Send a window to a half, a third or the whole screen with one click.', tip: 'Click a layout and the window behind moves.' },
  upkeep: { say: 'tidy my Mac', room: 'mac', shot: 'mac-upkeep', tall: 330, how: 'Clear caches, remove apps with their leftovers and install updates.', tip: 'Flip a switch, or open another room.' },
};

const lines = (widths, colors) => `<div class="lines">${widths.map((width, i) => `<i style="--l:${width}%;--c:${colors[i % colors.length]}"></i>`).join('')}</div>`;
const works = {
  code: { say: 'write code', draw: () => `<div class="code">${lines([80, 60, 72, 50, 66, 58, 70, 64, 78, 52, 60], ['#4a5282'])}${lines([38, 52, 30, 64, 46, 70, 34, 56, 48, 60, 28, 44, 66, 40, 52, 36, 58], ['#8ea2ff', '#ffb36b', '#77d6c3', '#c9d0ea'])}</div>` },
  essay: { say: 'write an essay', draw: () => `<div class="essay">${lines([55, 100, 96, 99, 92, 60, 100, 97, 94, 99, 45, 100, 96, 98, 90], ['#b9bfd0'])}</div>` },
  poster: { say: 'draw a poster', draw: () => '<div class="poster"><svg viewBox="0 0 900 380" preserveAspectRatio="xMidYMax slice"><path fill="#fff" d="M30 14h840v352H30z"/><path fill="#ffb36b" d="M30 14h840v210H30z"/><circle cx="110" cy="170" r="62" fill="#ec5a4d"/><path fill="#1b7276" d="M30 230q200-80 420-10t420-20v166H30z"/><path fill="#fff" d="M560 316h230v16H560zM560 340h160v11H560z"/><path fill="none" stroke="#3f6bff" stroke-width="3" d="M550 306h250v54H550z"/></svg></div>' },
  mail: { say: 'answer email', draw: () => `<div class="mail">${lines([70, 95, 60, 90, 75, 92, 55, 88, 68, 94, 62, 85], ['#2b3150', '#b9bfd0'])}${lines([40, 100, 96, 92, 58, 99, 94, 97, 35, 28, 90, 97, 60], ['#b9bfd0'])}</div>` },
};

const part = name => document.querySelector(name);
const [laptop, notch, work, endings] = ['.laptop', '.notch', '.work', '.endings'].map(part);
const isle = notch.firstElementChild;
const calm = matchMedia('(prefers-reduced-motion: reduce)');
const state = { want: 'follow', work: 'code', ask: 'want' };

// What the notch can do to the screen behind it.
const LAYOUTS = ['0 50% 0 0', '0 0 0 50%', '0 0 50% 0', '50% 0 0 0', '0', '22% 16% 7% 16%', '0 66.6% 0 0', '0 0 0 33.3%', '0'];
let layout = 4;
function arrange(next) {
  layout = next;
  const win = part('.win');
  win.style.inset = LAYOUTS[next];
  win.classList.toggle('loose', LAYOUTS[next] !== '0');
}
const placed = new Map();
const loose = document.createElement('div');
loose.className = 'loose-files';
work.after(loose);
const desk = {
  calm: () => calm.matches,
  arrange,
  paste(text) {
    const line = part('.paste');
    line.hidden = false;
    line.innerHTML = '<span></span>';
    line.firstChild.textContent = text;
  },
  shelve(inside) { inside.innerHTML = fileNames.map((name, i) => placed.has(i) ? `<i class="gone" style="${spot(i)}"></i>` : tile(i, 'Take out')).join(''); },
};
const spot = i => { const [x, y] = filePlace(i); return `--x:${x};--y:${y}`; };
const tile = (i, verb) => `<button type="button" class="tile" data-file="${i}" style="${spot(i)}" aria-label="${verb} ${fileNames[i]}"></button>`;
function settle() {
  loose.innerHTML = [...placed.keys()].map(i => tile(i, 'Put back')).join('');
  for (const file of loose.children) {
    const { x, y } = placed.get(Number(file.dataset.file));
    file.style.left = `${x * 100}%`;
    file.style.top = `${y * 100}%`;
  }
  const inside = isle.querySelector('.over');
  if (state.want === 'files' && inside) desk.shelve(inside);
}
// Files follow the pointer. A click, or Return, moves one across by itself.
let held = null;
laptop.addEventListener('pointerdown', event => {
  const from = event.target.closest('.tile');
  if (!from || event.button) return;
  event.preventDefault();
  const start = from.getBoundingClientRect();
  held = { i: Number(from.dataset.file), from, ghost: null, x: event.clientX, y: event.clientY, dx: event.clientX - start.left, dy: event.clientY - start.top, id: event.pointerId };
});
addEventListener('pointermove', event => {
  if (!held || event.pointerId !== held.id) return;
  if (!held.ghost) {
    if (Math.hypot(event.clientX - held.x, event.clientY - held.y) < 5) return;
    held.ghost = held.from.cloneNode();
    held.ghost.classList.add('held');
    part('.screen').append(held.ghost);
    held.from.style.opacity = 0;
  }
  const screen = part('.screen').getBoundingClientRect();
  held.ghost.style.left = `${event.clientX - held.dx - screen.left}px`;
  held.ghost.style.top = `${event.clientY - held.dy - screen.top}px`;
});
let dragged = false;
const drop = event => {
  if (!held || event.pointerId !== held.id) return;
  const { i, ghost, from } = held;
  held = null;
  if (!ghost) return;
  dragged = true;
  setTimeout(() => { dragged = false; });
  const screen = part('.screen').getBoundingClientRect(), file = ghost.getBoundingClientRect(), shelf = notch.getBoundingClientRect();
  ghost.remove();
  from.style.opacity = '';
  if (event.type === 'pointercancel') return;
  const inNotch = event.clientX > shelf.left && event.clientX < shelf.right && event.clientY < shelf.bottom;
  if (inNotch) placed.delete(i);
  else {
    const hold = (value, most) => Math.min(most, Math.max(0, value));
    placed.set(i, { x: hold((file.left - screen.left) / screen.width, 1 - file.width / screen.width), y: hold((file.top - screen.top) / screen.height, 1 - file.height / screen.height) });
  }
  settle();
};
addEventListener('pointerup', drop);
addEventListener('pointercancel', drop);
laptop.addEventListener('click', event => {
  const file = event.target.closest('.tile');
  if (file && !dragged) {
    const i = Number(file.dataset.file), box = part('.screen').getBoundingClientRect(), size = file.getBoundingClientRect();
    if (!placed.delete(i)) placed.set(i, { x: .02 + (i % 4) * (size.width / box.width + .015) + (i > 3 ? .5 : 0), y: 1 - size.height / box.height - .02 });
    settle();
    return laptop.querySelector(`[data-file="${i}"]`)?.focus({ preventScroll: true });
  }
  const go = event.target.closest('[data-go]')?.dataset.go;
  if (go === 'search') { location.hash = '#features'; part('.find input').focus({ preventScroll: true }); }
  else if (go === 'settings') location.hash = '#settings';
  else if (go) { choose('want', go); isle.querySelector(`[data-go="${go}"]`)?.focus({ preventScroll: true }); }
  else if (event.target.closest('.peek')) { notch.classList.remove('closed'); isle.querySelector('[data-go]').focus({ preventScroll: true }); }
  // Clicking the work closes the notch, as in the app.
  else if (event.target.closest('.work')) notch.classList.add('closed');
});
notch.addEventListener('pointerenter', event => { if (event.pointerType === 'mouse') notch.classList.remove('closed'); });
laptop.addEventListener('keydown', event => { if (event.key === 'Escape') { notch.classList.add('closed'); notch.querySelector('.peek').focus({ preventScroll: true }); } });

// The two endings become buttons.
const slots = Object.fromEntries([...document.querySelectorAll('.slot')].map(slot => {
  const button = document.createElement('button');
  button.type = 'button';
  button.className = 'slot';
  button.textContent = slot.textContent;
  button.addEventListener('click', () => { state.ask = slot.dataset.ask; list(); });
  slot.replaceWith(button);
  return [slot.dataset.ask, button];
}));

function list() {
  const options = state.ask === 'want' ? wants : works;
  endings.innerHTML = Object.entries(options).map(([id, { say }]) => `<button type="button" data-id="${id}" aria-pressed="${id === state[state.ask]}">${say}</button>`).join('');
  endings.scrollLeft = 0;
  for (const [ask, slot] of Object.entries(slots)) slot.setAttribute('aria-pressed', ask === state.ask);
}

let leave = () => {};
function show() {
  const want = wants[state.want];
  document.body.dataset.page = want.room;
  slots.want.textContent = want.say;
  part('.how').innerHTML = `<span>${want.how}</span> <b>${want.tip}</b>`;
  leave();
  notch.classList.remove('closed');
  isle.style.setProperty('--tall', want.tall ?? 378);
  isle.dataset.case = state.want;
  isle.classList.remove('fresh');
  leave = openPage(isle, state.want, want, desk);
  isle.insertAdjacentHTML('beforeend', '<button type="button" class="peek" aria-label="Open the notch"></button>');
  if (calm.matches || laptop.classList.contains('first')) return;
  void isle.offsetWidth;
  isle.classList.add('fresh');
}

function showWork() {
  slots.work.textContent = works[state.work].say;
  work.innerHTML = `<div class="win">${works[state.work].draw()}<p class="paste in-${state.work}" aria-live="polite" hidden></p></div>`;
  arrange(layout);
}

function choose(ask, id) {
  laptop.classList.remove('first');
  state[ask] = id;
  if (ask === 'want') show(); else showWork();
  for (const button of endings.children) button.setAttribute('aria-pressed', button.dataset.id === state[state.ask]);
}

endings.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (button) choose(state.ask, button.dataset.id);
});
// Arrows move through the endings, as in the app.
endings.addEventListener('keydown', event => {
  const move = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key];
  const next = move && endings.children[[...endings.children].indexOf(event.target) + move];
  if (!next) return;
  event.preventDefault();
  next.focus();
  next.click();
});
list();
show();
showWork();
// The other pictures come in once the page is ready, so choosing one is instant.
addEventListener('load', () => { for (const { shot } of Object.values(wants)) if (shot) new Image().src = `media/${shot}.webp`; });

// Settings: the sidebar opens the page it names.
const settings = part('.settings');
const panes = [...settings.querySelectorAll('figure')];
const openPane = () => {
  const chosen = settings.querySelector('input:checked').id;
  for (const pane of panes) {
    pane.classList.toggle('on', pane.dataset.for === chosen);
    if (pane.dataset.for === chosen) pane.querySelector('img').loading = 'eager';
  }
};
settings.addEventListener('change', openPane);
openPane();

// Halo: pointing at a page lights it, as in the app, and choosing it opens it on this page.
const ring = part('.ring');
const orbs = [...ring.querySelectorAll('a')];
const lit = orbs.map((orb, i) => {
  orb.style.setProperty('--i', i);
  orb.addEventListener('click', () => {
    if (orb.dataset.feature) return openFeature(orb.dataset.feature);
    state.ask = 'want';
    list();
    choose('want', orb.dataset.want);
  });
  const image = new Image(300, 300);
  image.loading = 'lazy';
  image.src = `media/halo-${i}.webp`;
  image.alt = '';
  ring.append(image);
  return image;
});
const point = index => lit.forEach((image, i) => image.classList.toggle('on', i === index));
ring.addEventListener('pointermove', event => {
  const box = ring.getBoundingClientRect();
  const x = (event.clientX - box.left) / box.width - .5, y = (event.clientY - box.top) / box.height - .5, far = Math.hypot(x, y);
  const index = far < .113 || far > .5 ? -1 : (Math.round(Math.atan2(x, -y) / (Math.PI / 4)) + 8) % 8;
  point(index);
  ring.dataset.on = index;
  ring.style.cursor = index < 0 ? '' : 'pointer';
});
ring.addEventListener('pointerleave', () => { point(orbs.indexOf(document.activeElement)); ring.dataset.on = -1; });
ring.addEventListener('click', event => { if (event.target === ring && ring.dataset.on >= 0) orbs[ring.dataset.on].click(); });
ring.addEventListener('focusin', event => point(orbs.indexOf(event.target)));
ring.addEventListener('focusout', () => point(-1));
