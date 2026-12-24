// Compare the Pharo library with other programs.
//
//   node run.mjs [names]           with PHARO_VM and PHARO_IMAGE: prepare, answer and judge
//   node run.mjs prepare [names]   only write the requests
//   node run.mjs judge [names]     only read the answers
//
// The requests of the check `edits` are in work/edits.requests, and the answers of the library, one for
// each line, in work/edits.answers. The class JSONCCheck of the package JSONC-Checks makes the answers.
import { spawn } from 'node:child_process';
import { createReadStream, createWriteStream, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import { finished } from 'node:stream/promises';

const here = import.meta.dirname;
export const work = process.env.JSONC_CHECKS_WORK ?? join(here, 'work');

const [first, ...rest] = process.argv.slice(2);
const mode = first === 'prepare' || first === 'judge' ? first : 'all';
const asked = mode === 'all' ? process.argv.slice(2) : rest;
const known = readdirSync(join(here, 'compare')).map(name => name.replace('.mjs', '')).sort();
const unknown = asked.filter(name => !known.includes(name));
if (unknown.length > 0) throw new Error(`No check ${unknown}. There are: ${known.join(', ')}`);

const pathOf = (name, end) => join(work, `${name}.${end}`);

async function prepare(name, check) {
  const stream = createWriteStream(pathOf(name, 'requests'));
  let id = 0;
  for (const request of check.requests(work)) {
    if (!stream.write(JSON.stringify({ id: id++, ...request }) + '\n')) await new Promise(resolve => stream.once('drain', resolve));
  }
  stream.end();
  await finished(stream);
}

function answer(name) {
  const { PHARO_VM: vm, PHARO_IMAGE: image } = process.env;
  if (!vm || !image) throw new Error('Set PHARO_VM to a Pharo VM and PHARO_IMAGE to an image with JSONC-Checks');
  const quoted = path => `'${path.replaceAll("'", "''")}'`;
  const code = `JSONCCheck answer: ${quoted(pathOf(name, 'requests'))} to: ${quoted(pathOf(name, 'answers'))}. Smalltalk exit: 0`;
  return new Promise((resolve, reject) => {
    const child = spawn(vm, ['--headless', image, 'eval', code], { stdio: ['ignore', 'inherit', 'inherit'] });
    child.on('error', reject);
    child.on('exit', status => (status === 0 ? resolve() : reject(new Error(`Pharo stopped with ${status} in ${name}`))));
  });
}

async function* answersOf(name) {
  for await (const line of createInterface({ input: createReadStream(pathOf(name, 'answers')), crlfDelay: Infinity })) yield JSON.parse(line);
}

// A check yields { failure } or { note }, and returns what it counted.
async function judge(name, check) {
  let failures = 0;
  const judging = check.judge(answersOf(name), work);
  for (;;) {
    const { value, done } = await judging.next();
    if (done) {
      console.log(`${failures === 0 ? 'passed' : 'FAILED'} ${name}: ${value}${failures > 0 ? `, ${failures} failures` : ''}`);
      return failures === 0;
    }
    if (value.note) console.log(`  ${name}: ${value.note}`);
    if (value.failure && ++failures <= Number(process.env.SHOW ?? 5)) console.log(`  FAILURE in ${name}: ${value.failure}`);
  }
}

let passed = true;
for (const name of asked.length > 0 ? asked : known) {
  const check = await import(`./compare/${name}.mjs`);
  if (mode !== 'judge') await prepare(name, check);
  if (mode === 'all') await answer(name);
  if (mode !== 'prepare' && !(await judge(name, check))) passed = false;
}
process.exitCode = passed ? 0 : 1;
