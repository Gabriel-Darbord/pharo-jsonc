// Take the cases out of the tests of jsonc-parser. The tests run as they are, but the functions
// that compare only write down what they were given.
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import { join } from 'node:path';
import * as jsonc from 'jsonc-parser';

// These functions of the tests compare something. Each one is cut at its first line.
const COMPARED = {
  'json.test.ts': ['assertKinds', 'assertScanError', 'assertValidParse', 'assertInvalidParse', 'assertTree', 'assertVisit', 'assertNodeAtLocation', 'assertLocation', 'assertMatchesLocation'],
  'edit.test.ts': ['assertEdit'],
  'format.test.ts': ['format'],
};

export function casesOf(folder, file) {
  const cases = [];
  let test = '';
  const written = readFileSync(join(folder, 'src/test', file), 'utf8').replaceAll('<any>', '');
  let source = stripTypeScriptTypes(written);
  source = source.replaceAll(/import\s*(\{[^}]*\}|\* as \w+) from '[^']*';/g, '');
  for (const name of COMPARED[file]) {
    const before = source;
    source = source.replace(new RegExp(`function ${name}\\([\\s\\S]*?\\)[^\\S\\n]*\\{[^\\S\\n]*\\n`), start => `${start}return collect('${name}', arguments);\n`);
    if (source === before) throw new Error(`${file} has no function ${name}`);
  }
  // `modify` answers what it was asked, for assertEdit.
  const names = {
    SyntaxKind: jsonc.SyntaxKind, ScanError: jsonc.ScanError, ParseErrorCode: jsonc.ParseErrorCode, Formatter: {}, assert: () => {},
    collect: (kind, given) => cases.push({ test, kind, given: [...given] }),
    modify: (content, path, value, options) => ({ content, path, value, options }),
    parseTree: text => text, findNodeAtLocation: () => {}, getNodeValue: () => {},
    suite: (name, body) => body(),
    test: (name, body) => {
      test = name;
      body();
    },
  };
  new Function(...Object.keys(names), source)(...Object.values(names));
  return cases;
}
