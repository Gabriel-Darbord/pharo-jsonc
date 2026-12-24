// Make every edit of the tests of jsonc-parser, and compare the texts.
import * as jsonc from 'jsonc-parser';
import { join } from 'node:path';
import { readDifferences } from '../lib/differences.mjs';
import { casesOf } from '../lib/jsonc-tests.mjs';

export function* requests(work) {
  for (const { content, path, value, options } of edits(work)) {
    yield { do: 'edit', broken: true, text: content, language: 'jsonc', steps: [stepFor(content, path, value, options)] };
  }
}

const edits = work => casesOf(join(work, 'suites/jsonc-parser'), 'edit.test.ts').map(({ given }) => ({ ...given[1], expected: given[2] }));

function stepFor(content, path, value, { isArrayInsertion, getInsertionIndex }) {
  if (value === undefined) return { op: 'remove', path };
  const last = path.at(-1);
  // In jsonc-parser -1 is the place after the last element.
  if (last === -1) return { op: 'patch', value: [{ op: 'add', path: [...path.slice(0, -1), '-'].map(key => '/' + key).join(''), value }] };
  if (isArrayInsertion) return { op: 'insert', path, value };
  const keys = getInsertionIndex ? Object.keys(path.slice(0, -1).reduce((data, key) => data[key], jsonc.parse(content))) : [];
  const before = keys[getInsertionIndex?.(keys)];
  return { op: 'put', path, value, ...(before && { before }) };
}

export async function* judge(answers, work) {
  const cases = edits(work);
  const differences = readDifferences('jsonc-parser-edit');
  let index = 0;
  for await (const { texts, error } of answers) {
    const { content, path, value, options, expected } = cases[index++];
    const text = texts?.[0];
    if (text === expected) continue;
    const name = JSON.stringify([content, path, value === undefined ? 'removed' : value, options.formattingOptions ? 'formatted' : 'not formatted']);
    if (differences.explain(name, text)) continue;
    yield { failure: `${JSON.stringify([name, text ?? error])}\n${JSON.stringify(options)}\n${content}\n--- given\n${text?.message ?? text ?? error}\n--- wanted\n${expected}` };
  }
  if (index !== cases.length) yield { failure: 'some answers are missing' };
  yield* differences.unused();
  return `${cases.length} edits, ${differences.count} known differences`;
}
