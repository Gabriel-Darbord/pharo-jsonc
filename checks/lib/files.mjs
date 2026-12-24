// The files of files.json, as fetch.mjs left them.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { read } from './languages.mjs';

export function allFiles(work) {
  const manifest = JSON.parse(readFileSync(join(import.meta.dirname, '../files.json'), 'utf8'));
  return manifest.flatMap(({ repository, files }) =>
    files.map(file => ({ name: `${repository}/${file}`, path: join(work, 'files', repository, file), language: file.endsWith('.json5') ? 'json5' : 'jsonc' })),
  );
}

// The files that the reference libraries can read, with their text.
export function goodFiles(work) {
  return allFiles(work).flatMap(file => {
    const text = readFileSync(file.path, 'utf8');
    try {
      read(text, file.language);
      return [{ ...file, text }];
    } catch {
      return [];
    }
  });
}
