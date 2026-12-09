'use strict';
// The progress site's page. Everything is drawn here from bin/dev's
// /api/*; nothing is built ahead. Routes live in the hash:
//
//   #/                  overview: components, SVG tiles, changelog, commits
//   #/changelog         the whole changelog
//   #/view/N?vb=x,y,w,h&off=ID,ID&print=off|overlay|swipe&o=0.5&x=0.5
//                       site.json's SVG N in the viewer; every view
//                       has a link that reopens it as it is
//   #/doc/N?at=ID       site.json's document N, drawn from its markdown
//                       (doc.js), scrolled to heading ID
//   #/link/N            site.json's link N in a frame under the header
//
// The page polls /api/state once a second and redraws only what a
// changed file feeds; the viewer keeps its view and layers across a
// redraw. No framework, no build, no asset from elsewhere.

const $ = id => document.getElementById(id);
const SVGNS = 'http://www.w3.org/2000/svg';
const INK = 'http://www.inkscape.org/namespaces/inkscape';
const POLL = 1000; // ms between looks at /api/state

let SITE = null;  // /api/site
let STATE = {};   // /api/state: file key -> version
let view = null;  // the open Viewer, if any
let ticks = 0;    // polls so far; other servers are probed every fifth

// An element with attributes ('class' is the class name) and children;
// text goes in as text, never as markup.
function el(tag, attrs = {}, ...kids) {
  const node = document.createElement(tag);
  for (const [key, value] of Object.entries(attrs)) {
    if (key === 'class') node.className = value; else node.setAttribute(key, value);
  }
  node.append(...kids.flat().filter(kid => kid !== null && kid !== undefined && kid !== false));
  return node;
}

async function getJSON(url) {
  const res = await fetch(url, { cache: 'no-store' });
  if (!res.ok) throw new Error(`${url}: ${res.status} ${await res.text()}`);
  return res.json();
}

// A line of text with its `code` spans as <code>.
const inline = text => (text || '').split('`').map((part, i) => (i % 2 ? el('code', {}, part) : part));

function route() {
  const [path, query = ''] = location.hash.replace(/^#/, '').split('?');
  const parts = path.split('/').filter(Boolean);
  return { name: parts[0] || 'overview', arg: parts[1], params: new URLSearchParams(query) };
}

// --- header ---

function drawNav() {
  const here = route();
  const link = (href, text, on) => el('a', { href, class: on ? 'here' : '' }, text);
  const links = [
    link('#/', 'Overview', here.name === 'overview'),
    link('#/changelog', 'Changelog', here.name === 'changelog'),
    ...SITE.svgs.map((svg, i) => link(`#/view/${i}`, svg.name, here.name === 'view' && Number(here.arg) === i)),
    ...SITE.docs.map((doc, i) => link(`#/doc/${i}`, doc.name, here.name === 'doc' && Number(here.arg) === i)),
    ...SITE.links.map((l, i) => {
      const a = link(`#/link/${i}`, l.name, here.name === 'link' && Number(here.arg) === i);
      if (l.url) a.dataset.url = l.url;
      return a;
    }),
  ];
  $('nav').replaceChildren(...links);
  probeLinks();
}

// Whether something answers at a URL (an opaque reply is an answer).
const answers = url => fetch(url, { mode: 'no-cors', cache: 'no-store' }).then(() => true, () => false);

// Marks each link to another server as down when nothing answers.
function probeLinks() {
  for (const a of document.querySelectorAll('nav a[data-url]')) {
    answers(a.dataset.url).then(up => a.classList.toggle('down', !up));
  }
}

// A link from site.json in a frame under the site's header: a file
// under a root, or another local server's page. When that server is
// not running, how to start it, until it answers.
function drawLink(index) {
  const l = SITE.links[Number(index)];
  if (!l) throw new Error(`no link ${index} in site.json`);
  const src = l.url || `/files/${l.path}`;
  const box = el('div', { class: 'framebox' });
  const frame = () => box.replaceChildren(el('iframe', { src, title: l.name }));
  if (!l.url) { frame(); return box; }
  const wait = async () => {
    if (!box.isConnected && box.dataset.shown) return;
    box.dataset.shown = '1';
    if (await answers(l.url)) { frame(); probeLinks(); return; }
    box.replaceChildren(el('div', { class: 'page' }, el('h2', {}, `${l.name} is not running`),
      el('p', {}, `Nothing answers at ${l.url}.`, l.start ? [' Start it: ', inline(l.start)] : null),
      el('p', { class: 'meta' }, 'This page opens it as soon as it answers.')));
    setTimeout(wait, 2000);
  };
  wait();
  return box;
}

async function drawStamp() {
  const git = await getJSON('/api/git');
  const dirty = git.dirty ? `, ${git.dirty} uncommitted` : '';
  $('stamp').textContent = `${git.commit || 'no commits'}${dirty} · ${new Date().toLocaleTimeString()}`;
  $('stamp').className = '';
}

// --- overview ---

function statusBar(items) {
  const counts = SITE.statuses.map(s => [s, items.filter(item => item.status === s).length]).filter(([, n]) => n);
  return [
    el('div', { class: 'bar' }, counts.map(([s, n]) => el('span', { class: `seg ${s}`, style: `flex: ${n}`, title: `${n} ${s}` }))),
    el('p', { class: 'counts' }, counts.map(([s, n]) => `${n} ${s}`).join(' · ')),
  ];
}

// An item's name, linked to its evidence: the viewer when the file is
// one of site.json's SVGs, the file itself otherwise.
function itemName(item) {
  const name = el('strong', {}, item.name);
  if (!item.evidence) return name;
  const file = item.evidence.split('#')[0];
  const svg = SITE.svgs.findIndex(s => s.path === file);
  const doc = SITE.docs.findIndex(d => d.path === file);
  const href = svg >= 0 ? `#/view/${svg}` : doc >= 0 ? `#/doc/${doc}` : `/files/${file}`;
  return el('a', { href }, name);
}

function componentCard(component) {
  const items = component.items || [];
  return el('article', { class: 'card', id: `c-${component.id}` },
    el('h2', {}, component.name),
    items.length ? statusBar(items) : el('p', { class: 'meta' }, 'Not started.'),
    component.note && el('p', { class: 'meta' }, inline(component.note)),
    el('ul', {}, items.map(item => el('li', {},
      el('span', { class: `status ${item.status}` }, item.status), ' ', itemName(item), ' ', inline(item.note)))));
}

function gallery() {
  return el('section', { class: 'gallery' }, SITE.svgs.map((svg, i) =>
    el('a', { class: 'tile', href: `#/view/${i}` },
      el('img', { src: `/files/${svg.path}?v=${encodeURIComponent(STATE[`svg${i}`] || '')}`, alt: svg.name, loading: 'lazy' }),
      el('span', {}, svg.name))));
}

function changelogList(entries) {
  return el('ul', {}, entries.map(entry => el('li', {},
    entry.date && el('span', { class: 'date' }, entry.date),
    entry.section && !entry.date && el('span', { class: 'section' }, `${entry.section}: `),
    inline(entry.text))));
}

async function drawOverview() {
  const [progress, changelog, git] = await Promise.all([getJSON('/api/progress'), getJSON('/api/changelog'), getJSON('/api/git')]);
  return el('div', { class: 'page' },
    SITE.svgs.length > 0 && gallery(),
    el('section', { class: 'cards' }, progress.components.map(componentCard)),
    (progress.later || []).length > 0 && el('p', { class: 'meta' }, `Later: ${progress.later.join('; ')}.`),
    el('div', { class: 'columns' },
      el('section', { class: 'log' }, el('h2', {}, 'Changelog'), changelogList(changelog.slice(0, 6)),
        changelog.length > 6 && el('a', { href: '#/changelog' }, `All ${changelog.length} entries`)),
      el('section', {}, el('h2', {}, 'Recent commits'), el('pre', {}, git.log.join('\n')))));
}

async function drawChangelog() {
  const changelog = await getJSON('/api/changelog');
  return el('div', { class: 'page log' }, el('h2', {}, 'Changelog'), changelogList(changelog));
}

// --- the viewer ---

// One of site.json's SVGs, drawn inline so its layers, ids and data
// stay in the page. Zoom and pan change the viewBox, so lines stay
// sharp; during a gesture the drawn picture is only moved by a CSS
// transform, and the viewBox is set when the gesture rests. The
// print, when site.json gives one, sits under the SVG in its own SVG
// with the same viewBox, placed in the SVG's user units.
class Viewer {
  constructor(index, params) {
    this.index = Number(index);
    this.spec = SITE.svgs[this.index];
    if (!this.spec) throw new Error(`no SVG ${index} in site.json`);
    this.t = { x: 0, y: 0, k: 1 }; // the gesture's transform, screen px
    this.mode = this.spec.print ? params.get('print') || 'off' : 'off';
    this.opacity = Number(params.get('o') || 0.6);
    this.split = Number(params.get('x') || 0.5);
    const off = params.has('off') ? params.get('off').split(',') : JSON.parse(localStorage.getItem(this.key()) || '[]');
    this.hidden = new Set(off.filter(Boolean));
    this.asked = params.get('vb');
    this.holder = el('div', { class: 'holder' });
    this.divider = el('div', { class: 'divider' });
    this.readout = el('div', { class: 'readout' });
    this.stage = el('div', { class: 'stage' }, this.holder, this.divider, this.readout);
    this.panel = el('aside', { class: 'panel' });
    this.root = el('div', { class: 'viewer' }, this.panel, this.stage);
    this.wire();
  }

  key() { return `progress-site:off:${this.spec.path}`; }

  // Fetches the SVG (again, after a change), keeping the view.
  async load() {
    const res = await fetch(`/files/${this.spec.path}`, { cache: 'no-store' });
    if (!res.ok) throw new Error(`${this.spec.path}: ${res.status} ${await res.text()}`);
    const doc = new DOMParser().parseFromString(await res.text(), 'image/svg+xml');
    const svg = document.importNode(doc.documentElement, true);
    const first = !this.svg;
    if (first) this.full = viewBoxOf(svg);
    svg.removeAttribute('width');
    svg.removeAttribute('height');
    svg.setAttribute('preserveAspectRatio', 'none'); // the viewBox always has the stage's aspect
    this.svg = svg;
    this.holder.replaceChildren(svg);
    if (first) {
      this.addPrint();
      this.vb = this.fit(this.asked ? fromList(this.asked) : this.full);
    }
    this.layers(svg, true).forEach(g => { if (!g.id) g.id = `layer-${slug(layerName(g))}`; });
    this.applyLayers();
    this.drawPanel();
    this.applyMode();
    this.setViewBox();
  }

  addPrint() {
    const print = this.spec.print;
    if (!print) return;
    this.printSvg = document.createElementNS(SVGNS, 'svg');
    this.printSvg.setAttribute('preserveAspectRatio', 'none');
    const image = document.createElementNS(SVGNS, 'image');
    for (const key of ['x', 'y', 'width', 'height']) image.setAttribute(key, print[key]);
    image.setAttribute('href', `/files/${print.path}`);
    this.printSvg.append(image);
    this.stage.prepend(this.printSvg);
  }

  // The whole of a box, centered, at the stage's aspect.
  fit(box) {
    const aspect = this.stage.clientWidth / this.stage.clientHeight;
    if (box.w / box.h > aspect) return { x: box.x, y: box.y - ((box.w / aspect) - box.h) / 2, w: box.w, h: box.w / aspect };
    return { x: box.x - ((box.h * aspect) - box.w) / 2, y: box.y, w: box.h * aspect, h: box.h };
  }

  // After the window changes size: the same center and width.
  resize() {
    if (!this.vb) return;
    const h = this.vb.w * this.stage.clientHeight / this.stage.clientWidth;
    this.vb = { x: this.vb.x, y: this.vb.y + (this.vb.h - h) / 2, w: this.vb.w, h };
    this.setViewBox();
  }

  setViewBox() {
    const box = [this.vb.x, this.vb.y, this.vb.w, this.vb.h].join(' ');
    this.svg.setAttribute('viewBox', box);
    if (this.printSvg) this.printSvg.setAttribute('viewBox', box);
  }

  // --- gestures ---

  wire() {
    this.stage.addEventListener('wheel', e => {
      e.preventDefault();
      const p = this.local(e);
      const f = Math.exp(-e.deltaY * 0.002);
      this.t = { x: p.x - f * (p.x - this.t.x), y: p.y - f * (p.y - this.t.y), k: this.t.k * f };
      this.gesture();
    }, { passive: false });
    this.stage.addEventListener('pointerdown', e => {
      if (e.button !== 0 || e.target === this.divider) return;
      this.stage.setPointerCapture(e.pointerId);
      this.drag = { x: e.clientX, y: e.clientY };
    });
    this.stage.addEventListener('pointermove', e => {
      if (!this.drag) { this.inspect(e); return; }
      this.t = { x: this.t.x + e.clientX - this.drag.x, y: this.t.y + e.clientY - this.drag.y, k: this.t.k };
      this.drag = { x: e.clientX, y: e.clientY };
      this.gesture();
    });
    const end = () => { if (this.drag) { this.drag = null; this.commit(); } };
    this.stage.addEventListener('pointerup', end);
    this.stage.addEventListener('pointercancel', end);
    this.stage.addEventListener('pointerleave', () => { this.readout.textContent = ''; });
    this.wireDivider();
  }

  wireDivider() {
    this.divider.addEventListener('pointerdown', e => {
      e.stopPropagation();
      this.divider.setPointerCapture(e.pointerId);
      this.splitting = true;
    });
    this.divider.addEventListener('pointermove', e => {
      if (!this.splitting) return;
      this.split = Math.min(1, Math.max(0, this.local(e).x / this.stage.clientWidth));
      this.applyMode();
    });
    this.divider.addEventListener('pointerup', () => { this.splitting = false; this.writeHash(); });
  }

  local(e) {
    const rect = this.stage.getBoundingClientRect();
    return { x: e.clientX - rect.left, y: e.clientY - rect.top };
  }

  gesture() {
    const transform = `translate(${this.t.x}px, ${this.t.y}px) scale(${this.t.k})`;
    this.svg.style.transform = transform;
    if (this.printSvg) this.printSvg.style.transform = transform;
    clearTimeout(this.timer);
    this.timer = setTimeout(() => this.commit(), 160);
  }

  // The gesture's transform folded into the viewBox.
  commit() {
    clearTimeout(this.timer);
    const { x, y, k } = this.t;
    if (x === 0 && y === 0 && k === 1) return;
    const s = this.stage.clientWidth / this.vb.w; // screen px per user unit
    this.vb = { x: this.vb.x - x / k / s, y: this.vb.y - y / k / s, w: this.vb.w / k, h: this.vb.h / k };
    this.t = { x: 0, y: 0, k: 1 };
    this.svg.style.transform = '';
    if (this.printSvg) this.printSvg.style.transform = '';
    this.setViewBox();
    this.writeHash();
  }

  // What is under the pointer: the nearest element with an id, its
  // class and data-*, and the point in the SVG's user units.
  inspect(e) {
    const target = e.target.closest && e.target.closest('[id]');
    const p = this.local(e);
    const s = this.stage.clientWidth / this.vb.w;
    const lines = [`(${(this.vb.x + p.x / s).toFixed(1)}, ${(this.vb.y + p.y / s).toFixed(1)})`];
    if (target && this.svg.contains(target)) {
      lines.push(`<${target.tagName}> #${target.id}`);
      if (target.getAttribute('class')) lines.push(`class: ${target.getAttribute('class')}`);
      for (const attr of target.attributes) if (attr.name.startsWith('data-')) lines.push(`${attr.name}: ${attr.value}`);
    }
    this.readout.textContent = lines.join('\n');
  }

  // --- layers ---

  layers(parent, deep = false) {
    const direct = [...parent.children].filter(g => g.tagName === 'g' && g.getAttributeNS(INK, 'groupmode') === 'layer');
    return deep ? direct.flatMap(g => [g, ...this.layers(g, true)]) : direct;
  }

  applyLayers() {
    for (const g of this.layers(this.svg, true)) g.style.display = this.hidden.has(g.id) ? 'none' : '';
  }

  // Top layer first, as Inkscape lists them; Alt-click shows one alone.
  layerList(parent) {
    const groups = this.layers(parent).reverse();
    if (!groups.length) return null;
    return el('ul', {}, groups.map(g => {
      const box = el('input', { type: 'checkbox' });
      box.checked = !this.hidden.has(g.id);
      box.addEventListener('change', () => this.toggle(g, box.checked));
      const label = el('label', { title: g.id }, box, ' ', layerName(g));
      label.addEventListener('click', e => { if (e.altKey) { e.preventDefault(); this.solo(g); } });
      return el('li', {}, label, this.layerList(g));
    }));
  }

  toggle(g, shown) {
    if (shown) this.hidden.delete(g.id); else this.hidden.add(g.id);
    this.layersChanged();
  }

  // The layer alone (with its ancestors and sublayers), or every layer
  // again when it is already alone.
  solo(g) {
    const all = this.layers(this.svg, true);
    const keep = new Set([g, ...this.layers(g, true)]);
    for (let up = g.parentNode; up && up !== this.svg; up = up.parentNode) keep.add(up);
    const alone = all.every(layer => keep.has(layer) !== this.hidden.has(layer.id));
    this.hidden = new Set(alone ? [] : all.filter(layer => !keep.has(layer)).map(layer => layer.id));
    this.layersChanged();
    this.drawPanel();
  }

  layersChanged() {
    localStorage.setItem(this.key(), JSON.stringify([...this.hidden]));
    this.applyLayers();
    this.writeHash();
  }

  // --- the print ---

  applyMode() {
    const swipe = this.mode === 'swipe';
    if (this.printSvg) this.printSvg.style.display = this.mode === 'off' ? 'none' : '';
    this.holder.style.opacity = this.mode === 'overlay' ? this.opacity : 1;
    this.holder.style.clipPath = swipe ? `inset(0 0 0 ${this.split * 100}%)` : '';
    this.divider.style.display = swipe ? '' : 'none';
    this.divider.style.left = `${this.split * 100}%`;
  }

  printControls() {
    if (!this.spec.print) return null;
    const select = el('select', {}, ['off', 'overlay', 'swipe'].map(m => el('option', { value: m }, `Print: ${m}`)));
    select.value = this.mode;
    const slider = el('input', { type: 'range', min: '0', max: '1', step: '0.05', title: 'SVG opacity' });
    slider.value = this.opacity;
    slider.hidden = this.mode !== 'overlay';
    select.addEventListener('change', () => {
      this.mode = select.value;
      slider.hidden = this.mode !== 'overlay';
      this.applyMode();
      this.writeHash();
    });
    slider.addEventListener('input', () => { this.opacity = Number(slider.value); this.applyMode(); });
    slider.addEventListener('change', () => this.writeHash());
    return el('div', { class: 'row' }, select, slider);
  }

  drawPanel() {
    const fit = el('button', { type: 'button' }, 'Whole');
    fit.addEventListener('click', () => { this.vb = this.fit(this.full); this.setViewBox(); this.writeHash(); });
    const copy = el('button', { type: 'button', title: 'Copy a link to this view' }, 'Copy link');
    copy.addEventListener('click', () => navigator.clipboard.writeText(location.href));
    this.panel.replaceChildren(
      el('h2', {}, this.spec.name),
      el('p', { class: 'meta' }, el('code', {}, this.spec.path)),
      el('div', { class: 'row' }, fit, copy),
      this.printControls(),
      el('h2', {}, 'Layers'),
      this.layerList(this.svg) || el('p', { class: 'meta' }, 'No Inkscape layers.'),
      el('p', { class: 'hint' }, 'Wheel zooms, drag pans. Alt-click a layer to show it alone; again to show all. ' +
        'Hover for an element\'s id and data. The address bar always reopens this view.'));
  }

  writeHash() {
    const params = new URLSearchParams();
    params.set('vb', [this.vb.x, this.vb.y, this.vb.w, this.vb.h].map(n => n.toFixed(1)).join(','));
    if (this.hidden.size) params.set('off', [...this.hidden].join(','));
    if (this.mode !== 'off') params.set('print', this.mode);
    if (this.mode === 'overlay') params.set('o', String(this.opacity));
    if (this.mode === 'swipe') params.set('x', this.split.toFixed(3));
    history.replaceState(null, '', `#/view/${this.index}?${params}`);
  }
}

function viewBoxOf(svg) {
  const box = svg.getAttribute('viewBox');
  if (box) return fromList(box);
  return { x: 0, y: 0, w: parseFloat(svg.getAttribute('width')) || 1000, h: parseFloat(svg.getAttribute('height')) || 1000 };
}

function fromList(text) {
  const [x, y, w, h] = text.split(/[\s,]+/).map(Number);
  return { x, y, w, h };
}

const layerName = g => g.getAttributeNS(INK, 'label') || g.id || 'layer';
const slug = text => text.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');

// --- drawing and following changes ---

async function show() {
  drawNav();
  const here = route();
  view = null;
  try {
    if (here.name === 'view') {
      view = new Viewer(here.arg, here.params);
      $('main').replaceChildren(view.root);
      await view.load();
      return;
    }
    if (here.name === 'doc') {
      const doc = await drawDoc(here.arg, here.params);
      $('main').replaceChildren(doc);
      doc.arrive();
      return;
    }
    if (here.name === 'link') { $('main').replaceChildren(drawLink(here.arg)); return; }
    $('main').replaceChildren(await (here.name === 'changelog' ? drawChangelog() : drawOverview()));
  } catch (err) {
    $('main').replaceChildren(el('pre', { class: 'error' }, String(err.message || err)));
  }
}

// What a change to each file redraws.
async function follow(changed) {
  if (changed.includes('site')) { location.reload(); return; }
  if (changed.some(key => key === 'commits' || key === 'index')) await drawStamp();
  const here = route();
  if (here.name === 'view') {
    if (view && changed.includes(`svg${view.index}`)) await view.load();
  } else if (here.name === 'link') {
    // another page in a frame: nothing here to redraw
  } else if (here.name === 'doc') {
    if (changed.includes(`doc${here.arg}`)) {
      const top = document.querySelector('.docscroll')?.scrollTop;
      const doc = await drawDoc(here.arg, new URLSearchParams());
      $('main').replaceChildren(doc);
      document.querySelector('.docscroll').scrollTop = top;
    }
  } else if (here.name === 'changelog') {
    if (changed.includes('changelog')) await show();
  } else {
    const top = $('main').scrollTop;
    await show();
    $('main').scrollTop = top;
  }
}

async function poll() {
  try {
    const state = await getJSON('/api/state');
    const changed = Object.keys(state).filter(key => state[key] !== STATE[key]);
    STATE = state;
    if (changed.length) await follow(changed);
    if ($('stamp').className === 'lost') await drawStamp();
    if (++ticks % 5 === 0) probeLinks();
  } catch {
    $('stamp').textContent = 'bin/dev is not answering';
    $('stamp').className = 'lost';
  }
  setTimeout(poll, POLL);
}

(async () => {
  SITE = await getJSON('/api/site');
  document.title = SITE.title;
  $('title').textContent = SITE.title;
  STATE = await getJSON('/api/state');
  await drawStamp();
  await show();
  window.addEventListener('hashchange', show);
  window.addEventListener('resize', () => view && view.resize());
  setTimeout(poll, POLL);
})();
