'use strict';
// Markdown documents drawn in the site. The markdown file is the
// canonical text; this is one rendering of it (LaTeX can be another).
//
// Blocks: # headings, paragraphs, - * + and 1. lists (nested by
// indent), ``` fences, > quotes, | tables, --- rules.
// Inline: `code`, $math$, **strong**, *em*, _em_, [text](url), <url>.
// Math is TeX, drawn by the vendored KaTeX: $...$ inline; a $$ ... $$
// block or a ```math fence for display.
// Pseudocode is a ```algorithm fence:
//
//   ```algorithm
//   Refit without outliers                     <- caption (first line)
//   Input: points $P$, hex width $W$           <- Input/Output/Require/Ensure/Given: header lines
//   K ← P
//   repeat 3 times
//     H ← FitHomography(K)   // a comment      <- two spaces of indent per level
//   return H, K
//   ```
//
// Lines are numbered; keywords are set bold, one-letter variables
// italic, CamelCase procedure names in small caps; // and ▷ start a
// comment.

const LIST = /^(\s*)([-*+]|\d+[.)])\s+/;
const FENCE = /^(`{3,}|~{3,})\s*([\w-]*)/;
const KEYWORDS = new Set(['for', 'each', 'in', 'to', 'downto', 'by', 'do', 'while', 'if', 'then', 'else', 'elif',
  'end', 'return', 'function', 'procedure', 'repeat', 'until', 'times', 'break', 'continue', 'and', 'or', 'not',
  'let', 'yield', 'with', 'from', 'of', 'all', 'is']);
const IO = /^(Input|Output|Require|Ensure|Given|Returns?):\s*/;

const indentOf = line => line.match(/^\s*/)[0].length;

function katexInto(node, tex, displayMode) {
  if (window.katex) {
    window.katex.render(tex, node, { displayMode, throwOnError: false, output: 'htmlAndMathml' });
  } else {
    node.textContent = displayMode ? `$$${tex}$$` : `$${tex}$`;
  }
  return node;
}

class Markdown {
  // base: the document's path, for its relative links; index: its
  // place in site.json's docs, for links within it.
  constructor(text, base, index) {
    // HTML comments (a transcription's page marks) are not shown.
    this.lines = text.replace(/\r/g, '').replace(/<!--[\s\S]*?-->\n?/g, '').split('\n');
    this.base = base;
    this.index = index;
    this.toc = [];
    this.ids = new Set();
  }

  render() { return this.blocks(this.lines); }

  startsBlock(lines, i) {
    const line = lines[i];
    return FENCE.test(line) || /^#{1,6}\s/.test(line) || /^\s*\$\$/.test(line) || /^>/.test(line) ||
      LIST.test(line) || /^(-{3,}|\*{3,}|_{3,})\s*$/.test(line) || this.tableStarts(lines, i);
  }

  tableStarts(lines, i) {
    return /^\s*\|/.test(lines[i]) && i + 1 < lines.length && /^\s*\|?\s*:?-{3,}/.test(lines[i + 1]);
  }

  blocks(lines) {
    const out = [];
    let i = 0;
    while (i < lines.length) {
      if (!lines[i].trim()) { i++; continue; }
      const [node, next] = this.block(lines, i);
      out.push(node);
      i = Math.max(next, i + 1);
    }
    return out;
  }

  // One block from line i: [node, the line after it].
  block(lines, i) {
    const line = lines[i];
    let m;
    if ((m = line.match(FENCE))) return this.fence(lines, i, m[1], m[2]);
    if (/^\s*\$\$/.test(line)) return this.displayMath(lines, i);
    if ((m = line.match(/^(#{1,6})\s+(.*?)\s*#*\s*$/))) return [this.heading(m[1].length, m[2]), i + 1];
    if (/^(-{3,}|\*{3,}|_{3,})\s*$/.test(line)) return [el('hr'), i + 1];
    if (this.tableStarts(lines, i)) return this.table(lines, i);
    if (/^>/.test(line)) return this.quote(lines, i);
    if (LIST.test(line)) return this.list(lines, i);
    const para = [];
    while (i < lines.length && lines[i].trim() && (para.length === 0 || !this.startsBlock(lines, i))) para.push(lines[i++].trim());
    return [el('p', {}, this.inline(para.join('\n'))), i];
  }

  fence(lines, i, mark, lang) {
    const body = [];
    let j = i + 1;
    while (j < lines.length && !lines[j].trim().startsWith(mark)) body.push(lines[j++]);
    const text = body.join('\n');
    if (lang === 'math') return [katexInto(el('div', { class: 'math' }), text, true), j + 1];
    if (lang === 'algorithm' || lang === 'pseudocode') return [this.algorithm(body), j + 1];
    return [el('pre', {}, el('code', lang ? { class: `language-${lang}` } : {}, text)), j + 1];
  }

  displayMath(lines, i) {
    const first = lines[i].trim();
    const one = first.match(/^\$\$(.+)\$\$$/);
    if (one) return [katexInto(el('div', { class: 'math' }), one[1], true), i + 1];
    const body = [first.slice(2)];
    let j = i + 1;
    while (j < lines.length && !lines[j].includes('$$')) body.push(lines[j++]);
    if (j < lines.length) body.push(lines[j].slice(0, lines[j].indexOf('$$')));
    return [katexInto(el('div', { class: 'math' }), body.join('\n'), true), j + 1];
  }

  heading(level, text) {
    let id = `h-${slug(text)}`;
    for (let n = 2; this.ids.has(id); n++) id = `h-${slug(text)}-${n}`;
    this.ids.add(id);
    if (level === 2 || level === 3) this.toc.push({ level, id, text: text.replace(/[*`$]/g, '') });
    return el(`h${level}`, { id }, this.inline(text));
  }

  table(lines, i) {
    const cells = line => line.trim().replace(/^\|/, '').replace(/\|$/, '').split('|').map(c => c.trim());
    const aligns = cells(lines[i + 1]).map(c => (c.endsWith(':') ? (c.startsWith(':') ? 'center' : 'right') : ''));
    const cell = (tag, text, k) => el(tag, aligns[k] ? { style: `text-align: ${aligns[k]}` } : {}, this.inline(text));
    const head = el('tr', {}, cells(lines[i]).map((c, k) => cell('th', c, k)));
    const rows = [];
    let j = i + 2;
    while (j < lines.length && /^\s*\|/.test(lines[j])) rows.push(el('tr', {}, cells(lines[j++]).map((c, k) => cell('td', c, k))));
    return [el('div', { class: 'table' }, el('table', {}, el('thead', {}, head), el('tbody', {}, rows))), j];
  }

  quote(lines, i) {
    const body = [];
    let j = i;
    while (j < lines.length && /^>/.test(lines[j])) body.push(lines[j++].replace(/^>\s?/, ''));
    return [el('blockquote', {}, this.blocks(body)), j];
  }

  list(lines, start) {
    const first = lines[start].match(LIST);
    const indent = first[1].length;
    const ordered = /\d/.test(first[2]);
    const sameList = m => m && m[1].length === indent && /\d/.test(m[2]) === ordered;
    const items = [];
    let loose = false;
    let i = start;
    while (i < lines.length && sameList(lines[i].match(LIST))) {
      const [body, next, gap] = this.item(lines, i);
      items.push(body);
      loose = loose || gap;
      i = next;
      let j = i;
      while (j < lines.length && !lines[j].trim()) j++;
      if (j > i && j < lines.length && sameList(lines[j].match(LIST))) { loose = true; i = j; }
    }
    const attrs = ordered && parseInt(first[2], 10) !== 1 ? { start: String(parseInt(first[2], 10)) } : {};
    return [el(ordered ? 'ol' : 'ul', attrs, items.map(body => el('li', {}, this.itemBlocks(body, loose)))), i];
  }

  // An item's lines, dedented to its content column: [lines, next, had a blank inside].
  item(lines, i) {
    const marker = lines[i].match(LIST);
    const width = marker[0].length;
    const indent = marker[1].length;
    const body = [lines[i].slice(width)];
    let gap = false;
    let j = i + 1;
    while (j < lines.length) {
      const line = lines[j];
      if (!line.trim()) {
        let k = j;
        while (k < lines.length && !lines[k].trim()) k++;
        if (k >= lines.length || indentOf(lines[k]) < width) break;
        for (; j < k; j++) body.push('');
        gap = true;
        continue;
      }
      const ind = indentOf(line);
      if (ind >= width) body.push(line.slice(width));
      else if (LIST.test(line) && ind <= indent) break;
      else if (LIST.test(line)) body.push(line.slice(ind));
      else if (this.startsBlock(lines, j)) break;
      else body.push(line.trim()); // a lazy continuation of the item's paragraph
      j++;
    }
    return [body, j, gap];
  }

  // A tight item's paragraphs lose their <p>.
  itemBlocks(body, loose) {
    const nodes = this.blocks(body);
    return loose ? nodes : nodes.flatMap(node => (node.tagName === 'P' ? [...node.childNodes] : [node]));
  }

  algorithm(body) {
    const lines = body.filter(line => line.trim());
    const box = el('figure', { class: 'algorithm' });
    if (lines.length && !IO.test(lines[0].trim())) box.append(el('figcaption', {}, this.inline(lines.shift().trim())));
    const head = [];
    while (lines.length && IO.test(lines[0].trim())) {
      const line = lines.shift().trim();
      const label = line.match(IO)[0];
      head.push(el('div', { class: 'io' }, el('b', {}, label.trim()), ' ', this.inline(line.slice(label.length))));
    }
    const steps = lines.map(line => {
      const level = Math.floor(indentOf(line) / 2);
      const [code, comment] = line.trim().split(/\s*(?:\/\/|▷)\s*/, 2);
      return el('li', { style: `--level: ${level}` }, this.inline(code, { pseudo: true }),
        comment !== undefined && el('span', { class: 'comment' }, '▷ ', this.inline(comment)));
    });
    box.append(...head, el('ol', {}, steps));
    return box;
  }

  // Inline markdown as nodes. pseudo: keywords bold and CamelCase
  // names in small caps, in the text between code and math.
  inline(text, opts = {}) {
    const out = [];
    const re = /(`+)([\s\S]*?[^`])\1(?!`)|\$(?=\S)((?:\\\$|[^$])*?\S)\$(?!\d)|<(https?:\/\/[^>\s]+)>|\[([^\]]+)\]\(([^)\s]+)\)|\*\*(?=\S)([\s\S]*?\S)\*\*|(?<![\w*])\*(?=\S)([\s\S]*?\S)\*(?![\w*])|(?<![\w\\])_(?=\S)([\s\S]*?\S)_(?!\w)/g;
    let last = 0;
    for (const m of text.matchAll(re)) {
      if (m.index > last) out.push(...this.text(text.slice(last, m.index), opts));
      if (m[2] !== undefined) out.push(el('code', {}, m[2].replace(/^ (.*) $/, '$1')));
      else if (m[3] !== undefined) out.push(katexInto(el('span', { class: 'math' }), m[3], false));
      else if (m[4] !== undefined) out.push(el('a', { href: m[4] }, m[4]));
      else if (m[5] !== undefined) out.push(el('a', { href: this.href(m[6]) }, this.inline(m[5], opts)));
      else if (m[7] !== undefined) out.push(el('strong', {}, this.inline(m[7], opts)));
      else out.push(el('em', {}, this.inline(m[8] ?? m[9], opts)));
      last = m.index + m[0].length;
    }
    if (last < text.length) out.push(...this.text(text.slice(last), opts));
    return out;
  }

  text(chunk, opts) {
    const plain = chunk.replace(/\n/g, ' ');
    if (!opts.pseudo) return [plain];
    return plain.split(/\b([A-Za-z][A-Za-z0-9]*)\b/).map((part, k) => {
      if (k % 2 === 0) return part;
      if (KEYWORDS.has(part)) return el('b', { class: 'kw' }, part);
      if (part.length === 1) return el('var', {}, part);
      if (/^[A-Z][a-z0-9]+(?:[A-Z][a-z0-9]*)+$/.test(part)) return el('span', { class: 'fn' }, part);
      return part;
    });
  }

  // A link from the document: the web as is; a heading of this
  // document, another listed document, or a served file, in the site.
  href(target) {
    if (/^[a-z]+:/i.test(target)) return target;
    if (target.startsWith('#')) return `#/doc/${this.index}?at=h-${slug(target.slice(1))}`;
    const [file, anchor] = target.split('#');
    const parts = this.base.split('/').slice(0, -1);
    for (const part of file.split('/')) {
      if (part === '..') parts.pop(); else if (part && part !== '.') parts.push(part);
    }
    const path = parts.join('/');
    const doc = SITE.docs.findIndex(d => d.path === path);
    if (doc >= 0) return `#/doc/${doc}${anchor ? `?at=h-${slug(anchor)}` : ''}`;
    return `/files/${path}`;
  }
}

// A document view: its contents beside it, links within it kept in
// the page.
async function drawDoc(index, params) {
  const spec = SITE.docs[Number(index)];
  if (!spec) throw new Error(`no document ${index} in site.json`);
  const res = await fetch(`/files/${spec.path}`, { cache: 'no-store' });
  if (!res.ok) throw new Error(`${spec.path}: ${res.status} ${await res.text()}`);
  const md = new Markdown(await res.text(), spec.path, Number(index));
  const article = el('article', { class: 'doc' }, md.render());
  const toc = el('nav', { class: 'toc' }, el('p', { class: 'meta' }, el('code', {}, spec.path)),
    el('ul', {}, md.toc.map(h => el('li', { class: `l${h.level}` }, el('a', { href: `#/doc/${index}?at=${h.id}` }, h.text)))));
  const scroller = el('div', { class: 'docscroll' }, article);
  const view = el('div', { class: 'docview' }, toc, scroller);
  view.addEventListener('click', e => {
    const a = e.target.closest('a');
    const here = a && a.getAttribute('href').match(new RegExp(`^#/doc/${index}\\?at=(.+)$`));
    if (!here) return;
    e.preventDefault();
    document.getElementById(here[1])?.scrollIntoView();
    history.replaceState(null, '', a.getAttribute('href'));
  });
  view.arrive = () => { if (params.get('at')) document.getElementById(params.get('at'))?.scrollIntoView(); };
  return view;
}
