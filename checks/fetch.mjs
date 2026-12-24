// Get the test suites of suites.json and the files of files.json, each at its commit.
// The folder is `work`, or the first argument. What is there already is not fetched again.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';

const here = import.meta.dirname;
const work = process.argv[2] ?? join(here, 'work');
const readJSON = name => JSON.parse(readFileSync(join(here, name), 'utf8'));

for (const [name, { repository, commit }] of Object.entries(readJSON('suites.json'))) {
  const folder = join(work, 'suites', name);
  if (existsSync(folder)) continue;
  const partial = `${folder}.partial`;
  rmSync(partial, { recursive: true, force: true });
  mkdirSync(partial, { recursive: true });
  const git = (...args) => execFileSync('git', ['-C', partial, '-c', 'core.autocrlf=false', ...args], { stdio: ['ignore', 'ignore', 'inherit'] });
  git('init', '-q');
  git('fetch', '-q', '--depth=1', repository, commit);
  git('checkout', '-q', '--detach', 'FETCH_HEAD');
  renameSync(partial, folder);
}

const missing = readJSON('files.json').flatMap(({ repository, commit, files }) =>
  files.map(file => ({ url: `https://raw.githubusercontent.com/${repository}/${commit}/${file.split('/').map(encodeURIComponent).join('/')}`, to: join(work, 'files', repository, file) })),
).filter(({ to }) => !existsSync(to));

async function download({ url, to }) {
  for (let attempt = 1; ; attempt++) {
    try {
      const response = await fetch(url, { signal: AbortSignal.timeout(30000) });
      if (!response.ok) throw new Error(`${response.status} for ${url}`);
      const bytes = Buffer.from(await response.arrayBuffer());
      mkdirSync(dirname(to), { recursive: true });
      return writeFileSync(to, bytes);
    } catch (error) {
      if (attempt === 4) throw error;
      await new Promise(resolve => setTimeout(resolve, attempt * 1000));
    }
  }
}

const queue = [...missing];
await Promise.all(Array.from({ length: 8 }, async () => {
  while (queue.length > 0) await download(queue.shift());
}));
console.log(`The suites and ${missing.length} new files are in ${work}`);
