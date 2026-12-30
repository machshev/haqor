// Exercise the word cloud page's reckoning, and that the offline worker lets
// the page be itself, without a browser.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {test} from 'node:test';
import {createContext, runInContext} from 'node:vm';

const read = path => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
const page = createContext({URLSearchParams});
runInContext(read('web/wordcloud/wordcloud.js'), page);
// Out of the page's realm, whose arrays are not this one's.
const run = code => JSON.parse(runInContext(`JSON.stringify(${code})`, page));

test('books are the app’s, in its order', () => {
  const names = read('lib/src/bible_data.dart').match(/kEnglishBookNames = \[([\s\S]*?)\];/)[1];
  assert.deepEqual(run('BOOKS'), [...names.matchAll(/'([^']+)'/g)].map(match => match[1]));
});

test('a run of chapters is added up, the commonest first', () => {
  page.data = {
    words: [['root', 'אמר'], ['name', 'משה']],
    lemmas: [[0, 'a', 'say'], [0, 'b', 'word'], [1, 'c', 'Moses']],
    chapters: [[0, 1, 2, 2], [1, 3], [2, 9]],
  };
  const words = run('countWords(data, 1, 2)');
  assert.deepEqual(words.map(w => [w.label, w.count]), [['אמר', 4], ['משה', 2]]);
  assert.deepEqual(words[0].lemmas.map(l => l.lemma), ['b', 'a']);
  assert.deepEqual(run('countWords(data, 3, 3)').map(w => w.count), [9]);
});

test('no two words overlap', () => {
  const boxes = run('layoutWordCloud(Array.from({length: 40}, (_, i) => [90 - i, 40 - i / 2]), 2)');
  boxes.forEach((a, i) => boxes.slice(0, i).forEach(b => assert.ok(
    a.x >= b.x + b.width || b.x >= a.x + a.width ||
    a.y >= b.y + b.height || b.y >= a.y + a.height)));
});

test('the address keeps what is shown', () => {
  for (const hash of ['#book=Genesis&from=22',
    '#book=1+John&from=2&to=4&text=greek&view=list&names=off&small=on&english=on']) {
    page.hash = hash;
    assert.equal(run('writeState(readState(hash))'), hash);
  }
  assert.equal(run('writeState(readState("#book=Nowhere&from=x"))'), '#book=Genesis&from=1');
  assert.equal(run('readState("#book=Ruth&from=3&to=1").to'), 3);
});

test('the offline worker opens the page, and the app everywhere else', () => {
  const handlers = {};
  const worker = read('tool/web_service_worker.js')
    .replace('$$RESOURCES_MAP', '{"/": "a", "index.html": "a", "wordcloud/index.html": "b"}')
    .replace('$$CORE_LIST', '[]');
  const opened = [];
  const never = new Promise(() => {});
  runInContext(worker, createContext({
    URL,
    self: {registration: {scope: 'https://example.org/haqor/'},
      addEventListener: (name, handler) => { handlers[name] = handler; }},
    caches: {open: () => never},
    fetch: request => { opened.push(request.url); return never; },
  }));
  const taken = path => {
    let answered = false;
    handlers.fetch({respondWith: () => { answered = true; },
      request: {method: 'GET', mode: 'navigate', url: `https://example.org/haqor/${path}`}});
    return answered;
  };
  for (const path of ['', '?a=1', 'index.html', 'wordcloud/', 'wordcloud/?a=1', 'wordcloud/index.html', 'elsewhere']) {
    assert.ok(taken(path), path);
  }
  // Left to the server, which adds the slash.
  assert.ok(!taken('wordcloud'));
});
