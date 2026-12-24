// Turn one random value into another one by the JSON Patch that the library makes, applied by fast-json-patch.
// Then the other way round: the library applies the patches of fast-json-patch, and merge patches, to texts.
import patches from 'fast-json-patch';
import { isDeepStrictEqual } from 'node:util';
import { parse } from 'jsonc-parser';
import { Random } from '../lib/random.mjs';
import { TextWriter, randomKey, randomScalar } from '../lib/values.mjs';

const SEED = Number(process.env.SEED ?? 1);
const CONVERSIONS = Number(process.env.CONVERSIONS ?? 20000);
const APPLIED = Number(process.env.APPLIED ?? 5000);

function plainValue(random, depth) {
  const kind = depth > 0 ? random.below(5) : 4;
  if (kind < 2) return Array.from({ length: random.below(6) }, () => plainValue(random, depth - 1));
  if (kind < 4) return Object.fromEntries(Array.from({ length: random.below(6) }, () => [randomKey(random), plainValue(random, depth - 1)]));
  const scalar = randomScalar(random, 'json');
  return Object.is(scalar, -0) ? 0 : scalar;
}

// Mostly the same value, so that a patch has something to find.
function changed(value, random, depth = 3) {
  if (random.chance(0.05)) return plainValue(random, depth);
  if (Array.isArray(value)) {
    const result = [];
    for (const each of value) {
      if (random.chance(0.1)) result.push(plainValue(random, 1));
      if (!random.chance(0.1)) result.push(changed(each, random, depth - 1));
    }
    if (random.chance(0.1)) result.reverse();
    return result;
  }
  if (value !== null && typeof value === 'object') {
    const result = {};
    for (const [key, each] of Object.entries(value)) if (!random.chance(0.1)) result[key] = changed(each, random, depth - 1);
    if (random.chance(0.2)) result[randomKey(random)] = plainValue(random, 1);
    return result;
  }
  return random.chance(0.1) ? randomScalar(random, 'json') : value;
}

function* conversions() {
  for (let index = 0; index < CONVERSIONS; index++) {
    const random = new Random(SEED * 500000 + index);
    const from = plainValue(random, 4);
    yield { from, to: random.chance(0.9) ? changed(from, random) : plainValue(random, 3) };
  }
}

function* applications() {
  let index = 0;
  for (const { from, to } of conversions()) {
    if (index === APPLIED) return;
    const random = new Random(SEED * 900000 + index++);
    const text = new TextWriter(random, 'jsonc').write(asMap(from));
    const isMerge = random.chance(0.4);
    if (isMerge) yield { text, step: { op: 'merge', value: to }, expected: merged(from, to) };
    else yield { text, step: { op: 'patch', value: comparison(from, to) }, expected: to };
  }
}

// fast-json-patch only compares objects, so both values get one around them.
function comparison(from, to) {
  const inner = path => path.slice('/v'.length);
  return patches.compare({ v: from }, { v: to }).map(each => ({ ...each, path: inner(each.path), ...(each.from !== undefined && { from: inner(each.from) }) }));
}

const asMap = value => {
  if (Array.isArray(value)) return value.map(asMap);
  return value !== null && typeof value === 'object' ? new Map(Object.entries(value).map(([key, each]) => [key, asMap(each)])) : value;
};

// The function MergePatch of RFC 7396.
function merged(target, patch) {
  if (patch === null || typeof patch !== 'object' || Array.isArray(patch)) return patch;
  const result = target === null || typeof target !== 'object' || Array.isArray(target) ? {} : { ...target };
  for (const [name, value] of Object.entries(patch)) {
    if (value === null) delete result[name];
    else result[name] = merged(result[name] ?? null, value);
  }
  return result;
}

export function* requests() {
  for (const each of conversions()) yield { do: 'patch', ...each };
  for (const { text, step } of applications()) yield { do: 'edit', language: 'jsonc', text, steps: [step] };
}

export async function* judge(answers) {
  const wanted = conversions();
  const applied = applications();
  let operations = 0;
  let replaced = 0;
  let count = 0;
  for await (const { id, patch, texts, error } of answers) {
    count++;
    if (id < CONVERSIONS) {
      const { from, to } = wanted.next().value;
      if (error) {
        yield { failure: JSON.stringify({ error, from, to }) };
        continue;
      }
      operations += patch.length;
      if (patch.length === 1 && patch[0].path === '') replaced++;
      // The patch must be right for a strict reader: its last argument asks for the checks.
      const result = patches.applyPatch(structuredClone(from), patch, true).newDocument;
      if (!isDeepStrictEqual(result, to)) yield { failure: JSON.stringify({ from, to, patch }) };
      if (patch.length === 0 !== isDeepStrictEqual(from, to)) yield { failure: `an empty patch: ${JSON.stringify({ from, to })}` };
    } else {
      const { text, step, expected } = applied.next().value;
      const errors = [];
      const result = typeof texts?.[0] === 'string' ? parse(texts[0].replace(/^\uFEFF/, ''), errors, { allowTrailingComma: true }) : undefined;
      if (errors.length > 0 || !isDeepStrictEqual(result, expected)) yield { failure: `${JSON.stringify(step)}\n${text}\n--- given\n${JSON.stringify(texts?.[0] ?? error)}` };
    }
  }
  if (count !== CONVERSIONS + APPLIED) yield { failure: 'some answers are missing' };
  return `${CONVERSIONS} conversions with ${operations} operations (${replaced} replace the whole value), ${APPLIED} patches and merge patches applied to texts`;
}
