// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui
//
// An icon and a small moving scene for every feature on the page, by its name
// in index.html. Scenes are drawn on a 540 by 340 stage. They are illustrations
// with made-up content, not pictures of the app.

// Icons: "x,y,r" after o is a circle, "x,y,w,h,r" after r is a box, the rest are paths.
const icons = {
  'Calendar': 'r3,5,18,16,3|M3 10h18M8 3v4M16 3v4', 'Timer': 'o12,13,8|M12 9v4l3 2M9 2h6',
  'AI Agents': 'M12 3l2 6 6 2-6 2-2 6-2-6-6-2 6-2zM19 17v4M17 19h4', 'Notifications': 'M6 16V11a6 6 0 0112 0v5l2 2H4zM10 21h4',
  'Watch': 'M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z|o12,12,3',
  'Clipboard history': 'r5,4,14,17,3|r9,2,6,4,1|M9 11h6M9 15h4', 'Shelf': 'M3 14l3-9h12l3 9v5H3zM3 14h5l2 3h4l2-3h5',
  'Scratchpad': 'M5 3h14v12l-6 6H5zM19 15h-6v6M9 8h6M9 12h3', 'Downloads': 'M12 3v12M7 10l5 5 5-5M4 20h16',
  'Screenshots': 'M3 8V5a2 2 0 012-2h3M16 3h3a2 2 0 012 2v3M21 16v3a2 2 0 01-2 2h-3M8 21H5a2 2 0 01-2-2v-3|o12,12,3',
  'Screen recording': 'o12,12,9|o12,12,3.5', 'Copy text from screen': 'M3 8V5a2 2 0 012-2h3M16 3h3a2 2 0 012 2v3M21 16v3a2 2 0 01-2 2h-3M8 21H5a2 2 0 01-2-2v-3M8 9h8M12 9v7',
  'Color picker': 'M12 7l5 5-9 9H3v-5zM10 5l9 9M15 5a3 3 0 014 4l-2 3-5-5z', 'Media tools': 'r3,5,18,14,3|M3 16l5-5 5 5 3-3 5 4',
  'Text snippets': 'M4 6h16M4 12h10M4 18h6M18 14v6M16 14h4M16 20h4', 'Paste as plain text': 'r5,4,14,17,3|r9,2,6,4,1|M9 11h6M12 11v6',
  'Clean links': 'M10 14a4 4 0 006 0l3-3a4 4 0 00-6-6l-1 1M14 10a4 4 0 00-6 0l-3 3a4 4 0 006 6l1-1', 'Cut and paste files': 'o6,18,3|o18,18,3|M8 16L17 3M16 16L7 3',
  'Rename shortcut': 'M4 20h4L19 9l-4-4L4 16zM13 7l4 4', 'New File': 'M6 3h8l4 4v14H6zM14 3v4h4M12 11v6M9 14h6', 'Disk image installer': 'M5 5h14l2 9v5H3v-5zM3 14h18M12 7v5M10 10l2 2 2-2',
  'Now Playing': 'o7,18,3|o17,16,3|M10 18V6l10-2v12', 'Lyrics': 'M4 5h16v11H10l-4 4v-4H4zM8 9h8M8 12h5', 'Up next': 'M4 6h11M4 12h11M4 18h7M18 11l4 3-4 3z',
  'Bars follow the music': 'M4 10v4M8 6v12M12 3v18M16 7v10M20 10v4', 'Browser': 'o12,12,9|M3 12h18M12 3c5 5 5 13 0 18M12 3c-5 5-5 13 0 18', 'Video': 'r3,5,18,14,3|M10 9l5 3-5 3z',
  'Volume mixer': 'M6 3v7M6 14v7M12 3v3M12 10v11M18 3v10M18 17v4M4 12h4M10 8h4M16 15h4', 'Output switcher': 'r3,8,7,13,2|o6.5,16,1.5|M14 4h6v6M20 4l-6 6M14 16h6',
  'Preferred audio devices': 'M4 14v-2a8 8 0 0116 0v2|r3,14,4,6,1.5|r17,14,4,6,1.5', 'Mute microphone': 'r9,3,6,11,3|M5 11a7 7 0 0014 0M12 18v3M4 3l16 18',
  'Music app blocker': 'o12,12,9|M6 6l12 12', 'Camera preview': 'r2,6,14,12,3|M16 11l6-3v8l-6-3',
  'Window layouts': 'r3,4,18,16,3|M12 4v16M12 12h9', 'Window switcher': 'r3,7,12,10,2|M8 7V4h13v10h-6', 'Maximize windows': 'r3,4,18,16,3|M13 8h4v4M11 16H7v-4M17 8l-4 4M7 16l4-4',
  'Dock previews': 'r5,3,14,10,2|r3,17,18,4,2|M10 13l2 2 2-2', 'Dock clicks': 'r3,16,18,5,2|M12 3v9M8 8l4 4 4-4', 'Fixed Spaces': 'r2,7,5,10,1.5|r9.5,7,5,10,1.5|r17,7,5,10,1.5',
  'Quit on close': 'r3,4,18,16,3|M9 9l6 6M15 9l-6 6', 'Quit protection': 'M12 3l8 3v6c0 5-4 8-8 9-4-1-8-4-8-9V6zM9 12l2 2 4-4', 'Super key': 'r3,5,18,14,3|M13 7l-4 5h6l-4 5',
  'Double key filter': 'r3,8,11,11,2|M9 5h10a2 2 0 012 2v9M7 13h3', 'Mouse scroll direction': 'r6,3,12,18,6|M10 9l2-2 2 2M10 13l2 2 2-2', 'Smooth scrolling': 'M3 9c3-5 6-5 9 0s6 5 9 0M3 17c3-5 6-5 9 0s6 5 9 0',
  'Linear scrolling': 'M3 19h4v-4h4v-4h4V7h6', 'Faster scrolling': 'M4 5l8 7-8 7zM12 5l8 7-8 7z', 'Sideways scrolling': 'M3 12h18M7 8l-4 4 4 4M17 8l4 4-4 4', 'Zoom': 'o10,10,7|M15 15l6 6M7 10h6M10 7v6',
  'Focus follows mouse': 'M4 4l6 15 2-6 6-2zM16 16l4 4', 'No mouse acceleration': 'M3 18L21 6M17 5l4 1-1 4M3 21h18', 'Side buttons': 'r6,3,12,18,6|M12 3v6M6 10h3v5H6', 'Mouse button shortcuts': 'r3,3,10,16,5|M8 3v5|r14,13,8,8,2|M17 17h2',
  'Extra click filter': 'M9 10l3 10 2-4 4-2zM9 3v3M3 9h3M5 5l2 2M13 5l-1 2', 'Trackpad middle click': 'r3,4,18,16,3|o8,12,1.2|o12,10,1.2|o16,12,1.2',
  'Cleaner': 'M14 3l-4 9M7 12h8l2 9H4zM8 17v4M12 17v4', 'Uninstaller': 'M4 7h16M9 7V4h6v3M6 7l1 14h10l1-14M10 11v6M14 11v6', 'App updates': 'M20 11a8 8 0 00-14-5L3 9M3 4v5h5M4 13a8 8 0 0014 5l3-3M21 20v-5h-5',
  'Homebrew': 'M5 8h11v11a2 2 0 01-2 2H7a2 2 0 01-2-2zM16 11h2a2 2 0 012 2v3a2 2 0 01-2 2h-2M5 8a3 3 0 013-4 4 4 0 017 0 2 2 0 011 4', 'Stop a process': 'M8 3h8l5 5v8l-5 5H8l-5-5V8zM9 9l6 6M15 9l-6 6',
  'Open ports': 'M8 3v5M16 3v5M5 8h14v4a7 7 0 01-14 0zM12 19v3', 'Quit apps': 'M12 3v9M7 6a8 8 0 1010 0', 'Cleaning mode': 'r3,13,18,8,2|M7 17h10M9 3l1 3 3 1-3 1-1 3-1-3-3-1 3-1z',
  'Keep awake': 'M5 9h12v6a5 5 0 01-5 5h-2a5 5 0 01-5-5zM17 11h2a2 2 0 010 5h-2M8 3v3M12 3v3', 'Displays': 'r2,4,20,13,2|M8 21h8M12 17v4', 'Extra brightness': 'o12,12,4|M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M19 5l-2 2M7 17l-2 2',
  'Bluetooth on sleep': 'M7 7l10 10-5 5V2l5 5L7 17', 'Accessory alerts': 'r2,8,17,9,2|M22 11v3M5 11v3', 'Connected devices': 'M12 21V4M9 7l3-4 3 4M12 17l-6-3v-3M12 14l6-3V8|o6,9.5,1.5|r16.5,5,3,3,.5',
  'Wallpaper': 'r3,4,18,16,3|o8,9,1.5|M3 17l6-5 4 4 3-2 5 4', 'Radial menu': 'o12,12,9|o12,12,3|M12 3v6M12 15v6M3 12h6M15 12h6', 'Quick panel': 'r3,3,7,7,2|r14,3,7,7,2|r3,14,7,7,2|r14,14,7,7,2',
  'Quick toggles': 'r3,4,18,7,3.5|o6.5,7.5,1.5|r3,14,18,7,3.5|o17.5,17.5,1.5', 'Processor': 'r6,6,12,12,2|r10,10,4,4,.5|M9 2v4M15 2v4M9 18v4M15 18v4M2 9h4M2 15h4M18 9h4M18 15h4', 'Graphics': 'M12 3l8 4.5v9L12 21l-8-4.5v-9zM4 7.5l8 4.5 8-4.5M12 12v9',
  'Memory': 'r2,7,20,10,2|M6 17v3M10 17v3M14 17v3M18 17v3M7 10v4M12 10v4M17 10v4', 'Network': 'M3 9a13 13 0 0118 0M6 13a8 8 0 0112 0M9 17a4 4 0 016 0|o12,20,.6', 'Disks': 'M4 6c0-4 16-4 16 0s-16 4-16 0v12c0 4 16 4 16 0V6M4 12c0 4 16 4 16 0', 'Power': 'M13 2L5 14h6l-1 8 9-13h-7z',
  'The island': 'r2,4,20,16,3|M8 4v2a2 2 0 002 2h4a2 2 0 002-2V4', 'Halo': 'o12,12,8.5|o12,3.5,1.5|o20,15,1.5|o4,15,1.5', 'Command Bar': 'r2,7,20,10,5|M6 10l2 2-2 2M11 14h6', 'Gestures': 'M8 12V5a2 2 0 014 0v6V4a2 2 0 014 0v9c0 5-2 8-6 8-3 0-5-3-7-7a2 2 0 013-2z',
  'Companion': 'o12,12,9|M8 10v1M16 10v1M8 15c2 2 6 2 8 0', 'Live progress': 'M12 3a9 9 0 109 9|M12 8v4l3 2', 'Island styles': 'o9,9,6|o15,15,6',
};
export const icon = name => `<svg viewBox="0 0 24 24" aria-hidden="true">${icons[name].split('|').map(part => {
  const [a, b, c, d, e] = part.slice(1).split(',');
  if (part[0] === 'o') return `<circle cx="${a}" cy="${b}" r="${c}"/>`;
  if (part[0] === 'r') return `<rect x="${a}" y="${b}" width="${c}" height="${d}" rx="${e}"/>`;
  return `<path d="${part}"/>`;
}).join('')}</svg>`;

// Pieces the scenes are made of.
const box = (x, y, w, h, kind, inside = '', style = '') =>
  `<div class="${kind}" style="left:${x}px;top:${y}px;${w ? `width:${w}px;` : ''}${h ? `height:${h}px;` : ''}${style}">${inside}</div>`;
const words = (...widths) => widths.map(w => `<i class="ln" style="width:${w}%"></i>`).join('');
const win = (x, y, w, h, kind = '', inside = words(70, 90, 50)) => box(x, y, w, h, `win ${kind}`, `<div class="in">${inside}</div>`);
const island = (w, h, inside = '', kind = '') => box(270 - w / 2, 0, w, h, `isl ${kind}`, inside);
const pill = (name, text, w = 250) => island(w, 46, `<span class="pill">${icon(name)}<b>${text}</b></span>`, 'a');
const keys = (x, y, list, kind = '') => box(x, y, 0, 0, `keys ${kind}`, list.split(' ').map(k => `<kbd>${k}</kbd>`).join(''));
const pointer = (x, y, kind = 'p') => box(x, y, 30, 30, kind, '<svg class="arrow" viewBox="0 0 24 24"><path d="M4 2l15 11-7 1-4 7z"/></svg>');
const file = (x, y, name, kind = 'f', color = '#8fb7ff') => box(x, y, 96, 0, `file ${kind}`, `<i style="background:${color}"></i><span>${name}</span>`);
const app = (x, y, color, kind = '', name = '', size = 54) => box(x, y, size, size, `app ${kind}`, name ? icon(name) : '', `background:${color}`);
const row = (color, text, end = '', kind = '') => `<div class="row ${kind}"><i style="background:${color}"></i><span>${text}</span><em>${end}</em></div>`;
const list = (...rows) => island(420, 58 + rows.length * 54, `<div class="rows">${rows.join('')}</div>`, 'open');
const panel = (...rows) => win(70, 46, 400, 40 + rows.length * 60, 'panel', `<div class="rows">${rows.join('')}</div>`);
const bar = (part, kind = 'fill') => `<div class="bar2"><i class="${kind}" style="width:${part}%"></i></div>`;
const dock = apps => box(270 - (apps.length * 66 + 14) / 2, 262, apps.length * 66 + 14, 72, 'dock',
  apps.map(([c, k = '']) => `<i class="${k}" style="background:${c}"></i>`).join(''));
const mouse = (x, y, part = 'wheel') => box(x, y, 92, 142, 'mouse', `<i class="${part}"></i>`);
const page = (x, y, w, h, kind = '') => box(x, y, w, h, `win page ${kind}`, `<div class="long">${
  ['#e8a87c', '#85cdca', '#c38d9e', '#f0c674', '#8fb7ff', '#e8a87c'].map(c => `<b style="background:${c}"></b>${words(90, 60)}`).join('')}</div>`);
const label = (x, y, w, text, kind = '') => box(x, y, w, 0, `label ${kind}`, text);
const screen = (x, y, w, h, kind = '', inside = '') => box(x, y, w, h, `screen ${kind}`, inside);
const gauge = (name, part, text, note) => box(170, 38, 200, 200, 'gauge', `<svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="42"/>
  <circle class="g" cx="50" cy="50" r="42" pathLength="100" stroke-dasharray="${part} 100"/></svg><b>${text}</b>`) + label(120, 258, 300, note);
const O = '#f0a35e', B = '#7da7f5', G = '#7cc894', P = '#d98cc0', Y = '#f0cf73', T = '#74c4c4', R = '#ec7f72';
const APPS = [[B], [O], [G], [P], [Y]];

// Moves: "percent then changes", x y s r o w h. A change stays until the next one.
const gaugeIn = [['.g', null, [{ strokeDasharray: '0 100' }, { strokeDasharray: '0 100', offset: .1 }, { offset: .55 }, {}]]];
const pop = kind => [kind, '0 s.7 o0; 15 s.7 o0; 32 s1 o1; 100'];
const grow = ['.isl', '0 s.35 o1; 10 s.35; 32 s1; 100'];
const press = (kind, at = 20) => [kind, `0 s1; ${at} s1; ${at + 5} s.88; ${at + 12} s1; 100`];
const typed = kind => [kind, null, [{ clipPath: 'inset(-5px 100% -5px 0)' }, { clipPath: 'inset(-5px 100% -5px 0)', offset: .12, easing: 'steps(14)' }, { clipPath: 'inset(-5px 0% -5px 0)', offset: .5 }, { clipPath: 'inset(-5px 0% -5px 0)' }]];
const fade = (kind, at, on = true) => [kind, `0 o${on ? 0 : 1}; ${at} o${on ? 0 : 1}; ${at + 10} o${on ? 1 : 0}; 100`];
const rowPick = (step, count) => ['.pick', Array.from({ length: count }, (_, i) => `${10 + i * 22} y${i * step}; ${26 + i * 22} y${i * step}`).join('; ') + '; 100'];

const scenes = {
  // Now
  'Calendar': [island(430, 296, `<div class="month">${[...'MTWTFSS'].map(d => `<em>${d}</em>`).join('')}${Array.from({ length: 28 }, (_, i) => `<span class="${i === 16 ? 'today' : ''}">${i + 1}</span>`).join('')}</div><div class="next">${row(O, 'Design review', '10 min')}</div>`), [grow, fade('.next', 40), ['.today', '0 s1; 45 s1; 52 s1.25; 62 s1; 100']]],
  'Timer': [island(330, 230, `<div class="ring"><svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="42"/><circle class="g" cx="50" cy="50" r="42" pathLength="100" stroke-dasharray="78 100"/></svg><b>19:30</b></div>`), [grow, ['.g', null, [{ strokeDasharray: '100 100' }, { strokeDasharray: '100 100', offset: .3 }, {}]]]],
  'AI Agents': [list(row(O, 'Write the tests', bar(70)), row(B, 'Review the change', bar(45, 'fill two')), row(G, 'Fix the build', 'Done')), [grow, ['.fill', '0 w8; 30 w8; 90 w70; 100'], ['.two', '0 w4; 30 w4; 90 w45; 100']]],
  'Notifications': [island(180, 34) + box(90, 60, 360, 84, 'note a', `<i style="background:${G}"></i><span><b>Maya</b>Lunch at one?</span>`) + win(60, 180, 420, 200), [['.a', '0 y-90 s.6 o0; 18 y-90 s.6 o0; 38 y0 s1 o1; 100'], ['.isl', '0 s1; 18 s1; 26 s1.08; 38 s1; 100']]],
  'Watch': [win(60, 80, 420, 230, '', `${words(80, 60)}<div class="job">Exporting ${bar(100)}</div>`) + box(68, 162, 404, 92, 'lens') + pill('Notifications', 'Changed'), [['.fill', '0 w20; 60 w330; 100'], ['.a', '0 y-50; 62 y-50; 75 y0; 100']]],
  // Keep
  'Clipboard history': [list(row(Y, 'Thanks, see you Friday', 'Pinned'), row(B, 'harbor-poster.png'), row(P, '#F0A35E'), row(G, '12 Harbor Street')) + box(74, 28, 392, 50, 'pick'), [rowPick(54, 4)]],
  'Shelf': [island(300, 112, '<div class="tray"></div>') + win(60, 170, 420, 200, '', '') + file(330, 210, 'Poster.pdf') + pointer(385, 250), [['.f', '0 x0 y0 s1; 15; 55 x-110 y-198 s.72; 100'], ['.p', '0 x0 y0; 15; 55 x-125 y-205; 70 x-125 y-205; 90 x-40 y-60; 100']]],
  'Scratchpad': [win(30, 40, 480, 270) + box(170, 80, 250, 190, 'pad a', '<b class="t1">Milk, bread</b><b class="t2">Call the framer</b><b class="t3">Ferry at 9:40</b>'), [pop('.a'), fade('.t1', 35), fade('.t2', 50), fade('.t3', 65)]],
  'Downloads': [island(360, 120, `<div class="one">${icon('Downloads')}<span>Report.pdf</span></div>${bar(100)}`), [grow, ['.fill', '0 w6; 35 w6; 85 w312; 100']]],
  'Screenshots': [win(50, 30, 440, 280, '', `<div class="photo"></div>`) + box(120, 90, 290, 170, 'crop') + box(196, 130, 130, 80, 'mark'), [['.crop', '0 w10 h10; 12 w10 h10; 45 w290 h170; 100'], ['.mark', '0 s.6 o0; 55 s.6 o0; 68 s1 o1; 100']]],
  'Screen recording': [win(70, 26, 400, 210, '', '<div class="photo"></div>') + box(70, 256, 400, 58, 'film', '<i class="head"></i>') + label(82, 66, 0, '<i class="rec"></i>0:12', 'tag'), [['.head', '0 x0; 90 x340; 100'], ['.rec', '0 o1; 25 o.2; 50 o1; 75 o.2; 100 o1']]],
  'Copy text from screen': [win(60, 40, 420, 210, '', '<div class="photo sign"><b>Ferry to Lisbon<br>leaves at 9:40</b></div>') + box(142, 114, 256, 92, 'scan') + label(170, 270, 200, 'Text copied', 'toast a'), [['.scan', '0 w10; 15 w10; 55 w256; 100'], ['.a', '0 y20 o0; 60 y20 o0; 72 y0 o1; 100']]],
  'Color picker': [box(40, 40, 460, 260, 'swatches', [O, B, G, P, Y, T, R, '#fff'].map(c => `<i style="background:${c}"></i>`).join('')) + box(190, 90, 120, 120, 'loupe') + label(180, 228, 140, '#7CC894', 'toast'), [['.loupe', '0 x-120 y-30; 15; 55 x0 y0; 100'], ['.toast', '0 s.7 o0; 58 s.7 o0; 70 s1 o1; 100']]],
  'Media tools': [win(60, 50, 420, 220, '', `<div class="photo short"></div><div class="job">movie.mov ${bar(34)}</div>`), [['.fill', '0 w330; 25 w330; 65 w120; 100']]],
  'Text snippets': [win(50, 60, 440, 210, '', `${words(60)}<p class="was">;addr</p><p class="now">12 Harbor Street, Lisbon</p>`), [typed('.was'), ['.was', '0 o1; 55 o1; 58 o0; 100'], ['.now', '0 o0 s.96; 57 o0 s.96; 64 o1 s1; 100']]],
  'Paste as plain text': [win(40, 70, 220, 170, '', '<p class="fancy">Hello there</p>') + win(280, 70, 220, 170, 'b', '<p class="plain">Hello there</p>') + keys(190, 264, '⌥ ⇧ ⌘ V'), [press('.keys', 25), fade('.plain', 38)]],
  'Clean links': [win(30, 90, 480, 130, '', '<p class="url">shop.example/lamp<span class="junk">?utm_source=mail</span></p>') + label(180, 246, 180, 'Link cleaned', 'toast a'), [['.junk', '0 o1; 30 o1; 55 o0; 100'], ['.a', '0 y20 o0; 58 y20 o0; 70 y0 o1; 100']]],
  'Cut and paste files': [win(30, 30, 225, 200, '', '') + win(285, 30, 225, 200, '', '') + file(350, 90, 'Notes.txt') + keys(66, 262, '⌘ X', 'k1') + keys(326, 262, '⌘ V', 'k2'), [press('.k1', 14), press('.k2', 48), ['.f', '0 x-255 o1; 18 x-255 o.4; 52 x-255 o.4; 53 x0 o0; 64 x0 o1; 100']]],
  'Rename shortcut': [win(70, 40, 400, 250, '', '') + file(205, 100, '<b class="was">IMG_204</b><b class="now">Harbor</b>', 'f big') + keys(330, 230, 'F2'), [press('.keys', 16), ['.was', '0 o1; 32 o1; 36 o0; 100'], ['.now', '0 o0; 36 o0; 44 o1; 100']]],
  'New File': [win(40, 30, 460, 280, '', '') + box(120, 80, 210, 156, 'menu', '<b>New folder</b><b class="hot">New file</b><b>Get info</b>') + file(365, 130, 'Untitled.txt') + pointer(270, 150), [['.p', '0 x90 y90; 15; 40 x0 y0; 100'], ['.hot', null, [{ background: '#0000' }, { background: '#0000', offset: .36 }, { offset: .42 }, {}]], ['.f', '0 s.5 o0; 52 s.5 o0; 66 s1 o1; 100']]],
  'Disk image installer': [win(50, 50, 440, 220, '', '') + app(120, 130, O, 'a', 'Now Playing', 74) + box(330, 116, 110, 100, 'folder', icon('Quick panel')) + label(205, 146, 120, '<i class="go"></i>'), [['.a', '0 x0 s1; 20; 60 x226 s.6; 100'], ['.go', '0 o1; 60 o1; 72 o0; 100']]],
  // Play
  'Now Playing': [island(420, 210, `<div class="track2"><div class="cover"></div><span><b>Slow Harbor</b>Paper Lanterns</span></div>${bar(60)}<div class="ctl"><i class="prev"></i><i class="pause"></i><i class="nxt"></i></div>`), [grow, ['.fill', '0 w90; 30 w90; 100 w224']]],
  'Lyrics': [island(420, 230, '<div class="lyr"><b class="l1">The boats come in</b><b class="l2">with paper lights</b><b class="l3">and the harbor hums</b></div>'), [['.l1', '0 o1; 30 o1; 38 o.35; 100'], ['.l2', '0 o.35; 30 o.35; 38 o1; 62 o1; 70 o.35; 100'], ['.l3', '0 o.35; 62 o.35; 70 o1; 100']]],
  'Up next': [list(row(O, 'Slow Harbor', 'Playing'), row(B, 'Night Ferry', '3:12'), row(P, 'Tin Roof', '2:48'), row(G, 'Low Tide', '4:05')), [grow]],
  'Bars follow the music': [island(300, 46, `<span class="pill"><i class="cover mini"></i><span class="eq">${'<i></i>'.repeat(5)}</span></span>`) + box(150, 110, 240, 150, 'eq huge', '<i></i>'.repeat(7)), [...[1, 2, 3, 4, 5, 6, 7].map(n => [`.eq i:nth-child(${n})`, null, [0, 1, 2, 3, 4, 5, 6, 7, 8].map(k => ({ transform: `scaleY(${.25 + .75 * Math.abs(Math.sin(n * 1.7 + k * 2.1))})` }))])]],
  'Browser': [island(470, 300, `<div class="field"><span class="q">harbor walks lisbon</span></div><div class="site"><b></b>${words(80, 60)}</div>`), [typed('.q'), ['.site', '0 y20 o0; 56 y20 o0; 70 y0 o1; 100']]],
  'Video': [island(470, 300, `<div class="photo film2"><i class="play"></i></div>${bar(45)}`), [grow, ['.play', '0 s1 o1; 40 s1 o1; 46 s.8 o1; 56 s1.4 o0; 100'], ['.fill', '0 w4; 50 w4; 100 w190']]],
  'Volume mixer': [list(row(O, 'Music', bar(80)), row(B, 'Video call', bar(55, 'fill two')), row(G, 'Game', bar(20, 'fill three'))), [['.fill', '0 w20; 20 w20; 45 w104; 100'], ['.two', '0 w130; 40 w130; 65 w70; 100'], ['.three', '0 w110; 60 w110; 85 w26; 100']]],
  'Output switcher': [box(60, 80, 190, 170, 'dev d1', `${icon('Preferred audio devices')}Headphones`) + box(290, 80, 190, 170, 'dev d2', `${icon('Displays')}Speakers`) + box(60, 80, 190, 170, 'pick round'), [['.pick', '0 x0; 30 x0; 50 x230; 100']]],
  'Preferred audio devices': [panel(row(B, 'Desk speakers', '1', 'one2'), row(O, 'Headphones', '2', 'two2'), row(G, 'Mac speakers', '3')), [['.one2', '0 y56; 25 y56; 50 y0; 100'], ['.two2', '0 y-56; 25 y-56; 50 y0; 100']]],
  'Mute microphone': [box(190, 50, 160, 160, 'disc a', icon('Mute microphone')) + label(180, 236, 180, 'Microphone off', 'toast'), [['.a', '0 s1; 20 s1; 26 s.86; 36 s1; 100'], ['.toast', '0 y15 o0; 34 y15 o0; 46 y0 o1; 100']]],
  'Music app blocker': [keys(110, 130, '▶', 'big') + label(210, 156, 100, '<i class="go"></i>') + app(340, 116, P, 'a', 'Now Playing', 100) + box(370, 100, 100, 0, 'no', icon('Music app blocker')), [press('.keys', 18), ['.a', '0 y0; 28 y0; 36 y-22; 44 y0; 100 o.45'], ['.no', '0 s.4 o0; 42 s.4 o0; 54 s1 o1; 100']]],
  'Camera preview': [island(330, 270, '<div class="cam"><i class="hd"></i><i class="bd"></i></div>'), [grow, ['.hd', '0 x-6; 50 x6; 100 x-6'], ['.bd', '0 x-3; 50 x3; 100 x-3']]],
  // Desk
  'Window layouts': [win(24, 24, 242, 292, 'a') + win(274, 24, 242, 292, 'b two', words(60, 80)), [['.a', '0 x60 y50 w210 h170; 15; 38 x0 y0 w242 h292; 100'], ['.b', '0 x-40 y90 w210 h170; 45; 68 x0 y0 w242 h292; 100']]],
  'Window switcher': [box(35, 85, 470, 170, 'glass', [B, O, G, P].map(c => `<span><i style="background:${c}"></i>${words(80, 50)}</span>`).join('')) + box(47, 97, 104, 146, 'pick round'), [['.pick', '0 x0; 15 x0; 28 x114; 45 x114; 58 x228; 100']]],
  'Maximize windows': [win(16, 16, 508, 308, 'a', words(60, 85, 70, 40)) + pointer(60, 30), [['.a', '0 x110 y70 w290 h180; 30; 55 x0 y0 w508 h308; 100'], ['.p', '0 x200 y180; 22 x110 y70; 30 x110 y70 s.85; 35 s1; 100']]],
  'Dock previews': [dock(APPS) + box(110, 96, 320, 140, 'glass a', [O, O].map(c => `<span><i style="background:${c}"></i>${words(80, 50)}</span>`).join('')) + pointer(205, 296), [['.p', '0 x160 y-120; 30 x0 y0; 100'], ['.a', '0 y30 s.8 o0; 32 y30 s.8 o0; 48 y0 s1 o1; 100']]],
  'Dock clicks': [win(110, 26, 320, 200, 'a') + dock(APPS) + pointer(270, 296), [['.p', '0 x90 y-90; 22 x0 y0; 26 s.82; 32 s1; 100'], ['.a', '0 x0 y0 s1 o1; 30; 52 y170 s.1 o0; 62; 82 y0 s1 o1; 100']]],
  'Fixed Spaces': [[1, 2, 3, 4].map(n => screen(28 + (n - 1) * 124, 110, 112, 78, n === 3 ? 'c' : '', `<b>${n}</b>`)).join('') + box(24, 106, 120, 86, 'pick round'), [['.pick', '0 x0; 15 x0; 32 x248; 50 x248; 66 x124; 100']]],
  'Quit on close': [win(110, 26, 320, 200, 'a') + dock([[B], [O, 'q'], [G]]) + label(150, 120, 240, 'The app quit too', 'toast done') + pointer(120, 38), [fade('.done', 66), ['.p', '0 x160 y130; 25 x0 y0; 30 s.82; 36 s1; 100'], ['.a', '0 s1 o1; 32 s1 o1; 46 s.85 o0; 100'], ['.q', '0 s1 o1; 50 s1 o1; 66 s.3 o0; 100']]],
  'Quit protection': [win(90, 24, 360, 200, 'a') + keys(208, 262, '⌘ Q') + box(222, 76, 96, 96, 'disc sh', icon('Quit protection')), [press('.keys', 16), ['.a', '0 x0; 24 x0; 28 x-8; 33 x8; 38 x-4; 43 x0; 100'], ['.sh', '0 s.4 o0; 26 s.4 o0; 40 s1 o1; 100']]],
  'Super key': [keys(60, 130, 'caps', 'big') + label(188, 156, 80, '<i class="go"></i>') + keys(270, 136, '⌃ ⌥ ⇧ ⌘', 'b'), [press('.big', 18), ['.b', '0 x-40 o0; 28 x-40 o0; 44 x0 o1; 100']]],
  'Double key filter': [win(60, 50, 420, 140, '', '<p class="word">hel<s class="junk">l</s>lo</p>') + keys(200, 230, 'L L'), [['.keys kbd:last-child', '0 o1; 40 o1; 55 o.25; 100'], ['.junk', '0 o1 w16; 40 o1 w16; 55 o0 w0; 100']]],
  'Mouse scroll direction': [page(50, 30, 260, 280) + mouse(380, 80) + box(400, 32, 52, 40, 'dir', '<i></i>'), [['.long', '0 y-160; 40 y-60; 50 y-60; 95 y-200; 100'], ['.dir', '0 r0; 42 r0; 52 r180; 100'], ['.wheel', '0 y0; 40 y20; 50 y20; 95 y-4; 100']]],
  'Smooth scrolling': [page(50, 30, 260, 280) + mouse(380, 100), [['.long', '0 y0; 95 y-300; 100'], ['.wheel', '0 y0; 95 y24; 100']]],
  'Linear scrolling': [page(50, 30, 260, 280) + mouse(380, 100), [['.long', '0 y0; 15 y0; 20 y-75; 35 y-75; 40 y-150; 55 y-150; 60 y-225; 75 y-225; 80 y-300; 100'], ['.wheel', '0 y0; 15 y0; 20 y6; 35 y6; 40 y12; 55 y12; 60 y18; 75 y18; 80 y24; 100']]],
  'Faster scrolling': [page(50, 30, 260, 280) + mouse(380, 60) + keys(395, 236, '⌥'), [press('.keys', 28), ['.long', '0 y0; 30 y-40; 50 y-420; 100']]],
  'Sideways scrolling': [box(40, 40, 300, 240, 'win page', `<div class="wide">${[O, B, G, P, Y].map(c => `<b style="background:${c}"></b>`).join('')}</div>`) + mouse(390, 60) + keys(405, 236, '⇧'), [press('.keys', 14), ['.wide', '0 x0; 24 x0; 85 x-340; 100'], ['.wheel', '0 y0; 24 y0; 85 y24; 100']]],
  'Zoom': [box(40, 40, 300, 240, 'win page', '<div class="photo zm"></div>') + mouse(390, 60) + keys(405, 236, '⌃'), [press('.keys', 14), ['.zm', '0 s1; 24 s1; 70 s1.9; 100'], ['.wheel', '0 y0; 24 y0; 70 y-10; 100']]],
  'Focus follows mouse': [win(36, 40, 270, 200, 'a') + win(240, 110, 270, 200, 'b') + pointer(380, 210), [['.p', '0 x-250 y-90; 25; 55 x0 y0; 100'], ['.b', '0 o.5; 42 o.5; 52 o1; 100'], ['.a', '0 o1; 42 o1; 52 o.5; 100']]],
  'No mouse acceleration': [box(60, 90, 420, 4, 'rule') + box(60, 250, 420, 4, 'rule') + mouse(60, 180, 'wheel') + pointer(80, 60), [['.mouse', '0 x0; 12 x0; 45 x326; 58 x326; 78 x0; 100 x326'], ['.p', '0 x0; 12 x0; 45 x326; 58 x326; 78 x0; 100 x326']]],
  'Side buttons': [page(180, 30, 320, 280, 'a') + mouse(48, 100, 'side'), [['.side', '0 s1 o.6; 25 s1 o.6; 30 s1.2 o1; 40 s1 o1; 100'], ['.long', '0 x0 o1; 32 x0 o1; 46 x320 o0; 47 x-320 o0; 62 x0 o1; 100']]],
  'Mouse button shortcuts': [mouse(80, 100, 'side') + label(200, 156, 80, '<i class="go"></i>') + keys(300, 140, '⌘ C', 'b'), [['.side', '0 s1; 20 s1; 26 s1.25; 36 s1; 100'], ['.b', '0 s1; 34 s1; 40 s.86; 50 s1; 100']]],
  'Extra click filter': [mouse(224, 34, 'left') + box(150, 214, 60, 60, 'tap t1', '1') + box(330, 214, 60, 60, 'tap t2', '2') + box(330, 214, 60, 60, 'no small', icon('Music app blocker')), [['.left', '0 o.3; 12 o1; 20 o.3; 26 o1; 34 o.3; 100'], ['.t1', '0 s.4 o0; 12 s.4 o0; 22 s1 o1; 100'], ['.t2', '0 s.4 o0; 26 s.4 o0; 36 s1 o1; 52 o1; 64 o.35; 100'], ['.no', '0 o0; 52 o0; 64 o1; 100']]],
  'Trackpad middle click': [box(120, 40, 300, 210, 'padd', '<i></i><i></i><i></i>') + label(170, 272, 200, 'Middle click', 'toast a'), [['.padd i', '0 s1; 24 s1; 30 s.7; 42 s1; 100'], ['.a', '0 y14 o0; 34 y14 o0; 46 y0 o1; 100']]],
  // Mac
  'Cleaner': [panel(row(O, 'App caches', '✓', 'r1'), row(B, 'Old installers', '✓', 'r2'), row(G, 'Family photos', 'Keep')), [['.r1', '0 x0 o1; 35 x0 o1; 52 x60 o.15; 100'], ['.r2', '0 x0 o1; 45 x0 o1; 62 x60 o.15; 100']]],
  'Uninstaller': [app(90, 60, P, 'a', 'Scratchpad', 90) + file(210, 60, 'Settings', 'f1') + file(320, 60, 'Cache', 'f2', O) + box(215, 190, 110, 110, 'disc tr', icon('Uninstaller')) + label(170, 90, 200, 'All of it removed', 'toast done'), [fade('.done', 74), ['.a', '0 x0 y0 s1 o1; 20; 42 x135 y155 s.2 o0; 100'], ['.f1', '0 x0 y0 s1 o1; 32; 54 x12 y155 s.2 o0; 100'], ['.f2', '0 x0 y0 s1 o1; 44; 66 x-98 y155 s.2 o0; 100'], ['.tr', '0 s1; 64 s1; 70 s1.12; 78 s1; 100']]],
  'App updates': [panel(row(B, 'Photo editor', '<u class="u1">Update</u>'), row(O, 'Notes app', '<u class="u2">Update</u>'), row(G, 'Music app', 'Up to date')) + pointer(420, 95), [['.p', '0 x40 y140; 25 x0 y0; 30 s.82; 36 s1; 100'], ['.u1', '0 s1; 28 s1; 32 s.86; 40 s1; 100']]],
  'Homebrew': [panel(row(O, 'ffmpeg', bar(100)), row(Y, 'git', bar(100, 'fill two')), row(G, 'node', 'Up to date')), [['.fill', '0 w5; 15 w5; 55 w130; 100'], ['.two', '0 w5; 45 w5; 85 w130; 100']]],
  'Stop a process': [panel(row(R, 'Stuck export', '98%', 'r1'), row(B, 'Mail', '3%'), row(G, 'Music', '2%')) + pointer(400, 100), [['.p', '0 x40 y140; 28 x0 y0; 33 s.82; 38 s1; 100'], ['.r1', '0 x0 o1; 36 x0 o1; 52 x60 o0; 100']]],
  'Open ports': [panel(row(G, 'Website preview', '5180'), row(B, 'Database', '5432'), row(O, 'Printing', '631')), [['.row:nth-child(1)', '0 x-20 o0; 10 x-20 o0; 24 x0 o1; 100'], ['.row:nth-child(2)', '0 x-20 o0; 22 x-20 o0; 36 x0 o1; 100'], ['.row:nth-child(3)', '0 x-20 o0; 34 x-20 o0; 48 x0 o1; 100']]],
  'Quit apps': [win(110, 26, 320, 200, 'a') + dock([[B, 'q1'], [O, 'q2'], [G, 'q3'], [P, 'q4']]) + label(170, 130, 200, 'All apps quit', 'toast done'), [fade('.done', 72), fade('.a', 20, false), ...[1, 2, 3, 4].map(n => [`.q${n}`, `0 s1 o1; ${10 + n * 12} s1 o1; ${20 + n * 12} s.4 o.12; 100`])]],
  'Cleaning mode': [box(60, 130, 420, 160, 'kbdd', '<i></i>'.repeat(30)) + box(222, 20, 96, 96, 'disc a', icon('Quit protection')) + box(90, 160, 100, 80, 'cloth'), [pop('.a'), ['.cloth', '0 x-20 r-8; 25 x-20 r-8; 50 x220 r8; 75 x40 r-8; 100 x260 r8']]],
  'Keep awake': [screen(110, 70, 320, 200, 'on', words(60, 80, 40)) + pill('Keep awake', '1 h', 190), [['.a', '0 y-50; 15 y-50; 30 y0; 100'], ['.on', '0 o1; 10 o.35; 22 o.35; 36 o1; 100']]],
  'Displays': [screen(40, 50, 270, 170, 'on') + screen(340, 90, 160, 110, 'c') + box(60, 262, 220, 0, 'solo', bar(85)) + box(340, 262, 150, 0, 'solo', bar(40, 'fill two')), [['.on', '0 o.4; 20 o.4; 50 o1; 100'], ['.fill', '0 w50; 20 w50; 50 w187; 100'], ['.c', '0 o1; 50 o1; 80 o.55; 100'], ['.two', '0 w140; 50 w140; 80 w60; 100']]],
  'Extra brightness': [screen(110, 50, 320, 210, 'on sun', icon('Extra brightness')), [['.sun svg', '0 s.7 r0; 20 s.7 r0; 60 s1.2 r45; 100'], ['.on', '0 o.55; 20 o.55; 60 o1; 100']]],
  'Bluetooth on sleep': [screen(90, 60, 260, 180, 'on') + box(390, 100, 100, 100, 'disc a', icon('Bluetooth on sleep')), [['.on', '0 o1; 25 o1; 45 o.2; 100'], ['.a', '0 o1; 45 o1; 60 o.3; 100']]],
  'Accessory alerts': [pill('Accessory alerts', '20%', 240) + box(200, 120, 140, 140, 'disc', icon('Preferred audio devices')), [['.a', '0 y-50; 25 y-50; 42 y0; 100'], ['.disc', '0 s1; 25 s1; 32 s1.07; 42 s1; 100']]],
  'Connected devices': [screen(50, 100, 220, 140, 'on') + app(330, 50, B, 'a', 'Disks', 64) + app(420, 130, O, 'b', 'Camera preview', 64) + app(330, 210, G, 'c', 'Displays', 64) + label(60, 150, 200, '3 devices', 'num'), [['.a', '0 x60 o0; 12 x60 o0; 28 x0 o1; 100'], ['.b', '0 x60 o0; 26 x60 o0; 42 x0 o1; 100'], ['.c', '0 x60 o0; 40 x60 o0; 56 x0 o1; 100'], fade('.num', 56)]],
  'Wallpaper': [screen(70, 30, 400, 250, 'w1') + screen(70, 30, 400, 250, 'w2'), [['.w2', '0 o0; 35 o0; 60 o1; 100']]],
  'Radial menu': [box(140, 40, 260, 260, 'wheel2', `<i class="slice"></i>${['Clipboard history', 'Screenshots', 'Timer', 'Browser', 'Color picker', 'Keep awake'].map((n, i) => `<span style="transform:rotate(${i * 60}deg) translateY(-90px) rotate(-${i * 60}deg)">${icon(n)}</span>`).join('')}`), [['.wheel2', '0 s.5 o0; 8 s.5 o0; 24 s1 o1; 100'], ['.slice', '0 r0; 30 r0; 42 r60; 60 r60; 72 r120; 100']]],
  'Quick panel': [win(40, 30, 460, 280) + box(150, 70, 240, 200, 'glass grid a', ['Timer', 'Color picker', 'Screenshots', 'Keep awake', 'Mute microphone', 'Scratchpad'].map(n => `<span>${icon(n)}</span>`).join('')), [pop('.a')]],
  'Quick toggles': [panel(row(B, 'Dark mode', '<u class="tg"><i class="kn"></i></u>'), row(O, 'Hide desktop icons', '<u class="tg off"><i></i></u>'), row(G, 'Empty the Trash', '<u>Empty</u>')) + pointer(420, 95), [['.p', '0 x40 y140; 25 x0 y0; 30 s.82; 36 s1; 100'], ['.kn', '0 x-20; 32 x-20; 42 x0; 100']]],
  'Processor': [gauge('Processor', 27, '27%', '48 °C'), gaugeIn], 'Graphics': [gauge('Graphics', 41, '41%', '51 °C'), gaugeIn],
  'Memory': [gauge('Memory', 62, '62%', 'Pressure is normal'), gaugeIn], 'Disks': [gauge('Disks', 54, '54%', '460 GB free'), gaugeIn], 'Power': [gauge('Power', 86, '86%', 'Charging, 28 W'), gaugeIn],
  'Network': [box(50, 50, 440, 190, 'plot', '<svg viewBox="0 0 440 190"><path class="gl" pathLength="100" d="M0 150C40 140 60 60 100 80s50 80 90 60 40-110 90-100 40 90 80 70 40-70 80-80"/></svg>') + label(120, 258, 300, '84 Mb/s down'), [['.gl', null, [{ strokeDashoffset: 100 }, { strokeDashoffset: 100, offset: .1 }, { strokeDashoffset: 0, offset: .7 }, { strokeDashoffset: 0 }]]]],
  // Everywhere
  'The island': [island(420, 220, `<div class="tabs2">${['Now', 'Keep', 'Play', 'Desk', 'Mac'].map((t, i) => `<b class="${i ? '' : 'sel'}">${t}</b>`).join('')}</div><div class="next2">${row(O, 'Design review', '10 min')}${row(B, 'Call with Maya', '2 pm')}</div>`) + pointer(300, 130), [['.isl', '0 s.36; 32 s.36; 52 s1; 100'], ['.p', '0 x90 y150; 30 x-20 y-112; 60 x-20 y-112; 85 x0 y0; 100']]],
  'Halo': [box(130, 30, 280, 280, 'orbit', ['Calendar', 'Clipboard history', 'Now Playing', 'Window layouts', 'Processor'].map((n, i) => `<span class="h${i}" style="--c:${[B, O, P, T, G][i]};transform:rotate(${i * 72}deg) translateY(-104px) rotate(-${i * 72}deg)"><u>${icon(n)}</u></span>`).join('')) + pointer(262, 158), [['.orbit', '0 s.3 r-60 o0; 12 s.3 r-60 o0; 40 s1 r0 o1; 100'], ['.p', '0 x0 y0; 50 x0 y0; 70 x68 y-70; 100'], ['.h1 u', '0 s1; 60 s1; 74 s1.3; 100']]],
  'Command Bar': [box(50, 60, 440, 62, 'cmd', '<span class="q">keep awake</span>') + box(50, 136, 440, 136, 'cmd res', row(O, 'Keep awake for 1 hour', '↩') + row(B, 'Keep awake settings')), [typed('.q'), ['.res', '0 y-14 o0; 52 y-14 o0; 66 y0 o1; 100']]],
  'Gestures': [island(420, 130, `<div class="next2">${row(O, 'Slow Harbor', 'Playing')}</div>`) + box(150, 170, 240, 150, 'padd two3', '<i></i><i></i>'), [['.isl', '0 s.36; 30 s.36; 55 s1; 100'], ['.padd i', '0 y-30 o0; 12 y-30 o1; 50 y30 o1; 62 y30 o.4; 100']]],
  'Companion': [island(250, 150, '<div class="pal"><i></i><i></i><u></u></div>') + label(330, 60, 130, 'Hello!', 'toast a'), [['.isl', '0 y-110; 15 y-110; 35 y0; 100'], ['.pal i', null, [{ transform: 'none' }, { transform: 'none', offset: .5 }, { transform: 'scaleY(.1)', offset: .54 }, { transform: 'none', offset: .58 }, { transform: 'none' }]], ['.a', '0 s.5 o0; 42 s.5 o0; 54 s1 o1; 100']]],
  'Live progress': [island(330, 46, `<span class="pill">${icon('Downloads')}<b>64%</b></span>`) + win(70, 100, 400, 200, '', `<p class="mono">npm run build</p>${bar(64)}${words(50, 70)}`), [['.fill', '0 w10; 90 w230; 100']]],
  'Island styles': [[['#000', '#fff'], ['#f6f3ee', '#222'], ['#ffffff2e', '#fff']].map(([c, t], i) => box(110, 30 + i * 100, 320, 76, `style s${i}`, `<i class="cover mini"></i><b>${['Dark', 'Light', 'Glass'][i]}</b>`, `background:${c};color:${t}`)).join(''), [0, 1, 2].map(n => [`.s${n}`, `0 y-16 o0; ${8 + n * 14} y-16 o0; ${24 + n * 14} y0 o1; 100`])],
};

// Turns the short notation above into keyframes.
const frames = text => {
  const now = { x: 0, y: 0, s: 1, r: 0 };
  const steps = text.split(';').map(step => step.trim().split(/\s+/));
  const moves = /\b[xysr][-.\d]/.test(text);
  return steps.map(([at, ...changes]) => {
    for (const change of changes) now[change[0]] = parseFloat(change.slice(1));
    const frame = { offset: at / 100, easing: 'cubic-bezier(.35,.1,.2,1)' };
    if (moves) frame.transform = `translate(${now.x}px,${now.y}px) rotate(${now.r}deg) scale(${now.s})`;
    if ('o' in now) frame.opacity = now.o;
    if ('w' in now) frame.width = `${now.w}px`;
    if ('h' in now) frame.height = `${now.h}px`;
    return frame;
  });
};

// Draws a scene. It plays three times and rests on its last frame.
export const playScene = (stage, name, moving) => {
  const [html, moves] = scenes[name];
  stage.innerHTML = html;
  for (const [target, text, raw] of moves) {
    for (const part of stage.querySelectorAll(target)) {
      const run = part.animate(raw || frames(text), { duration: 4200, iterations: moving ? 3 : 1, fill: 'both' });
      if (moving) run.currentTime = 300;
      if (!moving) run.finish();
    }
  }
};
