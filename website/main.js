// The opening: pieces of the real app float around the notch, then fly in as
// the page scrolls. Everything follows the scroll position, so it also runs
// backwards. Phones and people who prefer less motion get the plain page.
const places = await fetch('media/pieces.json').then(reply => reply.json());

const root = document.documentElement;
const track = document.querySelector('.track');
const scene = document.querySelector('.scene');
const stage = document.querySelector('.stage');
const bar = document.querySelector('.bar');
const copies = [...document.querySelectorAll('.copy')];
const plain = matchMedia('(max-width: 760px), (max-height: 520px), (prefers-reduced-motion: reduce)');

const PAGE = 860;            // the island picture's width, in points
const BODY = 832;            // the island itself, without the small curves
const PAGE_HEIGHT = 378;
const TABS = { now: 63, keep: 115, play: 166, desk: 218, mac: 269 };
const COLORS = [[0.14, [44, 58, 134]], [0.36, [176, 80, 42]]];

// Where each piece floats: x and y from the middle, in halves of the window.
const OPENING = [
  { id: 'event', x: -.78, y: -.42, z: 40, w: 290, turn: [10, 26, -7], room: 'now', at: .02 },
  { id: 'timer', x: .78, y: -.5, z: -40, w: 270, turn: [12, -26, 6], room: 'now', at: .05 },
  { id: 'music', x: .8, y: .14, z: 90, w: 300, turn: [-4, -32, 5], room: 'play', at: 0 },
  { id: 'windows', x: -.86, y: .16, z: -60, w: 240, turn: [-6, 34, 4], room: 'desk', at: .07 },
  { id: 'cpu', x: .36, y: -.74, z: -260, w: 240, turn: [22, -12, -5], room: 'mac', at: .06 },
  { id: 'cleaner', x: .56, y: .8, z: 60, w: 400, turn: [-20, -16, -4], room: 'mac', at: .03 },
  { id: 'poster', x: -.42, y: -.66, z: -240, w: 96, turn: [18, 16, 9], room: 'keep', at: .08 },
  { id: 'lookout', x: -.98, y: .72, z: -80, w: 110, turn: [-14, 28, -10], room: 'keep', at: .09 },
];
const CLIPS = [
  { id: 'clip1', x: -.5, y: .82, z: 30, w: 520, turn: [-24, 18, 5], away: [-1.3, -.2, 520, 30, 60, -18] },
  { id: 'clip2', x: .1, y: 1.12, z: -120, w: 460, turn: [-34, -6, -4], away: [1.4, .7, 460, -20, -65, 14] },
  { id: 'clip3', x: 0, y: 1.6, z: -300, w: 420, turn: [-50, 0, 0], away: [-.2, 1.5, 420, -70, 10, 6] },
];
const FILES = ['brief', 'times', 'logo', 'packing', 'ferry', 'poster', 'lookout', 'sketch'].map((id, i) => ({
  id, from: [Math.cos(i * 2.4) * 1.25, .35 + Math.sin(i * 2.4) * .95, 260 - (i % 3) * 330, 50 - i * 17, -70 + i * 21, i * 13 - 45],
}));

const mix = (a, b, t) => a + (b - a) * t;
const part = (p, a, b) => Math.min(1, Math.max(0, (p - a) / (b - a)));
const soft = t => t * t * (3 - 2 * t);
const settle = t => 1 - (1 - t) ** 3.2;

let world, island, shells, pieces, size, last = -1, lastTime = 0, eased = 0, lean = 1, lookX = 0, lookY = 0, aimX = 0, aimY = 0, frame = 0;

function make(id, slab = 7) {
  const element = document.createElement('div');
  element.className = 'piece';
  for (let i = 0; i < slab; i++) {
    const layer = document.createElement('i');
    layer.style.transform = `translateZ(${(i - slab) * 1.4}px)`;
    element.append(layer);
  }
  const face = new Image();
  face.src = `media/${id}.webp`;
  face.alt = '';
  element.append(face);
  world.append(element);
  return { element, layers: [...element.querySelectorAll('i')], ratio: places[id].ratio };
}

function build() {
  // The island stays flat behind the pieces, so none can cut through it.
  scene.innerHTML = '<div class="base"></div><div class="world"></div>';
  const [base] = scene.children;
  world = scene.lastChild;
  island = document.createElement('div');
  island.className = 'island';
  shells = ['keep-clipboard-empty', 'keep-files-empty'].map(name => {
    const image = new Image();
    image.src = `media/${name}.webp`;
    image.alt = '';
    image.className = 'shell';
    base.append(image);
    return image;
  });
  base.prepend(island);
  pieces = {
    opening: OPENING.map(spec => ({ ...spec, ...make(spec.id) })),
    clips: CLIPS.map(spec => ({ ...spec, ...make(spec.id) })),
    files: FILES.map(spec => ({ ...spec, ...make(spec.id, 4) })),
  };
}

function measure() {
  const w = stage.clientWidth, h = stage.clientHeight;
  const width = Math.min(1240, w * .9, h * .6 * PAGE / PAGE_HEIGHT);
  size = { w, h, width, unit: width / PAGE, scale: Math.min(1.15, Math.max(.62, w / 1440)) };
  root.style.setProperty('--island', `${width}px`);
  root.style.setProperty('--body', `${BODY * size.unit}px`);
  root.style.setProperty('--ear', `${14 * size.unit}px`);
  root.style.setProperty('--under', `${PAGE_HEIGHT * size.unit + Math.max(26, h * .05)}px`);
  last = -1;
}

/** Puts a piece at a pose: middle x and y in pixels, depth, turns, width. */
function put(piece, x, y, z, rx, ry, rz, width, opacity, flat = 0) {
  const { element, ratio } = piece, height = width / ratio;
  element.style.visibility = opacity <= .001 ? 'hidden' : 'visible';
  if (opacity <= .001) return;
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

/** A piece's own place on the open island. */
function slot(id) {
  const { x, y, w, h, page } = places[id];
  const height = PAGE_HEIGHT * size.unit, left = (size.w - size.width) / 2;
  return { x: left + (x + w / 2) * size.width, y: (y + h / 2) * height, width: w * size.width, page };
}

function draw(p, time) {
  const { w, h, unit, width, scale } = size;
  const cx = w / 2, cy = h / 2, left = (w - width) / 2;
  const open = soft(part(p, .12, .3));

  // The room's color fills the page.
  const [[a, from], [b, to]] = COLORS, tint = soft(part(p, a, b));
  stage.style.backgroundColor = `rgb(${from.map((c, i) => Math.round(mix(c, to[i], tint)))})`;
  stage.querySelector('.glow').style.opacity = mix(1, .5, open);

  stage.style.setProperty('--evening', 1 - tint);
  // Pieces lean toward the pointer, nearer ones more, until the island is open.
  lean = 1 - open;
  // A narrow window leaves no room for the name and the note beside the open island.
  bar.style.opacity = (w - width) / 2 < 130 ? 1 - open : 1;

  const closedW = Math.min(300, w * .3), closedH = 36;
  island.style.width = `${mix(closedW, BODY * unit, open)}px`;
  island.style.height = `${mix(closedH, PAGE_HEIGHT * unit, open)}px`;
  island.style.borderRadius = `0 0 ${mix(14, 28 * unit, open)}px ${mix(14, 28 * unit, open)}px`;
  const change = part(p, .62, .68);
  shells[0].style.opacity = part(p, .25, .31) * (1 - change);
  shells[1].style.opacity = change;

  const drift = 1 - part(p, .05, .16);
  pieces.opening.forEach((piece, i) => {
    const t = part(p, .07 + piece.at * .9, .24 + piece.at * .9), move = soft(t);
    const x = cx + piece.x * cx * .92 + Math.sin(time / 2600 + i * 1.7) * 7 * drift;
    const y = cy + piece.y * cy * .92 + Math.cos(time / 3100 + i * 2.1) * 10 * drift;
    const toX = left + TABS[piece.room] * unit, toY = 23 * unit;
    // The path bows outward, so pieces swing in instead of sliding.
    const bow = Math.sin(Math.PI * move) * 120 * scale;
    put(piece, mix(x, toX, move) + bow * Math.sign(piece.x) * .5, mix(y, toY, move) + bow * .5,
        mix(piece.z, 4, move) + bow, mix(piece.turn[0], 0, move), mix(piece.turn[1], 0, move) * (1 - t * .2), mix(piece.turn[2], 0, move),
        mix(piece.w * scale, 34 * unit, move), 1 - part(t, .86, 1));
  });

  pieces.clips.forEach((piece, i) => {
    const place = slot(piece.id);
    const t = settle(part(p, .13 + i * .025, .33 + i * .025)), off = part(p, .57 + i * .012, .7 + i * .012) ** 1.7;
    const [ax, ay, az, arx, ary, arz] = piece.away;
    const x = cx + piece.x * cx, y = cy + piece.y * cy + Math.cos(time / 2900 + i) * 8 * drift;
    put(piece, mix(mix(x, place.x, t), cx + ax * cx, off), mix(mix(y, place.y, t), cy + ay * cy, off),
        mix(mix(piece.z, 0, t) + Math.sin(Math.PI * t) * 90, az, off),
        mix(mix(piece.turn[0], 0, t), arx, off), mix(mix(piece.turn[1], 0, t), ary, off), mix(mix(piece.turn[2], 0, t), arz, off),
        mix(piece.w * scale, place.width, t), 1 - part(off, .62, 1), off > 0 ? 1 - part(off, 0, .06) : part(t, .985, 1));
  });

  pieces.files.forEach((piece, i) => {
    const place = slot(piece.id), t = settle(part(p, .62 + i * .008, .77 + i * .008));
    const [fx, fy, fz, rx, ry, rz] = piece.from;
    put(piece, mix(cx + fx * cx, place.x, t), mix(cy + fy * cy, place.y, t), mix(fz, 0, t),
        mix(rx, 0, t), mix(ry, 0, t), mix(rz, 0, t), mix(170 * scale, place.width, t), part(t, 0, .25), part(t, .985, 1));
  });

  for (const copy of copies) {
    const from = +copy.dataset.from, to = +copy.dataset.to;
    const shown = part(p, from - .04, from) * (1 - part(p, to - .03, to));
    copy.style.opacity = shown;
    copy.style.visibility = shown ? 'visible' : 'hidden';
    copy.style.transform = `translateY(${(1 - part(p, from - .04, from)) * 26 - part(p, to - .03, to) * 26}px)`;
  }
}

function progress() {
  const box = track.getBoundingClientRect();
  return Math.min(1, Math.max(0, -box.top / (box.height - innerHeight)));
}

function tick(time) {
  frame = requestAnimationFrame(tick);
  const target = progress();
  // By elapsed time, so the feel is the same at 60 and 120 frames a second.
  const follow = 1 - Math.exp(-Math.min(200, time - lastTime) / 95);
  lastTime = time;
  eased = last < 0 ? target : Math.abs(target - eased) < .0002 ? target : mix(eased, target, follow);
  lookX = mix(lookX, aimX, follow * .4); lookY = mix(lookY, aimY, follow * .4);
  const still = eased === last && eased > .31;
  if (still || (last >= 0 && track.getBoundingClientRect().bottom < 0)) return;
  draw(eased, time);
  last = eased;
}

function choose() {
  cancelAnimationFrame(frame);
  if (plain.matches) {
    root.classList.remove('live');
    scene.innerHTML = '';
    for (const copy of copies) copy.removeAttribute('style');
    stage.removeAttribute('style');
    bar.removeAttribute('style');
    stage.querySelector('.glow').removeAttribute('style');
    return;
  }
  root.classList.add('live');
  build();
  measure();
  frame = requestAnimationFrame(tick);
}

addEventListener('resize', () => { if (root.classList.contains('live')) measure(); });
addEventListener('pointermove', event => {
  aimX = event.clientX / innerWidth * 2 - 1;
  aimY = event.clientY / innerHeight * 2 - 1;
});
// In the scene the first room has no place of its own on the page, so its link scrolls there.
document.querySelector('.skip').addEventListener('click', event => {
  if (!root.classList.contains('live')) return;
  event.preventDefault();
  scrollTo(0, track.offsetTop + (track.offsetHeight - innerHeight) * .45);
});
plain.addEventListener('change', choose);
choose();
