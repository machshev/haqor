'use strict';
// The word cloud page. The counting is the core's (native/word_counts); the
// choosing, sizing and laying out follow the app's
// lib/src/widgets/chapter_words_sheet.dart.

// In the app's order (kEnglishBookNames in lib/src/bible_data.dart), which is
// the order the counts are numbered in.
const BOOKS = [
  'Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy', 'Joshua',
  'Judges', '1 Samuel', '2 Samuel', '1 Kings', '2 Kings', 'Isaiah',
  'Jeremiah', 'Ezekiel', 'Hosea', 'Joel', 'Amos', 'Obadiah', 'Jonah', 'Micah',
  'Nahum', 'Habakkuk', 'Zephaniah', 'Haggai', 'Zechariah', 'Malachi',
  'Psalms', 'Proverbs', 'Job', 'Song of Songs', 'Ruth', 'Lamentations',
  'Ecclesiastes', 'Esther', 'Daniel', 'Ezra', 'Nehemiah', '1 Chronicles',
  '2 Chronicles', 'Matthew', 'Mark', 'Luke', 'John', 'Acts', 'Romans',
  '1 Corinthians', '2 Corinthians', 'Galatians', 'Ephesians', 'Philippians',
  'Colossians', '1 Thessalonians', '2 Thessalonians', '1 Timothy',
  '2 Timothy', 'Titus', 'Philemon', 'Hebrews', 'James', '1 Peter', '2 Peter',
  '1 John', '2 John', '3 John', 'Jude', 'Revelation',
];
const FIRST_NT_BOOK = 40;

/** The words of chapters `from` to `to` of a book's counts, commonest first. */
function countWords(data, from, to) {
  const counts = new Map();
  for (const chapter of data.chapters.slice(from - 1, to)) {
    for (let i = 0; i < chapter.length; i += 2) {
      counts.set(chapter[i], (counts.get(chapter[i]) ?? 0) + chapter[i + 1]);
    }
  }
  const words = new Map();
  for (const [id, count] of counts) {
    const [at, lemma, gloss] = data.lemmas[id];
    if (!words.has(at)) {
      const [kind, label] = data.words[at];
      words.set(at, {kind, label, count: 0, lemmas: []});
    }
    const word = words.get(at);
    word.count += count;
    word.lemmas.push({lemma, gloss, count});
  }
  const byCount = (a, b) => b.count - a.count;
  for (const word of words.values()) word.lemmas.sort(byCount);
  return [...words.values()].sort(byCount);
}

/** The first meaning of a gloss: "son; child, descendant" is "son". */
function shortGloss(gloss) {
  return gloss.replace(/\([^)]*\)/g, '').split(/[;,:/]/)
    .map(part => part.trim()).find(part => part) ?? '';
}

/**
 * Places boxes of `sizes` ([width, height]) so that none overlaps another, the
 * first at the middle and each after it as near as it fits, going round in a
 * spiral `aspect` times as wide as it is high.
 */
function layoutWordCloud(sizes, aspect) {
  const placed = [];
  const stretch = Math.sqrt(Math.min(4, Math.max(0.25, aspect)));
  sizes.forEach(([width, height], i) => {
    for (let t = 0; ; t += 0.15) {
      const r = 0.5 * t, angle = i * 2.4 + t;
      const x = r * Math.cos(angle) * stretch - width / 2;
      const y = r * Math.sin(angle) / stretch - height / 2;
      if (!placed.some(p => x < p.x + p.width && p.x < x + width &&
          y < p.y + p.height && p.y < y + height)) {
        placed.push({x, y, width, height});
        break;
      }
    }
  });
  return placed;
}

/** What the page shows, read from its address so that a cloud can be shared. */
function readState(hash) {
  const params = new URLSearchParams(hash.replace(/^#/, ''));
  const number = key => Math.max(1, Math.floor(Number(params.get(key))) || 1);
  const book = BOOKS.indexOf(params.get('book')) + 1 || 1;
  const from = number('from');
  return {
    book, from,
    to: params.has('to') ? Math.max(from, number('to')) : from,
    greek: params.get('text') === 'greek',
    list: params.get('view') === 'list',
    names: params.get('names') !== 'off',
    small: params.get('small') === 'on',
    english: params.get('english') === 'on',
  };
}

function writeState(state) {
  const params = new URLSearchParams({book: BOOKS[state.book - 1], from: state.from});
  if (state.to !== state.from) params.set('to', state.to);
  if (state.greek && state.book >= FIRST_NT_BOOK) params.set('text', 'greek');
  if (state.list) params.set('view', 'list');
  if (!state.names) params.set('names', 'off');
  if (state.small) params.set('small', 'on');
  if (state.english) params.set('english', 'on');
  return `#${params}`;
}

function startPage() {
  const $ = id => document.getElementById(id);
  const cloud = $('cloud'), list = $('list'), note = $('note');
  const books = new Map();
  let state = readState(location.hash);
  let data = null, shown = [], asked = 0;

  // Hebrew kept from reordering the English beside it.
  const isolate = text => `\u2068${text}\u2069`;
  const describe = word => [
    isolate(word.label), shortGloss(word.lemmas[0].gloss),
    word.count === 1 ? 'once' : `${word.count} times`,
  ].filter(Boolean).join(' · ');

  function options(select, items, value) {
    select.replaceChildren(...items.map(([v, label]) => new Option(label, v)));
    select.value = value;
  }
  options($('book'), BOOKS.map((name, i) => [i + 1, name]), state.book);

  async function load() {
    const turn = ++asked;
    const nt = state.book >= FIRST_NT_BOOK;
    const file = `data/${state.book}${nt && state.greek ? 'g' : ''}.json`;
    note.textContent = 'Loading…';
    try {
      if (!books.has(file)) {
        const response = await fetch(file);
        if (!response.ok) throw new Error(`${file}: ${response.status}`);
        books.set(file, await response.json());
      }
    } catch (error) {
      console.error(error);
      if (turn !== asked) return;
      data = null;
      show();
      note.textContent = 'These words could not be loaded. Check your connection and try again.';
      return;
    }
    // Another book was chosen meanwhile.
    if (turn !== asked) return;
    data = books.get(file);
    const last = data.chapters.length;
    state.from = Math.min(state.from, last);
    state.to = Math.min(Math.max(state.to, state.from), last);
    show();
  }

  function show() {
    history.replaceState(null, '', writeState(state));
    const chapters = Array.from({length: data?.chapters.length ?? 0}, (_, i) => [i + 1, i + 1]);
    $('book').value = state.book;
    options($('from'), chapters, state.from);
    options($('to'), chapters.slice(state.from - 1), state.to);
    $('text-label').hidden = state.book < FIRST_NT_BOOK;
    $('text').value = state.greek ? 'greek' : 'peshitta';
    const press = (id, on) => $(id).setAttribute('aria-pressed', on);
    press('whole', state.from === 1 && state.to === chapters.length);
    press('show-cloud', !state.list);
    press('show-list', state.list);
    for (const key of ['names', 'small', 'english']) press(key, state[key]);
    // The list gives the English beside each word anyway.
    $('english').hidden = state.list;
    cloud.toggleAttribute('hidden', state.list);
    list.hidden = !state.list;
    shown = data ? countWords(data, state.from, state.to).filter(word =>
      word.kind === 'root' || state[word.kind === 'name' ? 'names' : 'small']) : [];
    note.textContent = shown.length ? '' : 'No words to show here.';
    if (state.list) drawList(); else drawCloud();
  }

  function drawCloud() {
    const {width, height} = cloud.getBoundingClientRect();
    cloud.replaceChildren();
    if (width < 40 || height < 40 || !shown.length) return;
    // As many as there is room for at a size to be read.
    const room = Math.min(80, Math.max(12, Math.floor(width * height / 3000)));
    const words = shown.slice(0, room);
    const most = Math.sqrt(words[0].count), least = Math.sqrt(words.at(-1).count);
    const pen = document.createElement('canvas').getContext('2d');
    const face = getComputedStyle(cloud).fontFamily;
    const items = words.map(word => {
      const label = state.english && shortGloss(word.lemmas[0].gloss) || word.label;
      // By the square root, so that a word's area goes by its count.
      const share = most === least ? 0.4 : (Math.sqrt(word.count) - least) / (most - least);
      const size = 14 + share * 46;
      pen.font = `${size}px ${face}`;
      return {word, label, size, box: [pen.measureText(label).width + 8, size * 1.2]};
    });
    const boxes = layoutWordCloud(items.map(item => item.box), width / height);
    const left = Math.min(...boxes.map(b => b.x)), top = Math.min(...boxes.map(b => b.y));
    const wide = Math.max(...boxes.map(b => b.x + b.width)) - left;
    const high = Math.max(...boxes.map(b => b.y + b.height)) - top;
    // To fill the page, but not a few words to an absurd size.
    const scale = Math.min(width / wide, height / high, 1.6);
    const w = width / scale, h = height / scale;
    cloud.setAttribute('viewBox', `${left - (w - wide) / 2} ${top - (h - high) / 2} ${w} ${h}`);
    const svg = name => document.createElementNS('http://www.w3.org/2000/svg', name);
    items.forEach(({word, label, size}, i) => {
      const {x, y, width, height} = boxes[i];
      const text = svg('text');
      text.setAttribute('x', x + width / 2);
      text.setAttribute('y', y + height / 2);
      text.setAttribute('text-anchor', 'middle');
      text.setAttribute('dominant-baseline', 'central');
      text.setAttribute('font-size', size);
      text.setAttribute('class', word.kind);
      text.textContent = label;
      const title = svg('title');
      title.textContent = describe(word);
      text.append(title);
      // A touch screen has no hovering to show the title.
      text.addEventListener('click', () => { note.textContent = describe(word); });
      cloud.append(text);
    });
  }

  function drawList() {
    const element = (tag, text, className = '') => {
      const made = document.createElement(tag);
      made.textContent = text;
      made.className = className;
      return made;
    };
    list.replaceChildren(...shown.map(word => {
      const {lemmas} = word;
      // A root's words here, each with its share of the count.
      const several = word.kind === 'root' && lemmas.length > 1;
      const item = document.createElement('li');
      const bar = element('i', '', word.kind);
      bar.style.width = `${100 * word.count / shown[0].count}%`;
      item.append(
        element('bdi', word.label, `words ${word.kind}`),
        element('span', several ? shortGloss(lemmas[0].gloss) : lemmas[0].gloss),
        element('span', `${word.count}×`),
      );
      if (several) {
        item.append(element('small', lemmas.map(l =>
          `${isolate(l.lemma)} ${shortGloss(l.gloss)} ${l.count}`).join(' · ')));
      }
      item.append(bar);
      return item;
    }));
  }

  const on = (id, event, change) => $(id).addEventListener(event, () => { change(); show(); });
  $('book').addEventListener('change', () => {
    Object.assign(state, {book: Number($('book').value), from: 1, to: 1});
    load();
  });
  $('text').addEventListener('change', () => {
    state.greek = $('text').value === 'greek';
    load();
  });
  on('from', 'change', () => {
    // One chapter stays one chapter; a run keeps its end while it can.
    const one = state.from === state.to;
    state.from = Number($('from').value);
    if (one || state.to < state.from) state.to = state.from;
  });
  on('to', 'change', () => { state.to = Number($('to').value); });
  on('whole', 'click', () => {
    if (data) Object.assign(state, {from: 1, to: data.chapters.length});
  });
  on('show-cloud', 'click', () => { state.list = false; });
  on('show-list', 'click', () => { state.list = true; });
  for (const key of ['names', 'small', 'english']) {
    on(key, 'click', () => { state[key] = !state[key]; });
  }
  addEventListener('hashchange', () => { state = readState(location.hash); load(); });
  new ResizeObserver(() => { if (data && !state.list) drawCloud(); }).observe(document.querySelector('main'));
  // The words are measured, so again once their own letters have come.
  document.fonts.addEventListener('loadingdone', () => { if (data && !state.list) drawCloud(); });
  load();
}

if (typeof document !== 'undefined') startPage();
