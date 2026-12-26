// The page around the training room: hero sky, star map, story, files, cast.
{
const $ = (s, r = document) => r.querySelector(s), A = 'assets/';
const still = matchMedia('(prefers-reduced-motion: reduce)');
const el = (tag, props = {}, ...kids) => { const e = Object.assign(document.createElement(tag), props); e.append(...kids); return e; };
const press = (box, btn) => box.querySelectorAll('button').forEach(b => b.setAttribute('aria-pressed', b === btn));

// ---- sprites ------------------------------------------------------------
const MOODS = ['', 'smile', 'sad', 'angry'];
function setFace(i, id, mood = '', col = 0) { // col: 0 mouth shut, 1 open, 2 blinking
  i.style.backgroundImage = `url(${A}faces/${id}.png)`;
  i.style.backgroundPosition = `${col * 50}% ${Math.max(0, MOODS.indexOf(mood)) * 100 / 3}%`;
}
window.setFace = setFace;
let pf = 0;
function spin() {
  if (!still.matches) pf = (pf + 1) % 32;
  document.querySelectorAll('.planet').forEach(p => p.style.backgroundPosition = `${pf % 8 * 100 / 7}% ${(pf >> 3) * 100 / 3}%`);
}
setInterval(spin, 180);

// ---- hero: the game's title screen, as wide as the window ------------------
{
  const cv = $('#sky'), g = cv.getContext('2d'), im = {};
  for (const n of ['space', 'hero_planet', 'hero_clouds', 'bust']) { im[n] = new Image(); im[n].onload = () => draw(performance.now()); im[n].src = `${A}${n}.png`; }
  let W = 0, H = 0, mx = 0, my = 0, seen = true, last = 0;
  const stars = Array.from({ length: 90 }, () => ({ x: Math.random(), y: Math.random(), z: .3 + Math.random() * .7, p: Math.random() * 7 }));
  function size() {
    const r = cv.getBoundingClientRect(), k = r.width > 1500 ? 5 : r.width > 1000 ? 4 : 3;
    W = cv.width = Math.ceil(r.width / k); H = cv.height = Math.ceil(r.height / k);
    draw(performance.now());
  }
  const ok = i => i.complete && i.naturalWidth;
  function ring(cx, cy, t, front) { // eight plates orbiting, as TitleScreen._draw_ring
    const tilt = -.35;
    for (let k = 0; k < 8; k++) for (let s = 0; s < 13; s++) {
      const a = k * Math.PI / 4 + t * .35 - .24 + s * .04;
      if (Math.sin(a) > 0 !== front) continue;
      const x = Math.cos(a) * 66, y = Math.sin(a) * .36 * 66;
      const px = Math.round(cx + x * Math.cos(tilt) - y * Math.sin(tilt)), py = Math.round(cy + x * Math.sin(tilt) + y * Math.cos(tilt));
      g.fillStyle = front ? (s % 12 ? '#7fe4ee' : '#e6e1d3') : '#3d7672';
      g.fillRect(px, py, 1, front ? 3 : 2);
    }
  }
  function draw(ms) {
    if (!W || !ok(im.space)) return;
    const t = still.matches ? 3 : ms / 1000, narrow = W < 240;
    g.imageSmoothingEnabled = false;
    const s = Math.max(1, W / 480, H / 270), sw = 480 * s, sh = 270 * s;
    g.drawImage(im.space, Math.round((W - sw) * (narrow ? .75 : .5) - mx * 2), Math.round((H - sh) / 2 - my * 2), sw, sh);
    for (const q of stars) {
      g.globalAlpha = (.35 + .65 * (.5 + .5 * Math.sin(t * 2 + q.p))) * q.z;
      g.fillStyle = '#e6e1d3'; g.fillRect(Math.round(q.x * W - mx * 4 * q.z), Math.round(q.y * H - my * 4 * q.z), 1, 1);
    }
    g.globalAlpha = 1;
    const cx = Math.round((narrow ? W * .56 : Math.min(W * .76, W / 2 + 92)) - mx * 6), cy = Math.round((narrow ? 72 : H * .43) - my * 6);
    ring(cx, cy, t, false);
    const frame = (i, n) => ok(i) && g.drawImage(i, n % 8 * 104, (n >> 3) * 104, 104, 104, cx - 52, cy - 52, 104, 104);
    frame(im.hero_planet, Math.floor(t * 3) % 32); frame(im.hero_clouds, Math.floor(t * 2) % 48);
    ring(cx, cy, t, true);
    if (!narrow && ok(im.bust)) g.drawImage(im.bust, Math.round(cx + 22 - mx * 10), H - 62 + Math.round(still.matches ? 0 : Math.sin(t * 1.3)));
  }
  addEventListener('resize', size);
  addEventListener('pointermove', e => { if (still.matches) return; mx = e.clientX / innerWidth - .5; my = e.clientY / innerHeight - .5; });
  const io = new IntersectionObserver(e => seen = e[0].isIntersecting); io.observe(cv);
  const loop = ms => { if (seen && !still.matches && ms - last > 40) { last = ms; draw(ms); } requestAnimationFrame(loop); };
  size(); requestAnimationFrame(loop);
}

// ---- star map --------------------------------------------------------------
{
  const map = $('#starmap'), info = $('#world');
  const show = (w, b) => {
    press(map, b);
    $('.planet', info).style.backgroundImage = `url(${A}planets/${w.id}.png)`;
    $('h3', info).textContent = w.name; $('.blurb', info).textContent = w.blurb;
    $('.guard', info).textContent = w.guard || 'It has a guardian too. You meet it in the full game.';
  };
  CONTENT.worlds.forEach((w, i) => {
    const p = el('i', { className: 'planet' }); p.style.backgroundImage = `url(${A}planets/${w.id}.png)`;
    const b = el('button', { type: 'button' }, p);
    b.setAttribute('aria-label', w.name);
    b.style.left = w.x / 3.2 - 2.5 + '%'; b.style.top = (w.y - 5) / 1.5 + '%';
    b.onclick = () => show(w, b);
    map.append(b);
    if (!i) show(w, b);
  });
  spin();
}

// ---- the game's dialog box ---------------------------------------------------
class Dialog {
  constructor(root, next) {
    this.root = root; root.classList.add('dlg');
    this.face = el('i', { className: 'face' }); this.pic = el('div', { className: 'box pic' }, this.face);
    this.who = el('div', { className: 'box bar who' });
    this.p = el('p'); this.p.setAttribute('aria-hidden', 'true');
    this.sr = el('p', { className: 'sr' }); this.sr.setAttribute('aria-live', 'polite');
    this.opts = el('div', { className: 'opts' });
    this.text = el('div', { className: 'box text', tabIndex: 0 }, this.p, this.sr, this.opts);
    this.text.setAttribute('role', 'button'); this.text.setAttribute('aria-label', 'Next line');
    root.append(this.pic, this.who, this.text);
    const go = () => { if (this.asking) return; this.timer ? this.finish() : next(); };
    root.onclick = go;
    this.text.onkeydown = e => { if (e.target === this.text && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); go(); } };
  }
  say(name, face, line, mood = '') {
    clearInterval(this.timer); this.timer = 0; this.asking = false; this.root.classList.remove('asking');
    this.opts.replaceChildren();
    this.pic.hidden = !face; this.who.hidden = !name; this.who.textContent = name;
    this.id = face; this.mood = mood; this.line = line; this.sr.textContent = (name ? name + ': ' : '') + line;
    if (face) setFace(this.face, face, mood);
    if (still.matches) return this.finish();
    let n = 0; const t0 = performance.now();
    this.root.classList.add('typing'); this.p.textContent = '';
    this.timer = setInterval(() => { // 48 characters a second, like the game
      n = Math.floor((performance.now() - t0) * .048);
      this.p.textContent = line.slice(0, n);
      if (face) setFace(this.face, face, mood, (n >> 2) % 2);
      if (n >= line.length) this.finish();
    }, 33);
  }
  finish() {
    clearInterval(this.timer); this.timer = 0; this.root.classList.remove('typing'); this.p.textContent = this.line;
    if (this.id) setFace(this.face, this.id, this.mood);
  }
  ask(q, options, pick) {
    this.say('', '', q); this.finish(); this.asking = true; this.root.classList.add('asking');
    this.opts.append(...options.map((o, i) => el('button', { type: 'button', textContent: o, onclick: e => { e.stopPropagation(); pick(i); this.text.focus({ preventScroll: true }); } })));
  }
}
let look = 0;
const faceId = id => id === 'you' ? 'you' + look : id === 'system' ? '' : id;

// ---- the letter ----------------------------------------------------------------
{
  const img = $('#scene'), pos = $('#storypos');
  let queue, total;
  const box = new Dialog($('#storybox'), next);
  function next() {
    let s = queue.shift();
    if (!s) return begin();
    if (s.scene) { img.src = `${A}${s.scene}.png`; img.alt = s.alt; s = queue.shift(); }
    pos.textContent = queue.length ? 'Click the box to go on.' : 'The demo goes on from here. Click to read it again.';
    if (s.ask) return box.ask(s.ask, s.options.map(o => o[0]), i => { queue.unshift(...s.options[i][1]); next(); });
    box.say(s[0] ? CONTENT.names[s[0]] : '', s[0] && faceId(s[0]), s[1], s[2]);
  }
  function begin() { queue = [...CONTENT.story]; next(); }
  $('#restart').onclick = begin;
  begin();
}

// ---- files ---------------------------------------------------------------------
{
  const list = $('#filelist'), art = $('#file'), pic = $('.exhibit', art);
  const show = (f, b) => {
    press(list, b);
    if (f.person) { const i = el('i', { className: 'person' }); i.style.cssText = `background-image:url(${A}people/${f.person}.png);width:160px;height:160px`; pic.replaceChildren(i); }
    else { const i = el('img', { src: `${A}${f.img}.png`, alt: '' }); i.style.width = f.w * (f.w > 40 ? 4 : 5) + 'px'; pic.replaceChildren(i); }
    $('h4', art).textContent = f.t; $('.where', art).textContent = 'Found: ' + f.where; $('.says', art).textContent = f.p;
  };
  CONTENT.files.forEach((f, i) => {
    const b = el('button', { type: 'button', textContent: f.t }); b.onclick = () => show(f, b);
    list.append(b); if (!i) show(f, b);
  });
}

// ---- cast ------------------------------------------------------------------------
{
  const row = $('#cast'), about = $('.about'), looks = $('#looks');
  let who, n = 0;
  const box = new Dialog($('#castbox'), talk);
  function talk() { const l = who.lines[n++ % who.lines.length]; box.say(who.name, faceId(who.id), l[0], l[1]); }
  function pick(c, b) {
    who = c; n = 0; press(row, b);
    $('h3', about).textContent = c.name; $('p', about).textContent = c.bio;
    looks.replaceChildren(...(c.id !== 'you' ? [] : [0, 1, 2, 3].map(k => {
      const f = el('i', { className: 'face' }); setFace(f, 'you' + k);
      const lb = el('button', { type: 'button' }, f); lb.setAttribute('aria-label', 'Look ' + (k + 1)); lb.setAttribute('aria-pressed', k === look);
      lb.onclick = () => { look = k; press(looks, lb); $('.person', b).style.backgroundImage = `url(${A}people/you${k}.png)`; talk(); };
      return lb;
    })));
    talk();
  }
  function group(g) {
    row.replaceChildren();
    CONTENT.cast[g].forEach((c, i) => {
      const p = el('i', { className: 'person' }); p.style.backgroundImage = `url(${A}people/${faceId(c.id)}.png)`;
      const b = el('button', { type: 'button' }, p, el('span', { textContent: c.name }));
      b.onclick = () => pick(c, b); row.append(b);
      if (!i) pick(c, b);
    });
  }
  const tabs = $('.tabs');
  tabs.querySelectorAll('button').forEach(b => b.onclick = () => { press(tabs, b); group(b.dataset.group); });
  group('academy');
  // breathing, blinking, and marching on the spot for whoever is talking
  let t = 0;
  setInterval(() => {
    if (still.matches) return; t++;
    row.querySelectorAll('button').forEach((b, i) => {
      const f = b.getAttribute('aria-pressed') === 'true' && box.timer ? [0, 3, 0, 4][t % 4] : (t + i * 5) % 23 === 0 ? 2 : (t + i * 3) % 10 < 5 ? 0 : 1;
      b.firstChild.style.backgroundPosition = f * 25 + '% 0';
    });
  }, 160);
}

// ---- music -------------------------------------------------------------------------
{
  const b = $('#music'); let a, on = false, song = 'title';
  const play = () => { a ||= Object.assign(new Audio(), { loop: true, volume: .35 }); a.src = `${A}music/${song}.mp3`; a.play().catch(() => set(false)); };
  const set = v => { on = v; b.textContent = 'Music: ' + (on ? 'on' : 'off'); b.setAttribute('aria-pressed', on); on ? play() : a && a.pause(); };
  b.onclick = () => set(!on);
  window.setSong = s => { if (s !== song) { song = s; if (on) play(); } };
}
}
