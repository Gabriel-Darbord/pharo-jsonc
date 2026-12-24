// Kill the image while it saves a file again and again. The file must always hold one whole version.
//
//   node kill.mjs     with PHARO_VM and PHARO_IMAGE
import { spawn } from 'node:child_process';
import { mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { setTimeout as wait } from 'node:timers/promises';
import { Random } from './lib/random.mjs';

const { PHARO_VM: vm, PHARO_IMAGE: image } = process.env;
if (!vm || !image) throw new Error('Set PHARO_VM to a Pharo VM and PHARO_IMAGE to an image with JSONC');
const ROUNDS = Number(process.env.ROUNDS ?? 30);
const random = new Random(Number(process.env.SEED ?? 1));

const directory = mkdtempSync(join(tmpdir(), 'jsonc-kill-'));
const file = join(directory, 'settings.json');
const middle = Array.from({ length: 50000 }, (_, index) => `    "line ${index} // no comment"`).join(',\n');
const versionOf = text => {
  const [, first, rest, last] = /^\{ \/\/ the versions\n  "first": (\d+),\n  "middle": \[\n([^]*)\n  \],\n  "last": (\d+)\n\}\n$/.exec(text) ?? [];
  return first !== undefined && first === last && rest === middle ? Number(first) : null;
};

const code = `| document version |
document := JSONCDocument fromFile: '${file.replaceAll("'", "''")}' asFileReference.
version := document at: 'first'.
[ version := version + 1.
document change: [ :draft | draft at: 'first' put: version; at: 'last' put: version ].
document save ] repeat`;

const temporaries = () => readdirSync(directory).filter(name => name.endsWith('.tmp'));

async function saveAndKill() {
  const before = readFileSync(file, 'utf8');
  const child = spawn(vm, ['--headless', image, 'eval', code], { stdio: ['ignore', 'ignore', 'inherit'] });
  const gone = new Promise(resolve => child.on('exit', (status, signal) => resolve(signal)));
  // Wait for the first save, then for a random time.
  for (let tries = 0; readFileSync(file, 'utf8') === before; tries++) {
    if (tries > 6000 || child.exitCode !== null) throw new Error('The image saves nothing');
    await wait(10);
  }
  await wait(random.below(100));
  // Then for the start of the next save, and for a part of the time that it takes.
  const limit = performance.now() + 60000;
  while (temporaries().length === 0) if (performance.now() > limit) throw new Error('No save starts');
  const moment = performance.now() + random.below(30) / 10;
  while (performance.now() < moment);
  child.kill('SIGKILL');
  if ((await gone) !== 'SIGKILL') throw new Error('The image stopped before the kill');
}

let failures = 0;
let version = 0;
let middles = 0;
try {
  writeFileSync(file, `{ // the versions\n  "first": 0,\n  "middle": [\n${middle}\n  ],\n  "last": 0\n}\n`);
  for (let round = 0; round < ROUNDS; round++) {
    await saveAndKill();
    const now = versionOf(readFileSync(file, 'utf8'));
    if (now === null || now <= version) {
      failures++;
      console.log(`  FAILURE in kill: round ${round} leaves no whole version after version ${version}`);
      break;
    }
    version = now;
    // A temporary file that is still there shows that the image died in the middle of a save.
    const left = temporaries();
    if (left.length > 0) middles++;
    for (const name of left) rmSync(join(directory, name));
  }
  if (failures === 0 && middles === 0) {
    failures++;
    console.log('  FAILURE in kill: no kill came in the middle of a save, so this shows nothing');
  }
} finally {
  rmSync(directory, { recursive: true });
}
console.log(`${failures === 0 ? 'passed' : 'FAILED'} kill: ${ROUNDS} kills, ${middles} in the middle of a save, ${version} saves`);
process.exitCode = failures === 0 ? 0 : 1;
