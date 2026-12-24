// Read every file and write it again without an edit: the bytes must be the same. Each file is also read with a
// byte order mark, with the line ends of Windows, and with three kinds of line ends.
import { mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { allFiles } from '../lib/files.mjs';

function* files(work) {
  yield* allFiles(work);
  const suite = join(work, 'suites/JSONTestSuite/test_parsing');
  for (const name of readdirSync(suite).sort()) if (name.startsWith('y_')) yield { name, path: join(suite, name), language: 'json' };
  const json5 = join(work, 'suites/json5-tests');
  for (const name of readdirSync(json5, { recursive: true }).sort()) if (/\.json5?$/.test(name)) yield { name, path: join(json5, name), language: 'json5' };
}

const LINE_ENDS = ['\r\n', '\n', '\r'];

const VARIANTS = {
  same: bytes => bytes,
  bom: bytes => (bytes.subarray(0, 3).toString('hex') === 'efbbbf' ? bytes : Buffer.concat([Buffer.from([0xef, 0xbb, 0xbf]), bytes])),
  windows: bytes => Buffer.from(bytes.toString('latin1').replaceAll(/\r\n|\n/g, '\r\n'), 'latin1'),
  mixed: bytes => {
    let count = 0;
    return Buffer.from(bytes.toString('latin1').replaceAll(/\r\n|\n/g, () => LINE_ENDS[count++ % 3]), 'latin1');
  },
};

function* cases(work) {
  let index = 0;
  for (const file of files(work)) for (const variant of Object.keys(VARIANTS)) yield { ...file, variant, from: join(work, 'bytes', `${index}`), to: join(work, 'bytes', `${index++}.out`) };
}

export function* requests(work) {
  mkdirSync(join(work, 'bytes'), { recursive: true });
  for (const { path, variant, language, from, to } of cases(work)) {
    writeFileSync(from, VARIANTS[variant](readFileSync(path)));
    yield { do: 'bytes', language, file: from, to };
  }
}

export async function* judge(answers, work) {
  const wanted = cases(work);
  let count = 0;
  for await (const { error } of answers) {
    const { name, variant, from, to } = wanted.next().value;
    count++;
    if (error) yield { failure: `${name} (${variant}): ${error.message}` };
    else if (!readFileSync(from).equals(readFileSync(to))) yield { failure: `${name} (${variant}): other bytes` };
  }
  if (!wanted.next().done) yield { failure: 'some answers are missing' };
  return `${count / 4} files, each as it is, with a byte order mark, with CR LF and with mixed line ends`;
}
