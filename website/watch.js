// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

// The video player and the browser: the plain lists in the page become one
// island that acts out each use. Scrolling and picking share one position.
// The movement is CSS and every scene rests on its last picture, so people
// who prefer less motion see that one.
const watch = document.querySelector('.watch');
const cases = [...watch.querySelectorAll('.uses li')].map(item => ({
  id: item.dataset.case, group: item.closest('div').dataset.tab,
  title: item.querySelector('h4').textContent, text: item.querySelector('p').textContent,
}));

const svg = (body, name = '') => `<svg class="${name}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${body}</svg>`;
const search = svg('<circle cx="10.5" cy="10.5" r="6"/><path d="m15 15 5 5"/>');
const pointer = '<svg class="hand" viewBox="0 0 24 24"><path d="M5 2v17l4.6-4.2 2.9 6.6 2.9-1.3-2.9-6.4H19z" fill="#000" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>';
const typed = text => `<span class="typed" style="--n:${text.length}">${text}</span>`;

// A ferry crossing a harbor at dusk, and a brush painting the same hills.
const film = `<div class="film"><svg viewBox="0 0 640 268" preserveAspectRatio="xMidYMid slice">
  <defs><linearGradient id="dusk" x2="0" y2="1"><stop stop-color="#33276b"/><stop offset=".55" stop-color="#d8637a"/><stop offset="1" stop-color="#ffc27d"/></linearGradient></defs>
  <path fill="url(#dusk)" d="M0 0h640v182H0z"/><circle cx="404" cy="124" r="29" fill="#ffe6b3"/>
  <path fill="#5c3a78" d="M0 150q90-50 190-6t150 20 120 6 180-42v56H0z"/><path fill="#1d2f63" d="M0 180h640v88H0z"/>
  <path stroke="#ffd9a0" stroke-width="3" stroke-linecap="round" opacity=".7" d="M368 194h72m-58 13h50m-64 14h84m-62 15h40"/>
  <g class="boat"><path fill="#fff4e2" d="M212 164h70v18h-70zM226 150h40v14h-40z"/><path fill="#ec5a4d" d="M196 182h112l-13 24H209zM246 134h13v16h-13z"/><path fill="#1d2f63" d="M221 169h9v7h-9zm16 0h9v7h-9zm16 0h9v7h-9z"/></g>
  </svg><div class="line"><i></i></div></div>`;
const lesson = `<div class="film lesson"><svg viewBox="0 0 640 268" preserveAspectRatio="xMidYMid slice">
  <path fill="#c9b295" d="M0 0h640v268H0z"/><path fill="#fffaf0" d="M120 14h400v240H120z"/>
  <g class="wash"><path fill="#f6c58c" d="M138 30h364v92H138z" opacity=".75"/><circle cx="404" cy="86" r="22" fill="#ef8a52"/>
    <path fill="#93a9d6" d="M138 134q52-52 104-20t96-22 92 26 72-12v66H138z"/><path fill="#5f86a8" opacity=".85" d="M138 172q74-46 148-10t120-18 96 16v40H138z"/>
    <path fill="#3f7f78" opacity=".9" d="M138 206q90-34 176-8t188-12v52H138z"/></g>
  <g class="brush"><path d="m502 200 78-104" stroke="#7a4a2c" stroke-width="9" stroke-linecap="round"/><path d="m502 200 14-19" stroke="#2f3b46" stroke-width="14" stroke-linecap="round"/></g>
  </svg><div class="line"><i></i></div></div>`;
const row = (color, title, by) => `<div class="hit"><i style="background:${color}"></i><span><b>${title}</b>${by}</span></div>`;
const field = (text, more = '') => `<div class="field">${search}${text}${more}</div>`;
const address = (text, more = '') => `<div class="address"><em>${svg('<path d="m14 6-6 6 6 6"/>')}</em><em class="dim">${svg('<path d="m10 6 6 6-6 6"/>')}</em>
  <div class="field">${typed(text)}</div>${more}<em>${svg('<path d="M19 12a7 7 0 1 1-2-5l2 2V4m0 5h-5"/>')}</em></div>`;
const buttons = `<div class="controls"><em>${svg('<path d="M14 5h5v5m0-5-6 6M10 19H5v-5m0 5 6-6"/>')}</em><em>${svg('<path fill="currentColor" d="M7 7h10v10H7z"/>')}</em></div>`;

const scenes = {
  follow: () => `<div class="layer one center">${field(typed('watercolor hills'))}</div>
    <div class="layer two">${field('watercolor hills')}<div class="hits">${row('#6f8fc4', 'Paint soft hills in ten minutes', 'Studio Lena')}${row('#4d8f86', 'Three washes every beginner needs', 'Paper and Water')}${row('#f3a65c', 'Mixing a warm evening sky', 'Studio Lena')}</div></div>
    <div class="layer last">${lesson}</div>`,
  drop: () => `<div class="layer one center drop">${svg('<rect x="3" y="5" width="18" height="14" rx="3"/><path fill="currentColor" d="m10 9 5 3-5 3z"/>')}<span>Drop a video here</span></div>
    <div class="layer last">${film}</div><div class="file"><i>${svg('<path fill="currentColor" d="m9 7 8 5-8 5z"/>')}</i>Harbor cut.mov${pointer}</div>`,
  listen: () => `<div class="layer last">${film}</div>`,
  full: () => `<div class="layer last">${film}</div>`,
  lookup: () => `${address('ferry times lisbon')}<div class="web results"><h5>Ferry times, Cais do Sodré</h5><p>Next boats at 18:20, 18:40 and 19:00.</p><h5>Tickets and prices</h5><p>Pay at the gate with a card or your phone.</p><h5>A day across the river</h5><p>Where to eat, what to see and the last boat home.</p></div>`,
  local: () => `${address('localhost:3000')}<div class="web site"><nav><b>Harbor Café</b><span>Menu</span><span>Find us</span></nav><h5>Coffee by the water.</h5><p>Open every day from seven.</p><span class="order">Order ahead</span></div>`,
  signed: () => `${address('chat.example.com')}<div class="web chat"><nav><b>Studio</b><span>Signed in as Lena</span></nav><p>Are the posters ready?</p><p class="mine">Printing now. Done by four.</p><p class="new">Perfect, I’ll pick them up.</p></div>`,
  send: () => `<div class="layer one from">${address('youtube.com/watch', `<em class="to">${svg('<rect x="3" y="5" width="18" height="14" rx="3"/><path fill="currentColor" d="m10 9 5 3-5 3z"/>')}</em>`)}<div class="web clip">${lesson}<h5>Paint soft hills in ten minutes</h5></div></div>
    <div class="layer last">${lesson}</div>`,
};

const stage = document.createElement('div');
stage.className = 'theater';
stage.innerHTML = `<div class="screen" aria-hidden="true">
    <div class="work"><i></i><i></i><i></i><p></p><p></p><p></p><p></p><p></p><p></p><p></p><p></p></div>
    <div class="isle"><div class="open"><div class="roomrow"><span>Now</span><span>Keep</span><span class="on">Play</span><span>Desk</span><span>Mac</span>
      <em>${search}</em><em class="pin">${svg('<path d="M9 3h6l-1 7 3 3H7l3-3zm3 10v8"/>')}</em></div>
      <div class="pane"><div class="pagerow"><span>Now Playing</span><span>Volume mixer</span><span data-tab="browser">Browser</span><span data-tab="video">Video</span><span>Sound</span></div>${buttons}<div class="play"></div></div></div>
      <div class="marks">${svg('<rect x="2" y="5" width="20" height="14" rx="3.5" fill="currentColor"/><path d="m10 9 5 3-5 3z" fill="#000" stroke="none"/>')}${svg('<path fill="currentColor" d="M4 9.500h3L12 5v14l-5-4.500H4z"/><path d="M15.500 9a4 4 0 0 1 0 6M18 6.500a8 8 0 0 1 0 11"/>')}</div></div>
    <div class="cover">${film}</div></div>
  <div class="below"><div class="now" aria-live="polite"><h3></h3><p></p></div>
  ${['video', 'browser'].map(group => `<div class="pickers" role="group" aria-label="${group === 'video' ? 'Video' : 'Browser'}"><b>${group === 'video' ? 'Video' : 'Browser'}</b>${cases.filter(one => one.group === group).map(one => `<button type="button" data-case="${one.id}">${one.title}</button>`).join('')}</div>`).join('')}</div>`;
const walk = document.createElement('div');
walk.className = 'walk';
walk.append(stage);
watch.append(walk);
watch.classList.add('ready');

const part = name => stage.querySelector(name);
const picks = [...stage.querySelectorAll('button')];
const calm = matchMedia('(prefers-reduced-motion: reduce)');
let shown = null, inView = false, linked = false, step = 300;
const show = (one, again) => {
  if (one === shown && !again) return;
  shown = one;
  stage.dataset.case = one.id;
  stage.dataset.tab = one.id === 'send' ? 'video' : one.group;
  part('.now h3').textContent = one.title;
  part('.now p').textContent = one.text;
  part('.play').innerHTML = scenes[one.id]();
  for (const pick of picks) pick.setAttribute('aria-pressed', pick.dataset.case === one.id);
  // Starts the movement again from its first picture.
  stage.classList.remove('moving');
  if (inView && !calm.matches) { void stage.offsetWidth; stage.classList.add('moving'); }
};
const measure = () => {
  linked = innerHeight >= 600;
  step = innerWidth <= 760 ? 220 : 300;
  stage.classList.toggle('linked', linked);
  walk.style.height = linked ? `${stage.offsetHeight + step * cases.length}px` : '';
};
const start = () => walk.getBoundingClientRect().top + scrollY;
const follow = () => {
  if (linked) show(cases[Math.min(cases.length - 1, Math.max(0, Math.floor((scrollY - start()) / step)))]);
};
stage.addEventListener('click', event => {
  const pick = event.target.closest('button');
  if (!pick) return;
  const one = cases.find(one => one.id === pick.dataset.case);
  show(one, true);
  if (linked) scrollTo({ top: start() + (cases.indexOf(one) + .5) * step, behavior: 'instant' });
});
stage.addEventListener('keydown', event => {
  const move = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1 }[event.key];
  const next = move && picks[picks.indexOf(event.target) + move];
  if (!next) return;
  event.preventDefault();
  next.focus({ preventScroll: true });
  next.click();
});
new IntersectionObserver(([entry]) => {
  const was = inView;
  inView = entry.isIntersecting;
  if (inView && !was && shown) show(shown, true);
}, { threshold: .5 }).observe(part('.screen'));
show(cases[0]);
measure();
follow();
addEventListener('resize', () => {
  const inside = linked && start() <= scrollY && scrollY < start() + step * cases.length;
  measure();
  // The use on screen stays, though its place on the page has moved.
  if (inside && linked) scrollTo({ top: start() + (cases.indexOf(shown) + .5) * step, behavior: 'instant' });
  follow();
});
addEventListener('scroll', follow, { passive: true });
