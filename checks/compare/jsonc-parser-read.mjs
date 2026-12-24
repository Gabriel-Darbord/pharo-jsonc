// Read every text of the tests of jsonc-parser, broken or not: the errors, the value, the places and the comments.
import * as jsonc from 'jsonc-parser';
import { readDifferences } from '../lib/differences.mjs';
import { casesOf } from '../lib/jsonc-tests.mjs';
import { commentsOf, parseJSON5 } from '../lib/languages.mjs';
import { join } from 'node:path';
import { isDeepStrictEqual } from 'node:util';

function texts(work) {
  const folder = join(work, 'suites/jsonc-parser');
  const found = new Map();
  const add = (text, options = {}) => {
    const language = options.disallowComments ? 'json' : options.allowTrailingComma ? 'jsonc' : 'jsonc-strict';
    found.set(`${language} ${text}`, { text, language });
  };
  for (const { kind, given } of casesOf(folder, 'json.test.ts')) {
    if (kind === 'assertLocation' || kind === 'assertMatchesLocation') add(given[0].replace('|', ''));
    else if (kind === 'assertVisit') add(given[0], { disallowComments: given[3] });
    else add(given[0], kind.endsWith('Parse') ? given[2] : {});
  }
  for (const { given } of casesOf(folder, 'edit.test.ts')) add(given[0]);
  for (const { given } of casesOf(folder, 'format.test.ts')) add(given[0].replaceAll('|', ''));
  return [...found.values()];
}

export function* requests(work) {
  for (const { text, language } of texts(work)) yield { do: 'broken', text, language };
}

// The place of a node and of what is in it. An entry of an object has only its value.
const places = node => [node.offset, node.length, ...(node.children ?? []).slice(node.type === 'property' ? 1 : 0).map(places)];

function expected({ text, language }) {
  const options = { allowTrailingComma: language === 'jsonc', disallowComments: language === 'json' };
  const errors = [];
  const root = jsonc.parseTree(text, errors, options);
  return {
    broken: errors.length > 0,
    first: errors[0] && `${jsonc.printParseErrorCode(errors[0].error)} at ${errors[0].offset}`,
    value: root && JSON.parse(JSON.stringify(jsonc.getNodeValue(root))),
    tree: root && places(root),
    comments: commentsOf(text).map(({ start, end }) => [start, end - start]),
  };
}

export async function* judge(answers, work) {
  const cases = texts(work);
  const differences = readDifferences('jsonc-parser-read');
  let index = 0;
  let broken = 0;
  for await (const answer of answers) {
    const each = cases[index++];
    const wanted = expected(each);
    if (wanted.broken) broken++;
    const given = {
      broken: answer.problems?.length > 0,
      value: answer.value === undefined ? undefined : parseJSON5(answer.value),
      tree: answer.tree,
      comments: answer.comments,
    };
    const wrong = Object.keys(given).filter(key => !isDeepStrictEqual(given[key], wanted[key]));
    if (wrong.length === 0) continue;
    if (differences.explain(`${each.language} ${each.text}`, wrong)) continue;
    yield {
      failure: `${JSON.stringify([`${each.language} ${each.text}`, wrong])}\n${wrong.map(key => `    ${key}: ${JSON.stringify(given[key])} and not ${JSON.stringify(wanted[key])}`).join('\n')}\n    ${JSON.stringify(answer.error ?? answer.problems)} ${wanted.first}`,
    };
  }
  if (index !== cases.length) yield { failure: 'some answers are missing' };
  yield* differences.unused();
  return `${cases.length} texts, ${broken} of them broken, ${differences.count} known differences`;
}
