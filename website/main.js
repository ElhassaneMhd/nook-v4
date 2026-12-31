// Pieces of the real app float around the notch, then fly in as the page
// scrolls. Each room opens in turn: its pieces land in their exact places,
// wait while you read, and make way for the next. Everything follows the
// scroll position, so it also runs backwards. Phones and people who prefer
// less motion get the plain page.
const { pages: shapes, pieces: places } = await fetch('media/pieces.json').then(reply => reply.json());

const root = document.documentElement;
const track = document.querySelector('.track');
const scene = document.querySelector('.scene');
const stage = document.querySelector('.stage');
const glow = document.querySelector('.glow');
const tabs = document.querySelector('.tabs');
const bar = document.querySelector('.bar');
const hero = document.querySelector('.hero');
const plain = matchMedia('(max-width: 760px), (max-height: 580px), (prefers-reduced-motion: reduce)');

const PAGE = 860;            // the island picture's width, in points
const BODY = 832;            // the island itself, without the small curves
const TALLEST = 378;
const TABS = { now: 63, keep: 115, play: 166, desk: 218, mac: 269 };
const DUSK = [44, 58, 134];

// Time is counted in windows scrolled. A page has landed at FIRST, then one every STEP.
const FIRST = 1.95, STEP = 1.7;

// Where each piece floats: x and y from the middle, in halves of the window.
const OPENING = [
  { id: 'event', x: -.78, y: -.42, z: 40, w: 290, turn: [10, 26, -7], room: 'now', at: .1 },
  { id: 'timer', x: .78, y: -.5, z: -40, w: 270, turn: [12, -26, 6], room: 'now', at: .26 },
  { id: 'music', x: .8, y: .14, z: 90, w: 300, turn: [-4, -32, 5], room: 'play', at: 0 },
  { id: 'windows', x: -.86, y: .16, z: -60, w: 240, turn: [-6, 34, 4], room: 'desk', at: .36 },
  { id: 'cpu', x: .36, y: -.74, z: -260, w: 240, turn: [22, -12, -5], room: 'mac', at: .31 },
  { id: 'cleaner', x: .56, y: .8, z: 60, w: 400, turn: [-20, -16, -4], room: 'mac', at: .15 },
  { id: 'poster', x: -.42, y: -.66, z: -240, w: 96, turn: [18, 16, 9], room: 'keep', at: .41 },
  { id: 'note', x: -.62, y: .84, z: 20, w: 330, turn: [-22, 20, 6], room: 'keep', at: .2 },
];

// How each page's pieces come and go. A pose is [x, y, z, turnX, turnY, turnZ],
// with x and y in halves of the window from the middle.
const MOVES = {
  // Days and events swing up from under the desk.
  'now-calendar': {
    from: i => [[-.1, 1.25, -300, -50, 10, 0], [.15, 1.4, -60, -44, -14, 4], [-.1, 1.7, 80, -40, 10, -4]][i],
    away: i => [[0, -1.6, 200, 50, 0, 0], [-.2, -1.9, 260, 50, 14, -6], [.2, -2.1, 320, 50, -14, 6]][i],
  },
  // Cards close in from the corners.
  'now-agents': {
    from: i => [[-1.4, -.5, 200, 20, 60, -14], [1.4, -.4, 120, 20, -60, 12], [-1.3, 1, -160, -30, 50, 12], [1.3, 1.1, -60, -30, -50, -12], [0, 1.6, -300, -60, 0, 0]][i],
    away: i => [[-1.6, .2, 420, 0, 60, 8], [1.6, .1, 420, 0, -60, -8], [-1.4, 1.3, 380, -30, 40, -14], [1.4, 1.3, 380, -30, -40, 14], [0, 1.8, 200, -60, 0, 0]][i],
  },
  // Copied lines slide in like paper.
  'keep-clipboard': {
    from: i => [[-1.5, .5, 60, -24, 40, 10], [1.5, .8, -80, -30, -36, -8], [0, 1.7, -300, -50, 0, 0]][i],
    away: i => [[-1.4, -.2, 480, 30, 60, -18], [1.5, .7, 440, -20, -65, 14], [-.2, 1.6, 400, -70, 10, 6]][i],
  },
  // Files tumble in from every side.
  'keep-files': {
    from: i => [Math.cos(i * 2.4) * 1.3, .35 + Math.sin(i * 2.4), 260 - (i % 3) * 330, 50 - i * 17, i * 21 - 70, i * 13 - 45],
    away: i => [(i % 4 - 1.5) * 1.1, i < 4 ? -1.4 : 1.5, 300, i < 4 ? 50 : -50, 30 - i * 8, i * 9 - 30],
  },
  // The record spins in and the buttons follow.
  'play-music': {
    from: i => [[-1.2, .9, 200, 10, -40, -260], [-1.3, .3, -100, 0, 60, 0], [0, 1.3, 60, -60, 0, 0], [-.7, 1.4, 100, -40, 40, -60], [0, 1.6, 200, -40, 0, 90], [.7, 1.4, 100, -40, -40, 60]][i],
    away: i => [[-1.4, 0, 300, 0, 40, -200], [-1.5, .4, 260, 0, 60, 0], [1.9, 0, 200, 0, -40, 0], [-1, 1.5, 200, -30, 30, -80], [0, 1.6, 200, -30, 0, -90], [1, 1.5, 200, -30, -30, 80]][i],
  },
  // Layouts are dealt like cards, switches close in from both sides.
  'desk-windows': {
    from: i => i < 9 ? [.15, 1.5, 160 - i * 40, -40, (4 - i) * 9, (i - 4) * 16] : [i % 2 ? 1.6 : -1.6, .2 + (i - 9) * .12, 100, 0, i % 2 ? 50 : -50, 0].map((v, n) => n === 0 || n === 4 ? -v : v),
    away: i => i < 9 ? [(i - 4) * .42, -1.4, 260, 50, (4 - i) * 6, (i - 4) * 8] : [i % 2 ? -1.7 : 1.7, .6, 300, -10, i % 2 ? 50 : -50, 0],
  },
  // A stack of rows fans down into the list. This page stays until the scene ends.
  'mac-upkeep': {
    from: i => [i % 2 ? .75 : -.75, 1.5 + (i >> 1) * .14, -120 - (i >> 1) * 90, -62, i % 2 ? -24 : 24, i % 2 ? -5 : 5],
  },
};

const mix = (a, b, t) => a + (b - a) * t;
const part = (p, a, b) => Math.min(1, Math.max(0, (p - a) / (b - a)));
const soft = t => t * t * (3 - 2 * t);
const settle = t => 1 - (1 - t) ** 3.2;
const hex = value => [1, 3, 5].map(i => parseInt(value.slice(i, i + 2), 16));

const copies = [...document.querySelectorAll('.copy[data-page]')];
const pages = copies.map((copy, i) => ({
  copy, id: copy.id, name: copy.dataset.page, room: copy.dataset.page.split('-')[0], height: shapes[copy.dataset.page].height,
  color: hex(getComputedStyle(copy).getPropertyValue('--room').trim()), at: FIRST + i * STEP, last: i === copies.length - 1,
}));
const LENGTH = pages.at(-1).at + .55;

let world, island, opening = [], size, last = -1, lastTime = 0, eased = 0, lean = 1, lookX = 0, lookY = 0, aimX = 0, aimY = 0, frame = 0;

function picture(name) {
  const image = new Image();
  image.src = `media/${name}.webp`;
  image.alt = '';
  image.decode().catch(() => {});
  return image;
}

function make(id, slab) {
  const element = document.createElement('div');
  element.className = 'piece';
  element.style.display = 'none';
  for (let i = 0; i < slab; i++) {
    const layer = document.createElement('i');
    layer.style.transform = `translateZ(${(i - slab) * 1.4}px)`;
    element.append(layer);
  }
  element.append(picture(id));
  world.append(element);
  return { id, element, layers: [...element.querySelectorAll('i')], ratio: places[id].ratio, shown: false };
}

function build() {
  // The island stays flat behind the pieces, so none can cut through it.
  scene.innerHTML = '<div class="base"><div class="island"></div></div><div class="world"></div>';
  const [base] = scene.children;
  world = scene.lastChild;
  island = base.firstChild;
  opening = OPENING.map(spec => ({ ...spec, ...make(spec.id, 7) }));
  for (const page of pages) {
    page.shell = picture(`${page.name}-empty`);
    page.shell.className = 'shell';
    base.append(page.shell);
    page.pieces = shapes[page.name].pieces.map(id => make(id, 4));
  }
}

function measure() {
  const w = stage.clientWidth, h = innerHeight;
  const width = Math.min(1240, w * .9, h * .6 * PAGE / TALLEST), unit = width / PAGE;
  size = { w, h, width, unit, left: (w - width) / 2, scale: Math.min(1.15, Math.max(.62, w / 1440)) };
  root.style.setProperty('--island', `${width}px`);
  root.style.setProperty('--unit', unit);
  root.style.setProperty('--body', `${BODY * unit}px`);
  root.style.setProperty('--ear', `${14 * unit}px`);
  root.style.setProperty('--track', `${(LENGTH + 1) * 100}vh`);
  for (const page of pages) page.copy.style.setProperty('--under', `${page.height * unit + Math.max(26, h * .05)}px`);
  [...tabs.children].forEach((link, i) => { link.style.left = `${Object.values(TABS)[i] * unit}px`; });
  last = -1;
}

/** Puts a piece at a pose: middle x and y in pixels, depth, turns, width. */
function put(piece, x, y, z, rx, ry, rz, width, opacity, flat = 0) {
  const { element, ratio } = piece, height = width / ratio, shown = opacity > .001;
  if (shown !== piece.shown) { element.style.display = shown ? '' : 'none'; piece.shown = shown; }
  if (!shown) return;
  element.style.width = `${width}px`;
  element.style.height = `${height}px`;
  element.style.setProperty('--r', `${Math.min(16, height * .16)}px`);
  element.style.opacity = opacity;
  // Each piece is its own layer, so two tilted ones pass without cutting each other.
  element.style.zIndex = Math.round(z) + 1000;
  const depth = (z + 400) / 22 * lean;
  x -= lookX * depth; y -= lookY * depth; rx -= lookY * 5 * lean; ry += lookX * 7 * lean;
  element.style.transform = `translate3d(${x - width / 2}px, ${y - height / 2}px, ${z}px) rotateX(${rx}deg) rotateY(${ry}deg) rotateZ(${rz}deg)`;
  for (const layer of piece.layers) layer.style.opacity = 1 - flat;
}

function show(element, opacity) {
  element.style.opacity = opacity;
  element.style.visibility = opacity ? 'visible' : 'hidden';
}

function draw(p, time) {
  const { w, h, unit, width, left, scale } = size;
  const cx = w / 2, cy = h / 2, open = soft(part(p, .62, 1.5));

  // The room's color fills the page and the island takes the open page's height.
  let color = DUSK, height = pages[0].height, arrived = 0;
  pages.forEach((page, i) => {
    const t = i ? soft(part(p, page.at - 1, page.at - .55)) : soft(part(p, .75, 1.7));
    color = color.map((c, n) => mix(c, page.color[n], t));
    if (i) height = mix(height, page.height, t);
    if (!i) arrived = t;
  });
  stage.style.backgroundColor = `rgb(${color.map(Math.round)})`;
  glow.style.opacity = mix(1, .5, open);
  glow.style.setProperty('--evening', 1 - arrived);
  // Pieces lean toward the pointer, nearer ones more, until the island is open.
  lean = 1 - open;
  // A narrow window leaves no room for the name and the note beside the open island.
  show(bar, left < 290 ? 1 - open : 1);
  tabs.style.visibility = open > .95 ? 'visible' : 'hidden';

  island.style.width = `${mix(Math.min(300, w * .3), BODY * unit, open)}px`;
  island.style.height = `${mix(36, height * unit, open)}px`;
  const corner = mix(14, 28 * unit, open);
  island.style.borderRadius = `0 0 ${corner}px ${corner}px`;

  const drift = 1 - part(p, .26, .83);
  opening.forEach((piece, i) => {
    const t = part(p, .36 + piece.at, 1.25 + piece.at), move = soft(t);
    const x = cx + piece.x * cx * .92 + Math.sin(time / 2600 + i * 1.7) * 7 * drift;
    const y = cy + piece.y * cy * .92 + Math.cos(time / 3100 + i * 2.1) * 10 * drift;
    // The path bows outward, so pieces swing in instead of sliding.
    const bow = Math.sin(Math.PI * move) * 120 * scale;
    put(piece, mix(x, left + TABS[piece.room] * unit, move) + bow * Math.sign(piece.x) * .5, mix(y, 23 * unit, move) + bow * .5,
        mix(piece.z, 4, move) + bow, mix(piece.turn[0], 0, move), mix(piece.turn[1], 0, move) * (1 - t * .2), mix(piece.turn[2], 0, move),
        mix(piece.w * scale, 34 * unit, move), 1 - part(t, .86, 1));
  });

  pages.forEach((page, i) => {
    const { at, copy, pieces, shell } = page, moves = MOVES[page.name], next = at + STEP;
    // Each picture covers the one before it, so the island never blinks through.
    show(shell, part(p, i ? at - .9 : 1.46, i ? at - .62 : 1.66) * (page.last ? 1 : p < next - .6 ? 1 : 0));

    const spread = .3 / pieces.length;
    pieces.forEach((piece, n) => {
      const late = n * spread;
      const t = settle(part(p, at - 1.15 + late, at - .3 + late));
      const off = page.last ? 0 : part(p, at + .6 + late * .4, at + 1.08 + late * .4) ** 1.7;
      if (p < at - 1.2 || off >= 1) return put(piece, 0, 0, 0, 0, 0, 0, 0, 0);
      const { x, y, w: wide } = places[piece.id];
      const home = [left + x * unit, y * unit, 0, 0, 0, 0];
      const real = ([a, b, ...rest]) => [cx + a * cx, cy + b * cy, ...rest];
      let pose = real(moves.from(n)).map((v, k) => mix(v, home[k], t));
      pose[2] += Math.sin(Math.PI * t) * 90;
      if (off) pose = pose.map((v, k) => mix(v, real(moves.away(n))[k], off));
      put(piece, ...pose, wide * unit, part(t, 0, .2) * (1 - part(off, .6, 1)), off ? 1 - part(off, 0, .06) : part(t, .985, 1));
    });

    const rise = part(p, at - .2, at), fall = page.last ? 0 : part(p, at + .58, at + .75);
    show(copy, rise * (1 - fall));
    copy.style.transform = `translateY(${(1 - rise) * 26 - fall * 26}px)`;
  });

  const gone = part(p, .5, .68);
  show(hero, 1 - gone);
  hero.style.transform = `translateY(${-gone * 26}px)`;
}

const live = () => root.classList.contains('live');
const progress = () => Math.min(LENGTH, Math.max(0, -track.getBoundingClientRect().top / innerHeight));

function tick(time) {
  frame = requestAnimationFrame(tick);
  const target = progress();
  // By elapsed time, so the feel is the same at 60 and 120 frames a second.
  const follow = 1 - Math.exp(-Math.min(200, time - lastTime) / 95);
  lastTime = time;
  eased = last < 0 ? target : Math.abs(target - eased) < .001 ? target : mix(eased, target, follow);
  lookX = mix(lookX, aimX, follow * .4); lookY = mix(lookY, aimY, follow * .4);
  const still = eased === last && eased > 1.6;
  if (still || (last >= 0 && eased === last && track.getBoundingClientRect().bottom < 0)) return;
  draw(eased, time);
  last = eased;
}

function choose() {
  cancelAnimationFrame(frame);
  if (plain.matches) {
    root.classList.remove('live');
    scene.innerHTML = '';
    for (const element of [...copies, hero, stage, bar, glow, tabs]) element.removeAttribute('style');
    return;
  }
  root.classList.add('live');
  build();
  measure();
  frame = requestAnimationFrame(tick);
}

/** In the scene the rooms share one spot on the page, so their links scroll to a moment instead. */
function visit(id) {
  const page = live() && pages.find(page => page.id === id);
  if (page) scrollTo(0, track.offsetTop + page.at * innerHeight + 2);
  return Boolean(page);
}

addEventListener('resize', () => { if (live()) measure(); });
addEventListener('pointermove', event => {
  aimX = event.clientX / innerWidth * 2 - 1;
  aimY = event.clientY / innerHeight * 2 - 1;
});
document.addEventListener('click', event => {
  const link = event.target.closest?.('a[href^="#"]');
  if (link && !event.metaKey && visit(link.hash.slice(1))) event.preventDefault();
});
plain.addEventListener('change', choose);
choose();
visit(location.hash.slice(1));

// Every feature: typing keeps the ones that match, by name, description or room.
const find = document.querySelector('.find');
const none = document.querySelector('.none');
const shelves = [...document.querySelectorAll('.shelf')].map(shelf => ({
  shelf, name: shelf.querySelector('h3').textContent, items: [...shelf.querySelectorAll('dl > div')],
}));
const plainText = text => text.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/’/g, "'");
find.hidden = false;
find.addEventListener('input', event => {
  const words = plainText(event.target.value).split(/\s+/).filter(Boolean);
  let count = 0;
  for (const { shelf, name, items } of shelves) {
    let here = 0;
    for (const item of items) {
      const text = plainText(`${name} ${item.firstChild.textContent} ${item.lastChild.textContent}`);
      item.hidden = !words.every(word => text.includes(word));
      if (!item.hidden) here++;
    }
    shelf.hidden = !here;
    count += here;
  }
  none.textContent = !words.length ? '' : count ? `${count} ${count === 1 ? 'feature' : 'features'} found.` : 'Nothing matches. Try another word.';
});

// Settings: the sidebar opens the page it names.
const settings = document.querySelector('.settings');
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

// Halo: pointing at a page lights it, as in the app.
const ring = document.querySelector('.ring');
const orbs = [...ring.querySelectorAll('a')];
const lit = orbs.map((orb, i) => {
  orb.style.setProperty('--i', i);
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
