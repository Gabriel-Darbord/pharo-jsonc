// The differences that are wanted, each with its reason, in differences.json. A difference that is
// not there is a failure, and so is one that is there but no longer happens.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { isDeepStrictEqual } from 'node:util';

export function readDifferences(check) {
  const all = JSON.parse(readFileSync(join(import.meta.dirname, '../differences.json'), 'utf8'))[check] ?? [];
  const known = new Map(all.flatMap(({ reason, cases }) => cases.map(([text, ...rest]) => [text, { reason, rest, used: false }])));
  return {
    count: known.size,
    explain(text, ...found) {
      const entry = known.get(text);
      if (!entry || !isDeepStrictEqual(entry.rest, found)) return false;
      entry.used = true;
      return true;
    },
    *unused() {
      for (const [text, { used }] of known) if (!used) yield { failure: `${JSON.stringify(text)} is no longer different: take it out of differences.json` };
    },
  };
}
