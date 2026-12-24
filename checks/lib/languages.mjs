// Read a text with the reference library of its language, into one shape of tree:
// { type, start, end, entries: [{ key, start, end, keyEnd, value }] } or { type: 'scalar', start, end, value }.
// Offsets are in UTF-16 units, as JavaScript counts them.
import * as acorn from 'acorn';
import JSON5 from 'json5';
import * as jsonc from 'jsonc-parser';

export const BOM = '\uFEFF';

export function read(text, language) {
  return language === 'json5' ? readJSON5(text) : readJSONC(text, language);
}

function readJSONC(text, language) {
  // jsonc-parser does not know the byte order mark. Spaces keep the offsets.
  const source = text.startsWith(BOM) ? ' ' + text.slice(1) : text;
  const errors = [];
  const options = {
    allowTrailingComma: language !== 'json',
    disallowComments: language === 'json',
  };
  const root = jsonc.parseTree(source, errors, options);
  if (errors.length > 0 || !root) {
    throw new Error(`jsonc-parser: ${errors.map(e => jsonc.printParseErrorCode(e.error) + ' at ' + e.offset).join(', ')}`);
  }
  const plain = language === 'json' ? JSON.parse(source) : jsonc.parse(source, [], options);
  return { text, language, plain, root: fromJSONC(root), comments: commentsOf(source) };
}

function fromJSONC(node) {
  const place = { start: node.offset, end: node.offset + node.length };
  if (node.type === 'array') {
    return { type: 'array', ...place, entries: node.children.map(child => element(fromJSONC(child))) };
  }
  if (node.type === 'object') {
    return {
      type: 'object', ...place,
      entries: node.children.map(({ offset, length, children: [key, value] }) => ({
        key: key.value, start: offset, end: offset + length, keyEnd: key.offset + key.length, value: fromJSONC(value),
      })),
    };
  }
  return { type: 'scalar', ...place, value: node.value };
}

const element = value => ({ start: value.start, end: value.end, value });

// The judge of the comments is the scanner of jsonc-parser.
export function commentsOf(source) {
  const scanner = jsonc.createScanner(source, false);
  const comments = [];
  for (let kind = scanner.scan(); kind !== jsonc.SyntaxKind.EOF; kind = scanner.scan()) {
    if (kind === jsonc.SyntaxKind.LineCommentTrivia || kind === jsonc.SyntaxKind.BlockCommentTrivia) {
      const start = scanner.getTokenOffset();
      const end = start + scanner.getTokenLength();
      comments.push({ start, end, text: source.slice(start, end) });
    }
  }
  return comments;
}

// json5 warns about U+2028 in a string, which its own rules allow.
export function parseJSON5(text) {
  const { warn } = console;
  console.warn = () => {};
  try {
    return JSON5.parse(text);
  } finally {
    console.warn = warn;
  }
}

function readJSON5(text) {
  const plain = parseJSON5(text);
  // JSON5 is a part of JavaScript, so acorn finds the places.
  const comments = [];
  const program = acorn.parse(`(${text}\n)`, {
    ecmaVersion: 'latest',
    onComment: (block, value, start, end) => comments.push({ start: start - 1, end: end - 1, text: text.slice(start - 1, end - 1) }),
  });
  return { text, language: 'json5', plain, root: fromAcorn(program.body[0].expression, text), comments };
}

function fromAcorn(node, text) {
  const place = { start: node.start - 1, end: node.end - 1 };
  if (node.type === 'ArrayExpression') {
    return { type: 'array', ...place, entries: node.elements.map(each => element(fromAcorn(each, text))) };
  }
  if (node.type === 'ObjectExpression') {
    return {
      type: 'object', ...place,
      entries: node.properties.map(({ key, value, start, end }) => ({
        key: key.type === 'Identifier' ? key.name : key.value,
        start: start - 1, end: end - 1, keyEnd: key.end - 1, value: fromAcorn(value, text),
      })),
    };
  }
  return { type: 'scalar', ...place, value: parseJSON5(text.slice(place.start, place.end)) };
}
