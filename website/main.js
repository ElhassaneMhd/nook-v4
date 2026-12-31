// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

// The sentence: choose what you want and what you're doing, and the screen
// above it shows both. Without this script the page keeps its first sentence.
import { drawn } from './island.js';
import { openFeature } from './explorer.js';

// Each want: its words, its room, its picture (or a drawn scene) and what Nook does.
const wants = {
  follow: { say: 'watch a lesson', room: 'play', tab: 'video', how: 'Search YouTube with a word or two and play the lesson above your work.' },
  drop: { say: 'check a clip', room: 'play', tab: 'video', how: 'Drop a video file on the island and it starts playing. You can also paste a link.' },
  lookup: { say: 'look something up', room: 'play', tab: 'browser', how: 'Type a question or an address. The page is still there when you open the island again.' },
  local: { say: 'preview my site', room: 'play', tab: 'browser', how: 'Open localhost in the island and reload after each change.' },
  signed: { say: 'keep a chat open', room: 'play', tab: 'browser', how: 'Sign in to a web app you check all day. Its logins stay on your Mac.' },
  music: { say: 'change the song', room: 'play', shot: 'play-music', tall: 260, how: 'Play has the controls for whatever is playing, and a volume slider for each app.' },
  clipboard: { say: 'find what I copied', room: 'keep', shot: 'keep-clipboard', tall: 378, how: 'Search your clipboard history and pin the lines you paste every day.' },
  files: { say: 'set some files down', room: 'keep', shot: 'keep-files', tall: 378, how: 'Drop files on the notch, then drag them out when you know where they go.' },
  calendar: { say: 'see what’s next', room: 'now', shot: 'now-calendar', tall: 378, how: 'Your calendar is one glance away, with a reminder before each event.' },
  agents: { say: 'check on my agents', room: 'now', shot: 'now-agents', tall: 378, how: 'See which AI coding tasks are running and how much of your limit is left.' },
  windows: { say: 'line up my windows', room: 'desk', shot: 'desk-windows', tall: 324, how: 'Send a window to a half, a third or the whole screen with one click.' },
  upkeep: { say: 'tidy my Mac', room: 'mac', shot: 'mac-upkeep', tall: 330, how: 'Clear caches, remove apps with their leftovers and install updates.' },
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
const calm = matchMedia('(prefers-reduced-motion: reduce)');
const state = { want: 'follow', work: 'code', ask: 'want' };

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

function show() {
  const want = wants[state.want];
  document.body.dataset.page = want.room;
  slots.want.textContent = want.say;
  part('.how').textContent = want.how;
  laptop.setAttribute('aria-label', `Nook open in the notch to ${want.say.replace(/\bmy\b/g, 'your').replace('what I', 'what you')}, above the work on the screen.`);
  const isle = notch.firstElementChild;
  isle.style.setProperty('--tall', want.tall ?? 378);
  isle.dataset.case = state.want;
  isle.dataset.tab = want.tab ?? '';
  isle.classList.remove('moving', 'fresh');
  isle.innerHTML = want.shot ? `<img class="shot" src="media/${want.shot}.webp" width="860" height="${want.tall}" alt="">` : drawn(state.want);
  if (calm.matches) return;
  // Starts the movement from its first picture.
  void isle.offsetWidth;
  isle.classList.add('moving');
  if (!laptop.classList.contains('first')) isle.classList.add('fresh');
}

function showWork() {
  slots.work.textContent = works[state.work].say;
  work.innerHTML = works[state.work].draw();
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
