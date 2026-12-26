// The training room: the game's sim pod in the browser. A port of
// scripts/mission.gd (player, shield, shots), scripts/threat.gd (enemies) and
// scripts/training.gd (drills). Same 480x480 logical arena and the same numbers.
// As in the game, everything hostile in a drill is a neon outline, never solid.
{
const $ = s => document.querySelector(s), S = SIM_ASSETS, TAU = Math.PI * 2;
const L = 480, K = 176 / 480, C = 240, RADIUS = 19.5, BLOCK_R = 23, CANNON = 34, ASSIST = .42;
const COL = { sync: '#7fe4ee', white: '#e6e1d3', teal: '#3d7672', lemon: '#d6cf72', line: '#5ff0e6', holo: '#5fb7bf', holoD: '#2f6f7a', drone: '#ff4fd8', rock: '#ff9a2e', blood: '#d0484a', ember: '#f0a050' };
const TYPES = { // data/enemies.json
  asteroid: { rock: 1, speed: 300, size: 18, hp: 99 }, asteroid_slow: { rock: 1, speed: 190, size: 18, hp: 99 },
  drone_basic: { speed: 110, size: 22, hp: 2 }, drone_sine: { speed: 96, size: 22, hp: 1 }, drone_fast: { speed: 250, size: 22, hp: 1 },
  drone_shifter: { speed: 92, size: 22, hp: 2 }, charger_drone: { speed: 320, size: 30, hp: 3 },
  drone_tank: { speed: 75, size: 40, hp: 5 }, circle_shooter_drone: { speed: 145, size: 42, hp: 6 },
};
const MODULES = [ // Data.TRAINING and Training.build
  { id: 'block', name: 'Blocking', say: ['Rocks only. Turn your back to them and let the shield take the hit.'],
    counts: [10, 16, 22], gaps: [2.2, 1.5, 1.05], pools: [['asteroid_slow'], ['asteroid'], ['asteroid']] },
  { id: 'shoot', name: 'Shooting', say: ['Drones only. Face them and fire before they reach the planet.'],
    counts: [8, 12, 16], gaps: [2.6, 1.9, 1.4], pools: [['drone_basic'], ['drone_basic', 'drone_sine'], ['drone_basic', 'drone_sine', 'drone_fast', 'drone_shifter']] },
  { id: 'combo', name: 'Combined', say: ["Both at once. Block what you can't shoot, shoot what you can't block."],
    counts: [12, 18, 24], gaps: [2, 1.5, 1.1], pools: [['asteroid_slow', 'drone_basic'], ['asteroid', 'drone_basic', 'charger_drone', 'drone_sine'], ['asteroid', 'drone_basic', 'charger_drone', 'drone_tank', 'drone_fast', 'circle_shooter_drone']] },
];
const ROMAN = ['I', 'II', 'III'];
const still = matchMedia('(prefers-reduced-motion: reduce)');
const rnd = (a, b) => a + Math.random() * (b - a), hyp = Math.hypot;
const wrap = a => { a = (a + Math.PI) % TAU; return (a < 0 ? a + TAU : a) - Math.PI; };
const pick = a => a[Math.floor(Math.random() * a.length)];

// ---- sprites and sound ---------------------------------------------------------
const cv = $('#game'), g = cv.getContext('2d'), atlas = new Image();
let pixels = null, white = atlas, red = atlas; // white and red: tinted copies, for flashes
atlas.onload = () => {
  const c = document.createElement('canvas'); c.width = atlas.width; c.height = atlas.height;
  const x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(atlas, 0, 0); pixels = x;
  const tint = col => { const k = document.createElement('canvas'); k.width = atlas.width; k.height = atlas.height; const y = k.getContext('2d'); y.drawImage(atlas, 0, 0); y.globalCompositeOperation = 'source-in'; y.fillStyle = col; y.fillRect(0, 0, k.width, k.height); return k; };
  white = tint('#fff'); red = tint(COL.blood);
  drawThreatCards(); draw();
};
atlas.src = S.atlas;
const spr = (key, x, y, ctx = g, img = atlas) => { const r = S.rects[key]; ctx.drawImage(img, r[0], r[1], r[2], r[3], Math.round(x - r[2] / 2), Math.round(y - r[3] / 2), r[2], r[3]); };
const dot = (x, y, w, c, a = 1) => { g.globalAlpha = a; g.fillStyle = c; g.fillRect(Math.round(x), Math.round(y), w, w); g.globalAlpha = 1; };
function circle(x, y, r, c, a = 1) { // a one-pixel ring with no antialiasing
  g.globalAlpha = a; g.fillStyle = c;
  const n = Math.max(8, Math.ceil(r * 8)), seen = new Set();
  for (let i = 0; i < n; i++) {
    const px = Math.round(x + Math.cos(i * TAU / n) * r), py = Math.round(y + Math.sin(i * TAU / n) * r), k = px * 999 + py;
    if (!seen.has(k)) { seen.add(k); g.fillRect(px, py, 1, 1); }
  }
  g.globalAlpha = 1;
}
let ac, bufs = {}, sound = true;
function initSound() {
  if (ac) return ac.resume();
  const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return;
  ac = new AC();
  for (const n in S.sounds) {
    const b = Uint8Array.from(atob(S.sounds[n]), c => c.charCodeAt(0));
    ac.decodeAudioData(b.buffer, d => bufs[n] = d, () => {});
  }
}
function sfx(n, rate = 1, db = -6) {
  if (!ac || !sound || !bufs[n]) return;
  const s = ac.createBufferSource(), v = ac.createGain();
  s.buffer = bufs[n]; s.playbackRate.value = rate; v.gain.value = 10 ** ((db - 4) / 20);
  s.connect(v).connect(ac.destination); s.start();
}

// ---- state ------------------------------------------------------------------------
let m = null;            // the running session
let state = 'menu';      // menu, run, pause, over
let face = -Math.PI / 2, aim = 'key', fireBuf = 0;
const held = new Set();
let done = {}; try { done = JSON.parse(localStorage.getItem('pk_training') || '{}') || {}; } catch {}
const sound0 = () => { $('#snd').textContent = 'Sound: ' + (sound ? 'on' : 'off'); $('#snd').setAttribute('aria-pressed', sound); };

function session(o) {
  return { ...o, t: 0, i: 0, clock: 0, hp: 5, score: 0, shown: 0, blocks: 0, kills: 0, hits: 0, streak: 0, best: 0, shotsIn: 0,
    threats: [], bolts: [], shots: [], parts: [], rings: [], pops: [], marks: [], cd: 0, freeze: 0, slow: 0, hurt: 0, shake: 0, recoil: 0, pulse: 0, heart: 0, endT: -1 };
}

// ---- enemies ------------------------------------------------------------------------
function edge(deg, margin) { // Mission._edge_point; 0 degrees is up
  const a = (deg - 90) * Math.PI / 180, x = Math.cos(a), y = Math.sin(a), h = C + margin;
  const t = Math.min(Math.abs(x) > 1e-4 ? h / Math.abs(x) : 1e9, Math.abs(y) > 1e-4 ? h / Math.abs(y) : 1e9);
  return [C + x * t, C + y * t];
}
function spawn(kind, deg, o = {}) {
  const T = TYPES[kind], [x, y] = edge(deg, kind === 'drone_fast' ? -68 : 42);
  const th = { kind, ...T, x, y, max: T.hp, stun: 0, flash: 0, anim: rnd(0, 10), v: Math.floor(rnd(0, 5)), spin: rnd(-9, 9), mode: 'approach', left: 0, dx: 0, dy: 0,
    intro: kind === 'drone_fast' ? .55 : 0, st: rnd(0, TAU), sg: pick([-1, 1]), trail: 0, ...o };
  if (kind === 'drone_tank') th.left = o.left ?? 2;
  if (kind === 'circle_shooter_drone') { th.oct = Math.round(Math.atan2(y - C, x - C) / (Math.PI / 4)); th.mode = 'entry'; }
  if (th.intro) sfx('portal', rnd(.9, 1.15), -14);
  m.threats.push(th); return th;
}
function toward(th, speed, d) {
  const x = C - th.x, y = C - th.y, l = hyp(x, y) || 1;
  th.dx = x / l; th.dy = y / l; th.x += th.dx * speed * d; th.y += th.dy * speed * d;
}
function orbit(th, target, step, r) { // returns true on arrival
  let a = Math.atan2(th.y - C, th.x - C); const rem = wrap(target - a), ox = th.x, oy = th.y, there = Math.abs(rem) <= Math.abs(step);
  a = there ? target : a + step;
  th.x = C + Math.cos(a) * r; th.y = C + Math.sin(a) * r; th.dx = th.x - ox; th.dy = th.y - oy;
  return there;
}
const dist = o => hyp(o.x - C, o.y - C);
function tell(th, charger) { sfx('tell', charger ? 1.2 : .9, -11); m.marks.push({ th, t: .6 }); }
function enemyFire(th, speed, r, tank) {
  const l = dist(th) || 1;
  m.shots.push({ x: th.x, y: th.y, dx: (C - th.x) / l, dy: (C - th.y) / l, speed, r, tank, trail: [] });
  sfx('enemy_shoot', rnd(.9, 1.1), -10);
}
const MOVE = {
  drone_sine(th, d) {
    const l = dist(th) || 1, fx = (C - th.x) / l, fy = (C - th.y) / l, s = Math.sin(th.st) * .82 * th.sg;
    const x = fx - fy * s, y = fy + fx * s, n = hyp(x, y); th.dx = x / n; th.dy = y / n;
    th.x += th.dx * th.speed * d; th.y += th.dy * th.speed * d; th.st += d * 5.4;
  },
  drone_shifter(th, d) {
    if (th.mode === 'shift') { if (orbit(th, th.to, 4.8 * d * th.sg, th.r)) th.mode = 'final'; return; }
    if (th.mode === 'approach' && dist(th) <= 185) {
      th.mode = 'shift'; th.r = dist(th);
      th.to = wrap(Math.round(Math.atan2(th.y - C, th.x - C) / (Math.PI / 2)) * Math.PI / 2 + th.sg * Math.PI / 2); return;
    }
    toward(th, th.speed, d);
  },
  charger_drone(th, d) {
    if (th.mode === 'hold' || th.mode === 'tell') {
      if ((th.left -= d) > 0) return;
      if (th.mode === 'hold') { th.mode = 'tell'; th.left = .7; tell(th, true); } else { th.mode = 'charge'; sfx('whoosh', 1.4, -10); }
      return;
    }
    if (th.mode === 'approach' && dist(th) <= 180) { th.mode = 'hold'; th.left = .5; return; }
    toward(th, th.mode === 'charge' ? th.speed : 68, d);
  },
  drone_tank(th, d) {
    th.left -= d;
    if (th.mode === 'tell') { if (th.left <= 0) { enemyFire(th, 290, 8, true); th.mode = 'approach'; th.left = 2; } return; }
    if (th.left <= 0) { th.mode = 'tell'; th.left = .8; tell(th); return; }
    toward(th, th.speed, d);
  },
  circle_shooter_drone(th, d) {
    const a = th.oct * Math.PI / 4;
    if (th.mode === 'entry') {
      const x = C + Math.cos(a) * 190 - th.x, y = C + Math.sin(a) * 190 - th.y, l = hyp(x, y);
      if (l <= Math.max(6, th.speed * d)) { th.mode = 'hold'; th.left = 1.15; } else { th.x += x / l * th.speed * d; th.y += y / l * th.speed * d; }
    } else if (th.mode === 'shift') { if (orbit(th, wrap(a), 4.5 * d * th.sg, 190)) { th.mode = 'hold'; th.left = 1.15; } }
    else if ((th.left -= d) <= 0) {
      if (th.mode === 'hold' && Math.random() <= .7) { enemyFire(th, 310, 7); th.mode = 'post'; th.left = .7; }
      else { const o = 1 + Math.floor(rnd(0, 7)); th.oct += o; th.sg = o <= 4 ? 1 : -1; th.mode = 'shift'; }
    }
  },
};
function tick(th, d) {
  th.anim += d;
  if (th.intro > 0) { th.intro -= d; if (th.intro <= 0) ring(th.x * K, th.y * K, 2, 9, .25, COL.sync); return; }
  th.stun = Math.max(0, th.stun - d); th.flash = Math.max(0, th.flash - d);
  if (th.stun <= 0 || th.steady) {
    (MOVE[th.kind] || ((t, dd) => toward(t, t.speed, dd)))(th, d);
    if (dist(th) <= RADIUS + th.size * .55) {
      const l = dist(th) || 1, back = -((th.x - C) / l * Math.cos(face) + (th.y - C) / l * Math.sin(face));
      if (th.rock && back >= .5) { blockFx(th.x * K, th.y * K); kill(th, true); return; }
      damage(); kill(th, false, true); return;
    }
  }
  if ((th.trail -= d) <= 0) {
    const l = dist(th) || 1, x = th.x * K, y = th.y * K;
    if (th.rock) { th.trail = .05; const bx = (th.x - C) / l, by = (th.y - C) / l; part(x + bx * 4, y + by * 4, bx * 14, by * 14, .28, COL.rock); }
    else if (th.kind === 'charger_drone' && th.mode === 'charge') { th.trail = .025; part(x, y, 0, 0, .2, COL.drone); }
    else if (th.kind === 'drone_fast') { th.trail = .05; part(x, y, 0, 0, .2, COL.drone); }
  }
}
function drop(th) { m.threats = m.threats.filter(o => o !== th); }
function keyOf(th) {
  if (th.rock) return `rock:${th.v}:${((Math.floor(th.anim * th.spin) % 16) + 16) % 16}`;
  const a = th.kind === 'drone_fast' && (th.dx || th.dy) ? Math.atan2(th.dy, th.dx) : Math.atan2(C - th.y, C - th.x);
  return `${th.kind}:${((Math.round(a / TAU * S.headings) % S.headings) + S.headings) % S.headings}:${Math.floor(th.anim * 5) % 2}`;
}
function kill(th, blocked, crashed) {
  drop(th);
  const x = th.x * K, y = th.y * K, col = blocked ? COL.sync : COL.drone;
  shatter(keyOf(th), x, y); ring(x, y, 2, 14, .3, col);
  sfx('enemy_die', rnd(.9, 1.1), -6);
  m.freeze = Math.max(m.freeze, .045); shake(1.5);
  if (crashed) return;
  const v = th.rock ? 100 : th.max * 100;
  m.score += v; m.pops.push({ x, y: y - 6, t: .6, s: '+' + v, c: blocked ? COL.sync : COL.lemon });
  if (blocked) { m.blocks++; m.streak++; m.best = Math.max(m.best, m.streak); if (m.streak > 1) sfx('combo', 1 + Math.min(m.streak, 10) * .05, -9); }
  else { m.kills++; m.streak = 0; }
}
function damage() {
  m.hits++; m.streak = 0; m.hurt = .3; m.slow = .18;
  if (!m.lesson) m.hp--;
  sfx('hurt', 1, -3); shake(4);
  for (let i = 0; i < 14; i++) { const a = rnd(0, TAU), v = rnd(20, 70); part(88, 88, Math.cos(a) * v, Math.sin(a) * v, rnd(.2, .45), pick([COL.blood, COL.ember, COL.white])); }
  if (m.hp <= 0) end(false);
}

// ---- effects ---------------------------------------------------------------------------
const part = (x, y, vx, vy, t, c) => m.parts.push({ x, y, vx, vy, t, t0: t, c });
const ring = (x, y, a, b, t, c) => m.rings.push({ x, y, a, b, t, t0: t, c });
const shake = a => { if (!still.matches) m.shake = Math.max(m.shake, a); };
function blockFx(x, y) {
  m.pulse = 1; m.freeze = Math.max(m.freeze, .05); shake(1.5); ring(x, y, 1, 9, .25, COL.sync); sfx('block', rnd(.95, 1.05));
  const d = Math.atan2(y - 88, x - 88);
  for (let i = 0; i < 10; i++) { const a = d + rnd(-1, 1), v = rnd(25, 80); part(x, y, Math.cos(a) * v, Math.sin(a) * v, rnd(.12, .3), pick([COL.sync, COL.white, COL.teal])); }
}
function shatter(key, x, y) { // the sprite breaks into its own pixels
  if (!pixels) return;
  const r = S.rects[key], d = pixels.getImageData(...r).data;
  for (let i = 0; i < r[2] * r[3]; i++) if (d[i * 4 + 3] > 127) {
    const ox = i % r[2] - r[2] / 2, oy = Math.floor(i / r[2]) - r[3] / 2, l = hyp(ox, oy) || 1, v = rnd(20, 70);
    part(x + ox, y + oy, ox / l * v + rnd(-10, 10), oy / l * v + rnd(-10, 10), rnd(.25, .6), `rgb(${d[i * 4]},${d[i * 4 + 1]},${d[i * 4 + 2]})`);
  }
}

// ---- player -----------------------------------------------------------------------------
function assist() { // everything but the mouse gets a nudge toward the drone it plainly faces
  if (aim === 'mouse') return face;
  let best = face, a0 = ASSIST;
  for (const th of m.threats) if (!th.rock && dist(th) < 330) {
    const a = Math.atan2(th.y - C, th.x - C), d = Math.abs(wrap(a - face)); if (d < a0) { a0 = d; best = a; }
  }
  return best;
}
function shoot() {
  if (m.cd > 0 || m.bolts.length >= 3) return false;
  const a = assist(); m.cd = .14; m.recoil = 3; m.fired = true;
  m.bolts.push({ x: C + Math.cos(face) * CANNON, y: C + Math.sin(face) * CANNON, dx: Math.cos(a), dy: Math.sin(a), trail: [] });
  sfx('shoot', rnd(.95, 1.08), -9); return true;
}
const pressFire = () => { if (state === 'run' && m.endT < 0 && !shoot()) fireBuf = .15; };
function keyAim() {
  if (aim !== 'key') return;
  const x = held.has('right') - held.has('left'), y = held.has('down') - held.has('up');
  if (x || y) face = Math.atan2(y, x);
}

// ---- one frame of play ---------------------------------------------------------------------
function step(dt) {
  keyAim();
  m.shake = Math.max(0, m.shake - dt * 14); m.hurt = Math.max(0, m.hurt - dt);
  for (const a of ['parts', 'rings', 'pops', 'marks']) m[a] = m[a].filter(p => (p.t -= dt) > 0);
  for (const p of m.parts) { p.x += p.vx * dt; p.y += p.vy * dt; p.vx *= .96; p.vy *= .96; }
  for (const p of m.pops) p.y -= dt * 16;
  if (m.shown < m.score) m.shown = Math.min(m.score, m.shown + Math.max(40, (m.score - m.shown) * 8) * dt);
  if (m.endT >= 0) { if ((m.endT -= dt) < 0) results(); return; }
  if (m.freeze > 0) { m.freeze -= dt; return; }
  m.recoil = Math.max(0, m.recoil - dt * 40); m.pulse = Math.max(0, m.pulse - dt * 4);
  m.cd -= dt; fireBuf -= dt;
  if (fireBuf > 0 && m.cd <= 0) { fireBuf = 0; shoot(); }
  const d = dt * (m.slow > 0 ? .28 : 1); m.slow -= dt;
  m.clock += dt;
  if (m.lesson) lessonTick(dt);
  else {
    m.t += dt;
    while (m.i < m.events.length && m.events[m.i].t <= m.t) { const e = m.events[m.i++]; spawn(e.kind, e.deg, e.speed ? { speed: e.speed } : {}); }
  }
  for (const th of [...m.threats]) { if (m.endT >= 0) return; tick(th, d); }
  for (const b of [...m.bolts]) {
    b.trail.unshift([b.x, b.y]); b.trail.length = Math.min(3, b.trail.length);
    b.x += b.dx * 560 * d; b.y += b.dy * 560 * d;
    let gone = b.x < -5 || b.y < -5 || b.x > L + 5 || b.y > L + 5;
    for (const th of gone ? [] : m.threats) if (hyp(th.x - b.x, th.y - b.y) <= th.size * .55 + 5) {
      gone = true;
      const back = Math.atan2(-b.dy, -b.dx);
      for (let i = 0; i < 7; i++) { const a = back + rnd(-1, 1), v = rnd(20, 65); part(b.x * K, b.y * K, Math.cos(a) * v, Math.sin(a) * v, rnd(.1, .28), pick([COL.line, COL.white])); }
      if (th.rock) { sfx('block', 1.6, -16); th.stun = .16; m.clinked = true; }
      else if ((th.hp -= 1) <= 0) kill(th, false);
      else { th.stun = .16; th.flash = .17; sfx('enemy_hit', rnd(.95, 1.1), -8); m.freeze = Math.max(m.freeze, .025); }
      break;
    }
    if (gone) m.bolts.splice(m.bolts.indexOf(b), 1);
  }
  for (const s of [...m.shots]) {
    s.trail.unshift([s.x, s.y]); s.trail.length = Math.min(4, s.trail.length);
    s.x += s.dx * s.speed * d; s.y += s.dy * s.speed * d;
    const l = dist(s), back = -((s.x - C) * Math.cos(face) + (s.y - C) * Math.sin(face));
    if (l <= BLOCK_R + s.r && back >= -s.r) { m.shots.splice(m.shots.indexOf(s), 1); blockFx(s.x * K, s.y * K); m.shotsIn++; }
    else if (l <= RADIUS + s.r) { m.shots.splice(m.shots.indexOf(s), 1); damage(); if (m.endT >= 0) return; }
  }
  if (m.hp === 1 && !m.lesson && (m.heart -= dt) <= 0) { m.heart = .9; sfx('heartbeat', 1, -6); }
  if (!m.lesson && m.i >= m.events.length && !m.threats.length && !m.shots.length) end(true);
}

// ---- drawing ----------------------------------------------------------------------------------
function draw() {
  if (!pixels) return;
  const t = still.matches ? 0 : performance.now() / 1000;
  g.setTransform(1, 0, 0, 1, 0, 0);
  if (m && m.shake > 0 && state === 'run') g.translate(Math.round(rnd(-m.shake, m.shake)), Math.round(rnd(-m.shake, m.shake)));
  g.drawImage(atlas, ...S.rects.grid, 0, 0, 176, 176);
  // radar sweep and tactical ring
  for (let k = 0; k < 6; k++) { const a = t * .9 - k * .05; for (let r = 12; r < 126; r += 1) dot(88 + Math.cos(a) * r, 88 + Math.sin(a) * r, 1, COL.line, .15 - k * .024); }
  for (let i = 0; i < 105; i++) if (i % 3 === 0) { const a = i * TAU / 105 + t * .05; dot(88 + Math.cos(a) * 66, 88 + Math.sin(a) * 66, 1, COL.teal, .4); }
  if (m) {
    for (const th of m.threats) {
      let x = th.x * K, y = th.y * K;
      if (th.intro > 0) { spr(`portal:${Math.floor(th.anim * 20) % 8}`, x, y); continue; }
      const wind = th.mode === 'tell';
      if (wind || th.flash > 0) { x += rnd(-1, 1); y += rnd(-1, 1); }
      const lit = th.flash > 0 || wind && Math.sin(performance.now() / 1000 * TAU * (still.matches ? 2 : 6)) > 0;
      spr(keyOf(th), x, y, g, lit ? white : atlas);
    }
    for (const s of m.shots) { // neon rings, trails too
      const c = s.tank ? COL.rock : COL.drone, r = Math.max(2, s.r * K + .5);
      s.trail.forEach((q, i) => circle(q[0] * K, q[1] * K, Math.max(1, r - 1 - i * .5), c, .35 - i * .08));
      circle(s.x * K, s.y * K, r, c); dot(s.x * K, s.y * K, 1, '#fff', .9);
    }
    for (const b of m.bolts) {
      b.trail.forEach((q, i) => { for (let k = 0; k < 6; k++) dot(q[0] * K + (b.x - q[0]) * K * k / 6, q[1] * K + (b.y - q[1]) * K * k / 6, 1, COL.line, .5 - i * .15); });
      dot(b.x * K - 1, b.y * K - 1, 3, COL.line); dot(b.x * K, b.y * K, 1, '#fff');
    }
    if (m.lesson) guide(t);
  }
  // globe, shield, cannon
  spr(`globe:${Math.floor(t * 5) % 32}`, 88, 88, g, m && m.hurt > 0 && Math.floor(m.hurt * 30) % 2 ? red : atlas);
  const pulse = m ? m.pulse : 0, rb = 11 + Math.floor(pulse * 2), back = face + Math.PI, seg = Math.PI / 5;
  for (const [r, al] of [[rb, .95], [rb + 1, .55]]) {
    const n = r * 12, seen = new Set();
    for (let i = 0; i < n; i++) {
      const a = i * TAU / n, da = wrap(a - back); if (Math.abs(da) > Math.PI / 2) continue;
      const f = ((da + Math.PI) % seg) / seg; if (f < .08 || f > .92) continue;
      const x = Math.round(88 + Math.cos(a) * (r + .5)), y = Math.round(88 + Math.sin(a) * (r + .5)), k = x * 999 + y;
      if (!seen.has(k)) { seen.add(k); dot(x, y, 1, pulse > .5 ? COL.white : COL.sync, al * (.88 + .12 * Math.sin(t * 11 + Math.floor((da + Math.PI) / seg)))); }
    }
  }
  const fx = Math.cos(face), fy = Math.sin(face), r1 = 15 - (m ? m.recoil : 0);
  for (let r = 8; r <= r1; r++) {
    dot(88 + fx * r - fy, 88 + fy * r + fx, 1, COL.holo); dot(88 + fx * r + fy, 88 + fy * r - fx, 1, COL.holoD); dot(88 + fx * r, 88 + fy * r, 1, COL.sync);
  }
  dot(87 + fx * r1, 87 + fy * r1, 2, COL.white);
  if (m) {
    for (const p of m.parts) dot(p.x, p.y, 1, p.c, Math.min(1, p.t / p.t0 * 1.6));
    for (const r of m.rings) { const k = 1 - r.t / r.t0; circle(r.x, r.y, r.a + (r.b - r.a) * k, r.c, 1 - k); }
    for (const k of m.marks) if (m.threats.includes(k.th)) spr('tell', k.th.x * K, k.th.y * K - 15);
    g.font = '10px "Protektor Pixel"'; g.textAlign = 'center';
    for (const p of m.pops) { g.globalAlpha = Math.min(1, p.t * 3); g.fillStyle = '#16131f'; g.fillText(p.s, Math.round(p.x) + 1, Math.round(p.y) + 1); g.fillStyle = p.c; g.fillText(p.s, Math.round(p.x), Math.round(p.y)); g.globalAlpha = 1; }
    if (m.hurt > 0) { g.globalAlpha = m.hurt * (still.matches ? .4 : .9); g.fillStyle = COL.blood; g.fillRect(-9, -9, 194, 194); g.globalAlpha = 1; }
  }
}
function hud() {
  $('#hscore').textContent = Math.floor(m ? m.shown : 0);
  $('#hstreak').textContent = m && m.streak > 1 ? 'Block x' + m.streak : '';
  const c = $('#cells'), hp = m ? Math.max(0, m.hp) : 5;
  if (c.dataset.hp !== '' + hp) { c.dataset.hp = hp; c.innerHTML = [0, 1, 2, 3, 4].map(i => `<i class="${i < hp ? '' : 'off'}"></i>`).join(''); c.setAttribute('aria-label', hp + ' of 5'); }
  $('#hprog').style.width = !m ? 0 : 100 * (m.lesson ? (m.n + m.got / m.goal) / LESSONS.length : Math.min(1, m.t / m.last)) + '%';
}

// ---- orientation: one idea at a time --------------------------------------------------------------
// Each lesson says what to do, sets up a threat, and moves on once you have done it.
let turnAt = 0;
const LESSONS = [
  { say: 'You are the planet. Your cannon points where you face. Turn to the marker.', ok: 'Response confirmed.', goal: 4,
    start() { turnAt = 0; },
    tick() { const a = [0, Math.PI / 2, Math.PI, -Math.PI / 2][turnAt]; if (Math.abs(wrap(face - a)) < .3) { turnAt = (turnAt + 1) % 4; m.got++; sfx('beep', 1 + m.got * .12, -10); } } },
  { say: "The shield covers your back. A boulder is coming. Turn away from it.", ok: 'Shield discipline acceptable.', goal: 3, count: () => m.blocks,
    miss: 'The boulder has to meet your back. Face the marker, away from it.', set: [[['asteroid_slow', 90]], [['asteroid_slow', 180]], [['asteroid_slow', 315]]] },
  { say: 'Drones ignore the shield. Face them and fire.', ok: 'Target neutralized.', goal: 3, count: () => m.kills,
    miss: 'It reached the planet. Turn sooner. Two shots break a drone.', set: [[['drone_basic', 90]], [['drone_basic', 270]], [['drone_basic', 45]]] },
  { say: 'Now both. Shoot the drone, and the boulder behind you meets the shield.', ok: 'Efficient.', goal: 4, count: () => m.kills + m.blocks,
    miss: "Block what you can't shoot. Shoot what you can't block.", set: [[['drone_basic', 90], ['asteroid_slow', 270]], [['drone_basic', 0], ['asteroid_slow', 180]]] },
  { say: 'A charger stops and flashes before it strikes. Three shots, while it waits.', ok: 'Anticipation noted.', goal: 2, count: () => m.kills,
    miss: 'The flash is your warning. Fire before it ends.', set: [[['charger_drone', 0]], [['charger_drone', 90]]] },
  { say: 'A tank fires. When its shot is close, turn your back and catch it on the shield.', ok: 'Orientation complete.', goal: 1, count: () => m.shotsIn,
    miss: 'Face away from the shot. The shield does the rest.', set: [[['drone_tank', 90, { hp: 30, left: 1, steady: true }]]] },
];
function lesson(n) {
  Object.assign(m, { n, got: 0, goal: LESSONS[n].goal, k: 0, wait: .9, base: 0, done: 0, hit0: m.hits });
  LESSONS[n].start?.(); m.base = LESSONS[n].count ? LESSONS[n].count() : 0;
  $('#hname').textContent = `Lesson ${n + 1} of ${LESSONS.length}`; comm(LESSONS[n].say);
}
function lessonTick(dt) {
  const l = LESSONS[m.n];
  if (m.done > 0) { if ((m.done -= dt) <= 0) m.n + 1 < LESSONS.length ? lesson(m.n + 1) : end(true); return; }
  if (l.tick) l.tick(); else m.got = Math.min(m.goal, l.count() - m.base);
  if (m.got >= m.goal) {
    m.done = 1.5; comm(l.ok); sfx('sync', 1, -8);
    for (const th of [...m.threats]) { shatter(keyOf(th), th.x * K, th.y * K); drop(th); } m.shots = [];
    return;
  }
  if (l.set && !m.threats.length && !m.shots.length && (m.wait -= dt) <= 0) {
    if (m.hits > m.hit0) { m.hit0 = m.hits; comm(l.miss); }
    for (const [k, deg, o] of l.set[m.k++ % l.set.length]) spawn(k, deg, o);
    m.wait = .8;
  }
}
function guide(t) { // where to face: a dashed arc and an arrowhead
  if (m.done > 0) return;
  let a = null;
  if (m.n === 0) a = [0, Math.PI / 2, Math.PI, -Math.PI / 2][turnAt];
  else {
    const s = m.n === 5 && m.shots[0], th = m.threats.find(o => !o.rock) || m.threats[0];
    if (s) a = Math.atan2(C - s.y, C - s.x);
    else if (th) a = Math.atan2(th.y - C, th.x - C) + (th.rock ? Math.PI : 0);
  }
  if (a === null) return;
  const on = Math.abs(wrap(face - a)) < .35, c = on ? COL.lemon : COL.white, r = 30 + (still.matches ? 0 : Math.round(Math.sin(t * 6)));
  for (let i = -4; i <= 4; i++) if (i % 2 === 0) dot(88 + Math.cos(a + i * .07) * r, 88 + Math.sin(a + i * .07) * r, 1, c);
  for (let k = 0; k < 5; k++) for (let j = -k; j <= k; j++) dot(88 + Math.cos(a) * (r + 9 - k) - Math.sin(a) * j, 88 + Math.sin(a) * (r + 9 - k) + Math.cos(a) * j, 1, c);
}

// ---- comms, menus, flow -----------------------------------------------------------------------------
let ctimer;
function comm(s) {
  clearInterval(ctimer); const p = $('#comm'), f = $('#commface');
  p.setAttribute('aria-label', s); p.textContent = s; setFace(f, 'instructor');
  if (still.matches) return;
  let n = 0; p.textContent = '';
  ctimer = setInterval(() => { p.textContent = s.slice(0, n += 2); setFace(f, 'instructor', '', (n >> 3) % 2); if (n >= s.length) { clearInterval(ctimer); setFace(f, 'instructor'); } }, 42);
}
const over = $('#over'), arena = $('#arena');
function panel(title, text, ...btns) {
  over.hidden = false;
  const h = document.createElement('h3'), p = document.createElement('p'), r = document.createElement('div');
  h.textContent = title; p.textContent = text; r.className = 'row'; r.style.justifyContent = 'center';
  btns.forEach(([label, fn, main]) => { const b = document.createElement('button'); b.type = 'button'; b.textContent = label; b.className = main ? 'btn main' : ''; b.onclick = fn; r.append(b); });
  over.replaceChildren(h, p, r); return r.firstChild;
}
let current = null;
function go(id, tier = 0) {
  initSound(); sfx('confirm'); current = [id, tier];
  if (id === 'intro') { m = session({ lesson: true }); $('#hproglabel').textContent = 'Lessons'; lesson(0); }
  else {
    const M = MODULES.find(x => x.id === id), events = []; let t = 1.6;
    for (let i = 0; i < M.counts[tier]; i++) {
      const pool = M.pools[tier], kind = id === 'combo' ? pool[i % pool.length] : pick(pool);
      const deg = tier === 0 ? i * 45 % 360 : tier === 1 ? Math.floor(rnd(0, 8)) * 45 : Math.floor(rnd(0, 360));
      events.push({ t, kind, deg, speed: id === 'block' && tier === 2 && i % 5 === 4 ? 360 : 0 });
      if (tier === 2 && id !== 'shoot' && i % 4 === 3) events.push({ t, kind: 'asteroid', deg: (deg + 180) % 360 });
      t += M.gaps[tier] * rnd(.85, 1.15);
    }
    m = session({ events, last: events.at(-1).t });
    $('#hproglabel').textContent = 'Threat waves'; $('#hname').textContent = `${M.name} ${ROMAN[tier]}`; comm('Simulation start. ' + M.say[0]);
  }
  mark(); face = -Math.PI / 2; fireBuf = 0; resume();
  // bring the instructions and the arena into view together
  if ($('.left').getBoundingClientRect().top < 0 || arena.getBoundingClientRect().bottom + $('#fire').offsetHeight > innerHeight) $('.pod').scrollIntoView({ block: 'start', behavior: 'instant' });
  window.setSong?.('academy_battle');
}
function resume() { state = 'run'; over.hidden = true; held.clear(); arena.focus({ preventScroll: true }); last = performance.now(); $('#pause').textContent = 'Pause'; }
function pause() { if (state !== 'run' || m.endT >= 0) return; state = 'pause'; $('#pause').textContent = 'Resume'; panel('Paused', '', ['Resume', resume, true], ['Restart', () => go(...current)]); }
function end(won) {
  m.won = won; m.endT = won ? 1 : 1.2;
  if (!won) { shatter('globe:0', 88, 88); for (const th of [...m.threats]) shatter(keyOf(th), th.x * K, th.y * K); m.threats = []; m.shots = []; sfx('syncdown'); comm('Synchronization lost. Again.'); }
  else if (!m.lesson) { sfx('sync'); comm('Simulation complete.'); }
}
function results() {
  state = 'over'; const [id, tier] = current; let b;
  if (m.won) { done[id + tier] = Math.max(done[id + tier] || 1, m.score); try { localStorage.setItem('pk_training', JSON.stringify(done)); } catch {} }
  if (m.lesson) b = panel('Orientation complete', 'Drills are open. Combined is the closest to a real deployment.', ['Combined I', () => go('combo', 0), true], ['Again', () => go('intro')]);
  else {
    const s = `${m.kills} destroyed, ${m.blocks} blocked, ${m.hits} ${m.hits === 1 ? 'hit' : 'hits'} taken. Best block streak: ${m.best}.`;
    const M = MODULES.find(x => x.id === id), again = ['Again', () => go(id, tier), !m.won || tier === 2];
    b = panel(m.won ? 'Simulation complete' : 'Link lost', s, ...(m.won && tier < 2 ? [[`${M.name} ${ROMAN[tier + 1]}`, () => go(id, tier + 1), true], again] : [again]));
  }
  mark(); if (document.activeElement === arena) b.focus({ preventScroll: true });
}
const mods = $('#modules');
function mark() {
  mods.querySelectorAll('button').forEach(b => { b.classList.toggle('done', !!done[b.dataset.k]); b.setAttribute('aria-pressed', !!current && b.dataset.k === current[0] + current[1]); });
}
{
  const mk = (id, tier, label, aria) => { const b = document.createElement('button'); b.type = 'button'; b.textContent = label; b.dataset.k = id + tier; b.setAttribute('aria-label', aria); b.onclick = () => go(id, tier); return b; };
  const wrapD = (...k) => { const d = document.createElement('div'); d.append(...k); return d; };
  mods.append(wrapD(mk('intro', 0, 'Orientation', 'Start orientation')));
  for (const M of MODULES) { const s = document.createElement('span'); s.textContent = M.name; mods.append(wrapD(s, ...ROMAN.map((r, i) => mk(M.id, i, r, `${M.name}, tier ${i + 1}`)))); }
}

// ---- input ----------------------------------------------------------------------------------------------
const KEYS = { ArrowUp: 'up', ArrowDown: 'down', ArrowLeft: 'left', ArrowRight: 'right', KeyW: 'up', KeyS: 'down', KeyA: 'left', KeyD: 'right' };
arena.addEventListener('keydown', e => {
  if (e.target !== arena || state !== 'run' || e.ctrlKey || e.metaKey || e.altKey) return;
  if (KEYS[e.code]) { held.add(KEYS[e.code]); aim = 'key'; } 
  else if (['KeyZ', 'Enter', 'Space'].includes(e.code)) { if (!e.repeat) pressFire(); }
  else if (e.code === 'Escape') pause(); else return;
  e.preventDefault();
});
addEventListener('keyup', e => held.delete(KEYS[e.code]));
arena.addEventListener('blur', () => pause());
addEventListener('blur', () => pause());
document.addEventListener('visibilitychange', () => document.hidden && pause());
const io = new IntersectionObserver(e => { if (!e[0].isIntersecting) pause(); }); io.observe(arena);
const point = e => { const r = cv.getBoundingClientRect(), x = e.clientX - r.left - r.width / 2, y = e.clientY - r.top - r.height / 2; if (hyp(x, y) > 6) { face = Math.atan2(y, x); aim = e.pointerType === 'mouse' ? 'mouse' : 'touch'; } };
let finger = null;
addEventListener('pointermove', e => { if (state === 'run' && (e.pointerType === 'mouse' || e.pointerId === finger)) point(e); });
arena.addEventListener('pointerdown', e => {
  if (state !== 'run') return;
  e.preventDefault(); arena.focus({ preventScroll: true }); point(e);
  if (e.pointerType === 'mouse') { if (e.button === 0) pressFire(); } else finger = e.pointerId;
});
$('#fire').addEventListener('pointerdown', e => { e.preventDefault(); pressFire(); });
$('#fire').addEventListener('mousedown', e => e.preventDefault()); // keep focus in the arena
$('#fire').addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); pressFire(); } });
$('#pause').addEventListener('mousedown', e => e.preventDefault());
$('#pause').onclick = () => state === 'run' ? pause() : state === 'pause' && resume();
$('#snd').addEventListener('mousedown', e => e.preventDefault());
$('#snd').onclick = () => { sound = !sound; sound0(); };

// ---- threat cards -----------------------------------------------------------------------------------------
$('#threats').append(...CONTENT.threats.map(([k, n, p]) => {
  const d = document.createElement('div'), c = document.createElement('canvas'), t = document.createElement('p'), b = document.createElement('b');
  c.width = c.height = 22; c.dataset.k = k; b.textContent = n; b.style.display = 'block'; t.append(b, p); d.append(c, t); return d;
}));
function drawThreatCards(f = 0) {
  document.querySelectorAll('#threats canvas').forEach(c => {
    const x = c.getContext('2d'); x.clearRect(0, 0, 22, 22);
    spr(c.dataset.k === 'rock' ? `rock:1:${f % 16}` : `${c.dataset.k}:${S.headings / 4}:${f % 2}`, 11, 11, x);
  });
}
let cf = 0; setInterval(() => { if (pixels && !still.matches) drawThreatCards(++cf); }, 220);

// ---- go ------------------------------------------------------------------------------------------------------
let last = 0, seen = false;
const io2 = new IntersectionObserver(e => seen = e[0].isIntersecting); io2.observe(cv);
function loop(ms) {
  requestAnimationFrame(loop);
  const dt = Math.min(.05, (ms - last) / 1000); last = ms;
  if (state === 'run' && dt > 0) step(dt);
  if (seen) { draw(); hud(); }
}
panel('Sim pod ready', 'Six short lessons, about two minutes.', ['Begin orientation', () => go('intro'), true]);
comm('The sim pods are open. Calibration drills. No link, no Protektor. Only the machine. Optional.');
hud(); requestAnimationFrame(loop);
// for tests: read and drive the sim from outside
window.__sim = { get m() { return m; }, get state() { return state; }, go, step, spawn, face: a => { aim = 'mouse'; face = a; }, fire: pressFire };
}
