// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

// The video player and the browser, drawn with made-up content. The movement is
// CSS and every scene rests on its last picture.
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

export const scenes = {
  follow: () => `<div class="layer one center">${field(typed('watercolor hills'))}</div>
    <div class="layer two">${field('watercolor hills')}<div class="hits">${row('#6f8fc4', 'Paint soft hills in ten minutes', 'Studio Lena')}${row('#4d8f86', 'Three washes every beginner needs', 'Paper and Water')}${row('#f3a65c', 'Mixing a warm evening sky', 'Studio Lena')}</div></div>
    <div class="layer last">${lesson}</div>`,
  drop: () => `<div class="layer one center drop">${svg('<rect x="3" y="5" width="18" height="14" rx="3"/><path fill="currentColor" d="m10 9 5 3-5 3z"/>')}<span>Drop a video here</span></div>
    <div class="layer last">${film}</div><div class="file"><i>${svg('<path fill="currentColor" d="m9 7 8 5-8 5z"/>')}</i>Harbor cut.mov${pointer}</div>`,
  lookup: () => `${address('ferry times lisbon')}<div class="web results"><h5>Ferry times, Cais do Sodré</h5><p>Next boats at 18:20, 18:40 and 19:00.</p><h5>Tickets and prices</h5><p>Pay at the gate with a card or your phone.</p><h5>A day across the river</h5><p>Where to eat, what to see and the last boat home.</p></div>`,
  local: () => `${address('localhost:3000')}<div class="web site"><nav><b>Harbor Café</b><span>Menu</span><span>Find us</span></nav><h5>Coffee by the water.</h5><p>Open every day from seven.</p><span class="order">Order ahead</span></div>`,
  signed: () => `${address('chat.example.com')}<div class="web chat"><nav><b>Studio</b><span>Signed in as Lena</span></nav><p>Are the posters ready?</p><p class="mine">Printing now. Done by four.</p><p class="new">Perfect, I’ll pick them up.</p></div>`,
};

/** The app around a drawn scene: its rooms, the pages of Play and the space below them. */
export const drawn = name => `<div class="open"><div class="roomrow"><span>Now</span><span>Keep</span><span class="on">Play</span><span>Desk</span><span>Mac</span>
  <em>${search}</em><em class="pin">${svg('<path d="M9 3h6l-1 7 3 3H7l3-3zm3 10v8"/>')}</em></div>
  <div class="pane"><div class="pagerow"><span>Now Playing</span><span>Volume mixer</span><span data-tab="browser">Browser</span><span data-tab="video">Video</span><span>Sound</span></div>${buttons}<div class="play">${scenes[name]()}</div></div></div>`;
