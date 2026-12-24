// Format every text of the tests of jsonc-parser. Then format the real files and random texts, whole or a
// part of them, and compare with what jsonc-parser makes of them.
import * as jsonc from 'jsonc-parser';
import { join } from 'node:path';
import { readDifferences } from '../lib/differences.mjs';
import { goodFiles } from '../lib/files.mjs';
import { casesOf } from '../lib/jsonc-tests.mjs';
import { Random } from '../lib/random.mjs';
import { randomText } from '../lib/values.mjs';

const SEED = Number(process.env.SEED ?? 1);
const RANDOM_TEXTS = 3000;

function* cases(work) {
  for (const { given } of casesOf(join(work, 'suites/jsonc-parser'), 'format.test.ts')) {
    const [content, expected, insertSpaces = true, insertFinalNewline = false, keepLines = false] = given;
    const [before, inside, after] = content.split('|');
    yield {
      text: content.replaceAll('|', ''), expected, name: content,
      // The tests count the first mark in the length.
      range: inside === undefined ? undefined : [before.length, Math.min(inside.length + 1, inside.length + after.length)],
      options: { tabSize: 2, insertSpaces, insertFinalNewline, keepLines },
    };
  }
  let seed = SEED * 10000;
  for (const { name, text, language } of goodFiles(work)) if (language !== 'json5') yield randomCase(name, text, new Random(seed++));
  for (let index = 0; index < RANDOM_TEXTS; index++) {
    const random = new Random(seed++);
    // jsonc-parser does not know the byte order mark.
    yield randomCase(`random text ${index}`, randomText(random, 'jsonc').replace('\uFEFF', ''), random);
  }
}

// jsonc-parser leaves the line of a comment as it is, when a value with a line comment is above it.
// Then the text of the library must be one that jsonc-parser does not change.
function hasCommentsUnderAValue(text) {
  const { SyntaxKind } = jsonc;
  const scanner = jsonc.createScanner(text, false);
  const values = [SyntaxKind.NullKeyword, SyntaxKind.TrueKeyword, SyntaxKind.FalseKeyword, SyntaxKind.NumericLiteral, SyntaxKind.CloseBraceToken, SyntaxKind.CloseBracketToken];
  let state = 'other';
  for (let kind = scanner.scan(); kind !== SyntaxKind.EOF; kind = scanner.scan()) {
    if (kind === SyntaxKind.Trivia) continue;
    const isComment = kind === SyntaxKind.LineCommentTrivia || kind === SyntaxKind.BlockCommentTrivia;
    if (values.includes(kind)) state = 'value';
    else if (kind === SyntaxKind.LineBreakTrivia) state = state === 'line comment' || state === 'next line' ? 'next line' : 'other';
    else if (isComment && state === 'next line') return true;
    else if (state === 'value' && isComment) state = kind === SyntaxKind.LineCommentTrivia ? 'line comment' : 'value';
    else state = 'other';
  }
  return false;
}

// jsonc-parser takes the first line end of the text, also one inside a comment. The library takes the first
// one between two tokens, so the ones inside the comments are hidden here.
function formatted(text, options) {
  const eol = /\r\n?|\n/.exec(text)?.[0] ?? '\n';
  const hidden = replaceInComments(text, /[\r\n]/g, each => (each === '\r' ? '\uE000' : '\uE001'));
  const result = jsonc.applyEdits(hidden, jsonc.format(hidden, undefined, { ...options, eol }));
  const shown = result.replaceAll('\uE000', '\r').replaceAll('\uE001', '\n');
  return options.keepLines ? withoutSpaceInEmptyBrackets(shown) : shown;
}

function replaceInComments(text, pattern, replacement) {
  const scanner = jsonc.createScanner(text, false);
  let result = '';
  for (let kind = scanner.scan(); kind !== jsonc.SyntaxKind.EOF; kind = scanner.scan()) {
    const token = text.substr(scanner.getTokenOffset(), scanner.getTokenLength());
    result += kind === jsonc.SyntaxKind.BlockCommentTrivia ? token.replaceAll(pattern, replacement) : token;
  }
  return result;
}

function randomCase(name, text, random) {
  const options = { tabSize: random.pick([2, 4]), insertSpaces: random.chance(0.7), insertFinalNewline: random.chance(0.5), keepLines: random.chance(0.3) };
  return { name, text, options, expected: formatted(text, options) };
}

// With keepLines, jsonc-parser puts a space in empty brackets. The library leaves them closed.
function withoutSpaceInEmptyBrackets(text) {
  const scanner = jsonc.createScanner(text, false);
  const kinds = [];
  let result = '';
  for (let kind = scanner.scan(); kind !== jsonc.SyntaxKind.EOF; kind = scanner.scan()) {
    const token = text.substr(scanner.getTokenOffset(), scanner.getTokenLength());
    const closed = kind === jsonc.SyntaxKind.CloseBraceToken || kind === jsonc.SyntaxKind.CloseBracketToken;
    if (closed && kinds.at(-1) === ' ' && (kinds.at(-2) === '{' || kinds.at(-2) === '[')) result = result.slice(0, -1);
    kinds.push(token);
    result += token;
  }
  return result;
}

export function* requests(work) {
  for (const { text, options, range } of cases(work)) yield { do: 'format', text, language: 'jsonc', options, ...(range && { range }) };
}

export async function* judge(answers, work) {
  const differences = readDifferences('jsonc-parser-format');
  const wanted = cases(work);
  let count = 0;
  let under = 0;
  for await (const { text, error } of answers) {
    const { name, text: before, options, expected } = wanted.next().value;
    count++;
    if (text === expected || differences.explain(name, text)) continue;
    if (hasCommentsUnderAValue(before) && formatted(text, options) === text) {
      under++;
      continue;
    }
    yield { failure: `${JSON.stringify([name, text ?? error])}\n${JSON.stringify(options)}\n${before}\n--- given\n${text}\n--- wanted\n${expected}` };
  }
  if (!wanted.next().done) yield { failure: 'some answers are missing' };
  yield* differences.unused();
  return `${count} texts, ${differences.count} known differences, ${under} with a comment under the comment of a value`;
}
