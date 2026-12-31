// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

// The notch you can use. Most pages are pictures of the real app with buttons
// laid over them; the video player, the browser and the music controls are
// drawn. Everything in it is made up, and nothing leaves the page.
const svg = (body, name = '') => `<svg class="${name}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${body}</svg>`;
const glass = svg('<circle cx="10.5" cy="10.5" r="6"/><path d="m15 15 5 5"/>');
const triangle = svg('<path fill="currentColor" d="M8 5.5 18.5 12 8 18.5z"/>');
const bars = svg('<path stroke-width="4.5" stroke-linecap="butt" d="M8 5v14M16 5v14"/>');
const pointer = '<svg class="hand" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 2v17l4.6-4.2 2.9 6.6 2.9-1.3-2.9-6.4H19z" fill="#000" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>';
const safe = text => text.replace(/[&<>"]/g, sign => `&#${sign.charCodeAt()};`);
const clock = seconds => `${Math.floor(seconds / 60)}:${String(Math.floor(seconds % 60)).padStart(2, '0')}`;

// A ferry crossing a harbor at dusk, and a brush painting the same hills.
const film = `<div class="film"><svg viewBox="0 0 640 268" preserveAspectRatio="xMidYMid slice">
  <defs><linearGradient id="dusk" x2="0" y2="1"><stop stop-color="#33276b"/><stop offset=".55" stop-color="#d8637a"/><stop offset="1" stop-color="#ffc27d"/></linearGradient></defs>
  <path fill="url(#dusk)" d="M0 0h640v182H0z"/><circle cx="404" cy="124" r="29" fill="#ffe6b3"/>
  <path fill="#5c3a78" d="M0 150q90-50 190-6t150 20 120 6 180-42v56H0z"/><path fill="#1d2f63" d="M0 180h640v88H0z"/>
  <path stroke="#ffd9a0" stroke-width="3" stroke-linecap="round" opacity=".7" d="M368 194h72m-58 13h50m-64 14h84m-62 15h40"/>
  <g class="boat"><path fill="#fff4e2" d="M212 164h70v18h-70zM226 150h40v14h-40z"/><path fill="#ec5a4d" d="M196 182h112l-13 24H209zM246 134h13v16h-13z"/><path fill="#1d2f63" d="M221 169h9v7h-9zm16 0h9v7h-9zm16 0h9v7h-9z"/></g>
  </svg></div>`;
const lesson = `<div class="film lesson"><svg viewBox="0 0 640 268" preserveAspectRatio="xMidYMid slice">
  <path fill="#c9b295" d="M0 0h640v268H0z"/><path fill="#fffaf0" d="M120 14h400v240H120z"/>
  <g class="wash"><path fill="#f6c58c" d="M138 30h364v92H138z" opacity=".75"/><circle cx="404" cy="86" r="22" fill="#ef8a52"/>
    <path fill="#93a9d6" d="M138 134q52-52 104-20t96-22 92 26 72-12v66H138z"/><path fill="#5f86a8" opacity=".85" d="M138 172q74-46 148-10t120-18 96 16v40H138z"/>
    <path fill="#3f7f78" opacity=".9" d="M138 206q90-34 176-8t188-12v52H138z"/></g>
  <g class="brush"><path d="m502 200 78-104" stroke="#7a4a2c" stroke-width="9" stroke-linecap="round"/><path d="m502 200 14-19" stroke="#2f3b46" stroke-width="14" stroke-linecap="round"/></g>
  </svg></div>`;

// Boxes are x, y, width and height in the app's points, as in the pictures.
const box = ([x, y, w, h]) => `--x:${x};--y:${y};--bw:${w};--bh:${h}`;
const hot = (place, label, data = '') => `<button type="button" class="hot${place[0] > 430 ? ' far' : ''}" style="${box(place)}" aria-label="${label}" ${data}></button>`;
const TABS = { now: [38, 8, 50, 30, 'Now', 'calendar'], keep: [89, 8, 53, 30, 'Keep', 'clipboard'], play: [143, 8, 48, 30, 'Play', 'music'],
  desk: [192, 8, 52, 30, 'Desk', 'windows'], mac: [245, 8, 50, 30, 'Mac', 'upkeep'] };
const PAGES = {
  now: [[38, 50, 75, 28, 'Calendar', 'calendar'], [172, 50, 80, 28, 'AI Agents', 'agents']],
  keep: [[38, 50, 80, 28, 'Clipboard', 'clipboard'], [119, 50, 50, 28, 'Files', 'files']],
  play: [[38, 50, 95, 28, 'Now Playing', 'music'], [243, 50, 62, 28, 'Browser', 'lookup'], [313, 50, 50, 28, 'Video', 'follow']],
  desk: [], mac: [],
};
const around = room => [...Object.values(TABS), ...PAGES[room]].map(([x, y, w, h, label, go]) => hot([x, y, w, h], label, `data-go="${go}"`)).join('')
  + hot([727, 11, 26, 26], 'Search every feature', 'data-go="search"') + hot([795, 11, 26, 26], 'Settings', 'data-go="settings"');
const drawn = tab => `<div class="open"><div class="roomrow">${Object.values(TABS).map(([, , , , label, go]) => `<button type="button" data-go="${go}" ${label === 'Play' ? 'class="on"' : ''}>${label}</button>`).join('')}
  <button type="button" class="icon" data-go="search" aria-label="Search every feature">${glass}</button></div>
  <div class="pane"><div class="pagerow"><button type="button" data-go="music">Now Playing</button><span>Volume mixer</span>
  <button type="button" data-go="lookup" ${tab === 'browser' ? 'class="on"' : ''}>Browser</button><button type="button" data-go="follow" ${tab === 'video' ? 'class="on"' : ''}>Video</button><span>Sound</span></div><div class="play"></div></div></div>`;
const slider = (label, value) => `<input class="slide" type="range" min="0" max="1000" value="${value * 1000}" style="--v:${value}" aria-label="${label}">`;

/** Puts a page in the island and returns what stops it. */
export function openPage(isle, id, { room, shot, tall, tab }, desk) {
  const ends = [];
  const later = (run, wait) => { const timer = setTimeout(run, wait); ends.push(() => clearTimeout(timer)); };
  const every = (run, wait) => { const timer = setInterval(run, wait); ends.push(() => clearInterval(timer)); };
  isle.innerHTML = shot ? `<img class="shot" src="media/${shot}.webp" width="860" height="${tall}" alt="" draggable="false">${around(room)}<div class="over"></div>` : drawn(tab);
  const inside = isle.querySelector(shot ? '.over' : '.play');
  (builders[id] ?? builders[tab])?.({ id, isle, inside, desk, later, every, ends });
  return () => ends.forEach(end => end());
}

const videos = [
  ['Paint soft hills in ten minutes', 'Studio Lena', '#6f8fc4', 'lesson', 'watercolor hills paint lesson draw art'],
  ['Three washes every beginner needs', 'Paper and Water', '#4d8f86', 'lesson', 'watercolor paint wash beginner lesson art'],
  ['Mixing a warm evening sky', 'Studio Lena', '#f3a65c', 'lesson', 'watercolor sky evening paint lesson color'],
  ['The last ferry home', 'Slow Harbor', '#a8577a', 'film', 'ferry harbor boat sea evening river'],
  ['An hour on the river', 'Slow Harbor', '#5c4a92', 'film', 'river ferry boat music calm sea'],
];

function video({ id, inside, desk, later, every, ends }) {
  let at = 0, playing = false, drop;
  const start = kind => {
    inside.innerHTML = `<div class="film-box">${kind === 'lesson' ? lesson : film}<div class="line"><button type="button" class="toggle"></button>${slider('Move through the video', 0)}<button type="button" class="stop" aria-label="Close the video">${svg('<path fill="currentColor" d="M7 7h10v10H7z"/>')}</button></div></div>`;
    const box = inside.firstChild, toggle = box.querySelector('.toggle'), slide = box.querySelector('.slide');
    const show = () => {
      box.style.setProperty('--p', at);
      box.style.setProperty('--b', Math.sin(at * 40));
      slide.value = at * 1000;
      slide.style.setProperty('--v', at);
    };
    const play = on => { playing = on; toggle.innerHTML = on ? bars : triangle; toggle.setAttribute('aria-label', on ? 'Pause' : 'Play'); };
    at = desk.calm() ? .5 : .06;
    play(!desk.calm());
    show();
    toggle.addEventListener('click', () => play(!playing));
    box.querySelector('.film').addEventListener('click', () => play(!playing));
    slide.addEventListener('input', () => { at = slide.value / 1000; show(); });
    box.querySelector('.stop').addEventListener('click', () => { playing = false; search(''); inside.querySelector('input').focus(); });
    drop = show;
  };
  const search = (words, results = words) => {
    const typed = results.toLowerCase().split(/\s+/).filter(Boolean);
    const found = videos.filter(([title, by, , , tags]) => typed.some(word => `${title} ${by} ${tags}`.toLowerCase().includes(word)));
    inside.innerHTML = `<form class="field">${glass}<input type="text" value="${safe(words)}" placeholder="Search YouTube, or paste a link" aria-label="Search for a video" autocomplete="off" spellcheck="false"></form>
      <div class="hits">${(typed.length ? found : videos.slice(0, 3)).slice(0, 3).map(([title, by, color, kind]) => `<button type="button" class="hit" data-kind="${kind}"><i style="background:${color}">${triangle}</i><span><b>${title}</b>${by}</span></button>`).join('')
        || '<p>This copy only has a few made-up videos. Try “ferry” or “sky”.</p>'}</div>`;
  };
  // Picks what to play, or searches again.
  inside.addEventListener('submit', event => { event.preventDefault(); const words = inside.querySelector('input').value; search(words); inside.querySelector('input').focus(); });
  inside.addEventListener('click', event => { const hit = event.target.closest('[data-kind]'); if (hit) start(hit.dataset.kind); });
  every(() => { if (playing) { at = (at + .1 / 45) % 1; drop(); } }, 100);
  if (desk.calm()) return start(id === 'drop' ? 'film' : 'lesson');
  if (id === 'drop') {
    inside.innerHTML = `<div class="center drop">${svg('<rect x="3" y="5" width="18" height="14" rx="3"/><path fill="currentColor" d="m10 9 5 3-5 3z"/>')}<span>Drop a video here</span></div><button type="button" class="file" data-kind="film"><i>${triangle}</i>Harbor cut.mov${pointer}</button>`;
    return later(() => start('film'), 2100);
  }
  // Shows the way once: types two words, waits, and opens the first video.
  const words = 'watercolor hills';
  search('');
  const field = inside.querySelector('input');
  const steps = [];
  const stop = () => steps.forEach(clearTimeout);
  ends.push(stop);
  for (const kind of ['pointerdown', 'keydown']) inside.addEventListener(kind, stop, { once: true });
  for (let i = 1; i <= words.length; i++) steps.push(setTimeout(() => { field.value = words.slice(0, i); }, 900 + i * 60));
  steps.push(setTimeout(() => search(words), 2200), setTimeout(() => start('lesson'), 4000));
}

const links = [['ferry', 'Ferry times, Cais do Sodré', 'Next boats at 18:20, 18:40 and 19:00.'], ['tickets', 'Tickets and prices', 'Pay at the gate with a card or your phone.'], ['day', 'A day across the river', 'Where to eat, what to see and the last boat home.']];
const linkList = some => some.map(([to, title, text]) => `<h5><button type="button" data-to="${to}">${title}</button></h5><p>${text}</p>`).join('');
const web = {
  results: ['ferry times lisbon', () => `<div class="web results">${linkList(links)}</div>`],
  ferry: ['ferries.example.com', () => `<div class="web"><h5 class="big">Ferry times</h5><table><tr><th>Leaves</th><th>Arrives</th><th>Boat</th></tr><tr><td>18:20</td><td>18:30</td><td>Gaivota</td></tr><tr><td>18:40</td><td>18:50</td><td>Maré</td></tr><tr><td>19:00</td><td>19:10</td><td>Gaivota</td></tr></table></div>`],
  tickets: ['ferries.example.com/tickets', () => '<div class="web"><h5 class="big">Tickets and prices</h5><p>One way is 1.50. A day pass is 6.00.</p><p>Tap a card or your phone at the gate.</p></div>'],
  day: ['harborwalks.example.com', () => '<div class="web"><h5 class="big">A day across the river</h5><p>Take the 10:20 boat, walk the old shipyard and stay for grilled fish.</p><p>The last boat home leaves at 01:20.</p></div>'],
  site: ['localhost:3000', () => '<div class="web site"><nav><b>Harbor Café</b><span>Menu</span><span>Find us</span></nav><h5>Coffee by the water.</h5><p>Open every day from seven.</p><button type="button" class="order">Order ahead</button></div>'],
  chat: ['chat.example.com', () => '<div class="web chat"><nav><b>Studio</b><span>Signed in as Lena</span></nav><div class="talk"><p>Are the posters ready?</p><p class="mine">Printing now. Done by four.</p><p>Perfect, I’ll pick them up.</p></div><form><input type="text" placeholder="Write a message" aria-label="Write a message" autocomplete="off"><button type="submit">Send</button></form></div>'],
  lost: ['', () => `<div class="web results"><h5 class="plain">This copy only knows a few made-up pages.</h5><p>The browser in the app opens any site. Try one of these:</p>${linkList([['results', 'ferry times lisbon', 'A search'], ['site', 'localhost:3000', 'A site you’re building']])}</div>`],
};

function browser({ id, inside, later }) {
  const past = [{ page: { local: 'site', signed: 'chat' }[id] ?? 'results' }];
  let here = 0;
  const button = (label, path, data) => `<button type="button" class="icon" aria-label="${label}" data-move="${data}">${svg(path)}</button>`;
  inside.innerHTML = `<form class="address">${button('Back', '<path d="m14 6-6 6 6 6"/>', -1)}${button('Forward', '<path d="m10 6 6 6-6 6"/>', 1)}
    <input type="text" class="field" aria-label="Search or type an address" autocomplete="off" spellcheck="false">${button('Reload', '<path d="M19 12a7 7 0 1 1-2-5l2 2V4m0 5h-5"/>', 0)}</form><div class="page"></div>`;
  const page = inside.querySelector('.page'), field = inside.querySelector('.address input');
  const show = () => {
    const { page: name, words } = past[here];
    field.value = words ?? web[name][0];
    page.innerHTML = web[name][1]();
    inside.querySelector('[data-move="-1"]').disabled = !here;
    inside.querySelector('[data-move="1"]').disabled = here === past.length - 1;
  };
  const visit = (name, words) => { past.splice(++here, Infinity, { page: name, words }); show(); };
  inside.addEventListener('submit', event => {
    event.preventDefault();
    if (event.target.matches('.address')) {
      const words = field.value.trim(), low = words.toLowerCase();
      if (!low) return show();
      const known = Object.keys(web).find(name => web[name][0] === low) ?? (/localhost|caf/.test(low) ? 'site' : /chat|studio/.test(low) ? 'chat' : /ferr|lisbon|boat/.test(low) ? 'results' : 'lost');
      return visit(known, words);
    }
    const input = event.target.querySelector('input'), talk = inside.querySelector('.talk');
    if (!input.value.trim()) return;
    const say = (text, name) => { const line = document.createElement('p'); line.textContent = text; line.className = name; talk.append(line); talk.scrollTop = talk.scrollHeight; };
    say(input.value.trim(), 'mine new');
    input.value = '';
    later(() => say('Got it, thanks!', 'new'), 1100);
  });
  inside.addEventListener('click', event => {
    const pressed = event.target.closest('button');
    if (!pressed) return;
    if (pressed.dataset.to) visit(pressed.dataset.to);
    else if (pressed.dataset.move) { here = Math.min(past.length - 1, Math.max(0, here + Number(pressed.dataset.move))); show(); }
    else if (pressed.matches('.order')) { pressed.textContent = 'Ordered. Ready in ten minutes'; pressed.classList.add('done'); }
  });
  show();
}

const songs = [['Slow Harbor', 'Paper Lanterns', 227, 0], ['Night Ferry', 'Low Tide', 192, 130], ['Tin Roof', 'Paper Lanterns', 168, 235]];
const player = { song: 0, at: 84, playing: true };

function music({ inside, every }) {
  inside.innerHTML = `<div class="music"><div class="track"><i class="art-crop"></i><div aria-live="polite"><b></b><span></span></div></div>
    <div class="along"><span></span>${slider('Move through the song', 0)}<span></span></div>
    <div class="keys"><button type="button" data-skip="-1" aria-label="Previous song">${svg('<path fill="currentColor" d="M12 6v12l-8-6zM20.5 6v12l-8-6z"/>')}</button><button type="button" class="toggle"></button><button type="button" data-skip="1" aria-label="Next song">${svg('<path fill="currentColor" d="M12 6v12l8-6zM3.5 6v12l8-6z"/>')}</button></div></div>`;
  const part = name => inside.querySelector(name);
  const [left, right] = inside.querySelectorAll('.along span'), slide = part('.slide');
  const tick = () => {
    const long = songs[player.song][2];
    left.textContent = clock(player.at);
    right.textContent = `−${clock(long - player.at)}`;
    slide.value = player.at / long * 1000;
    slide.style.setProperty('--v', player.at / long);
  };
  const show = () => {
    const [title, by, , hue] = songs[player.song];
    part('.track b').textContent = title;
    part('.track span').textContent = by;
    part('.art-crop').style.filter = `hue-rotate(${hue}deg)`;
    part('.toggle').innerHTML = player.playing ? bars : triangle;
    part('.toggle').setAttribute('aria-label', player.playing ? 'Pause' : 'Play');
    tick();
  };
  const skip = by => { player.song = (player.song + by + songs.length) % songs.length; player.at = 0; show(); };
  slide.addEventListener('input', () => { player.at = slide.value / 1000 * songs[player.song][2]; tick(); });
  inside.addEventListener('click', event => {
    const button = event.target.closest('button');
    if (button?.dataset.skip) skip(Number(button.dataset.skip));
    else if (button) { player.playing = !player.playing; show(); }
  });
  every(() => { if (!player.playing) return; player.at++; if (player.at >= songs[player.song][2]) skip(1); else tick(); }, 1000);
  show();
}

const clips = [[[38, 92, 783, 104], 'Thanks for the quick reply. I’ll send the final files on Friday.'], [[38, 203, 783, 105], 'git switch -c harbor-poster'], [[38, 315, 783, 41], 'https://example.com/lisbon/ferry-times']];
function clipboard({ inside, desk }) {
  inside.innerHTML = clips.map(([place, text], i) => hot(place, `Paste “${text}”`, `data-clip="${i}"`)).join('');
  inside.addEventListener('click', event => { const clip = event.target.closest('[data-clip]'); if (clip) desk.paste(clips[clip.dataset.clip][1]); });
}

export const fileNames = ['Brief.pdf', 'Ferry times.txt', 'Logo.png', 'Packing list.txt', 'Ferry at dusk.jpg', 'Harbor poster.png', 'Lookout.jpg', 'Sketch 4.png'];
export const filePlace = i => [44 + 88 * (i % 4), 97 + 98 * (i >> 2), 74, 73];
function files({ inside, desk }) { desk.shelve(inside); }

const week = [[92, 'Sunday, December 27'], [204.5, 'Monday, December 28'], [317, 'Tuesday, December 29'], [429.6, ''], [542, 'Thursday, December 31'], [655, 'Friday, January 1'], [767, 'Saturday, January 2']];
const plans = { 1: ['Print the posters', '10:00 AM'], 4: ['Dinner by the river', '8:00 PM'], 6: ['Ferry to the old shipyard', '10:20 AM'] };
function calendar({ inside }) {
  inside.innerHTML = week.map(([x, name], i) => hot([x - 24, 92, 48, 48], name || 'Today, December 30', `data-day="${i}" aria-pressed="${i === 3}"`)).join('') + '<div class="plans" aria-live="polite" hidden></div>';
  const list = inside.querySelector('.plans');
  inside.addEventListener('click', event => {
    const day = event.target.closest('[data-day]');
    if (!day) return;
    for (const other of inside.querySelectorAll('[data-day]')) other.setAttribute('aria-pressed', other === day);
    const i = Number(day.dataset.day), plan = plans[i];
    list.hidden = i === 3;
    list.innerHTML = `<span>${week[i][1]}</span>${plan ? `<div><b>${plan[0]}</b>${plan[1]}</div>` : '<p>Nothing planned.</p>'}`;
  });
}

function agents({ inside, every }) {
  const tasks = [[770, 227, 252, '#e38a6b'], [770, 259, 95, '#8099f5']];
  inside.innerHTML = tasks.map(([x, y, , color]) => `<span class="running" style="${box([x, y, 40, 17])};color:${color}"></span>`).join('');
  const show = () => tasks.forEach((task, i) => { inside.children[i].textContent = clock(task[2]++); });
  show();
  every(show, 1000);
}

const layouts = ['Left', 'Right', 'Top', 'Bottom', 'Maximize', 'Center', 'Left third', 'Right two thirds', 'Restore'];
const toggle = ([x, y], label, on) => `<button type="button" class="hot switch${x > 430 ? ' far' : ''}" role="switch" aria-checked="${on}" aria-label="${label}" style="${box([x, y - 10.5, 35, 21])}"></button>`;
const kept = {};
function switches({ id, inside, desk }) {
  const rows = id === 'windows' ? [['Window switcher', 1], ['Window layout', 1], ['Maximize windows', 0], ['Quit on close', 0], ['Keep Spaces in a fixed order', 0]]
    : [['Cleaner', 1], ['Uninstaller', 1], ['App updates', 1], ['Homebrew', 1], ['Kill Process', 1], ['Port Manager', 1], ['Quit apps', 1], ['Cleaning Mode', 0], ['Wallpaper', 1], ['Radial menu', 0]];
  const top = id === 'windows' ? 194 : 111.5;
  inside.innerHTML = rows.map(([label, on], i) => toggle([i % 2 ? 787 : 384, top + (i >> 1) * 44], label, kept[label] ?? Boolean(on))).join('')
    + (id === 'windows' ? layouts.map((name, i) => hot([42 + 88 * i, 90, 72, 64], name, `data-layout="${i}"`)).join('') : '');
  inside.addEventListener('click', event => {
    const button = event.target.closest('button');
    if (button?.dataset.layout) desk.arrange(Number(button.dataset.layout));
    else if (button) { const on = button.getAttribute('aria-checked') !== 'true'; button.setAttribute('aria-checked', on); kept[button.getAttribute('aria-label')] = on; }
  });
}

const builders = { video, browser, music, clipboard, files, calendar, agents, windows: switches, upkeep: switches };
