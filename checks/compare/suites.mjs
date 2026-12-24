// Read JSONTestSuite and json5-tests.
import JSON5 from 'json5';
import { readFileSync, readdirSync } from 'node:fs';
import { join, relative } from 'node:path';
import { isDeepStrictEqual } from 'node:util';
import { parseJSON5 } from '../lib/languages.mjs';

const answers = JSON.parse(readFileSync(join(import.meta.dirname, '../undecided.json'), 'utf8'));

function* files(work) {
  const suite = join(work, 'suites/JSONTestSuite/test_parsing');
  for (const name of readdirSync(suite).sort()) yield { name, path: join(suite, name), language: 'json', suite: 'JSONTestSuite', kind: name[0] };
  const json5 = join(work, 'suites/json5-tests');
  for (const each of readdirSync(json5, { recursive: true, withFileTypes: true }).sort((a, b) => (join(a.parentPath, a.name) < join(b.parentPath, b.name) ? -1 : 1))) {
    const path = join(each.parentPath, each.name);
    const name = relative(json5, path);
    if (!each.isFile() || name.startsWith('.git/')) continue;
    // The README of json5-tests: .json and .json5 are read, .js is JavaScript and no JSON5, .txt is neither.
    const kind = /\.json5?$/.test(name) ? 'y' : /\.(js|txt)$/.test(name) ? 'n' : 'none';
    yield { name, path, language: 'json5', suite: 'json5-tests', kind };
  }
}

const tests = work => [...files(work)].filter(({ kind }) => kind !== 'none');

export function* requests(work) {
  for (const { path, language } of tests(work)) yield { do: 'read', language, file: path };
}

export async function* judge(given, work) {
  const all = tests(work);
  const counts = {};
  let index = 0;
  for await (const { value, error } of given) {
    const { name, path, language, suite, kind } = all[index++];
    const key = `${kind === 'y' ? 'read' : kind === 'n' ? 'refused' : 'undecided'} ${suite}`;
    counts[key] = (counts[key] ?? 0) + 1;
    const isRead = error === undefined;
    const wanted = kind === 'i' ? answers[name]?.answer === 'read' : kind === 'y';
    if (kind === 'i' && !answers[name]) yield { failure: `${name} has no answer in undecided.json, and was ${isRead ? 'read' : 'refused'}` };
    if (isRead !== wanted) yield { failure: `${name} was ${isRead ? 'read' : `refused: ${error.message}`}` };
    if (!isRead || !wanted) continue;
    const text = readFileSync(path, 'utf8');
    const expected = language === 'json5' ? JSON5.parse(text) : JSON.parse(text.replace(/^\uFEFF/, ''));
    if (!isDeepStrictEqual(parseJSON5(value), expected)) yield { failure: `${name} has another value: ${value}` };
  }
  if (index !== all.length) yield { failure: 'some answers are missing' };
  yield { note: `no test: ${[...files(work)].filter(({ kind }) => kind === 'none').map(({ name }) => name).join(', ')}` };
  return Object.entries(counts).map(([name, count]) => `${count} ${name}`).join(', ');
}
