// Random edits by path. After each one, the reference library must read the new text and find what the same
// change gives on plain data, the text around the place must be the same, and the right comments must be there.
import { commentsWith, inside } from '../lib/comments.mjs';
import { read } from '../lib/languages.mjs';
import * as model from '../lib/model.mjs';
import { goodFiles } from '../lib/files.mjs';
import { Random } from '../lib/random.mjs';
import { randomStep } from '../lib/steps.mjs';
import { TextWriter, randomValue } from '../lib/values.mjs';

const SEED = Number(process.env.SEED ?? 1);
const RANDOM_TEXTS = Number(process.env.RANDOM_TEXTS ?? 3000);

function randomText(random, language) {
  const value = random.chance(0.8)
    ? new Map(Array.from({ length: 1 + random.below(5) }, (_, index) => ['abcde'[index], randomValue(random, language, 3)]))
    : randomValue(random, language, 3);
  return new TextWriter(random, language).write(value);
}

// Yield cases, each with a text, the steps and the data after each step.
function* makeCases(work) {
  let index = 0;
  for (const { name, text, language, rounds, count } of texts(work)) {
    const parsed = read(text, language);
    for (let round = 0; round < rounds; round++) {
      const random = new Random(SEED + index++);
      const data = model.fromTree(parsed.root);
      const steps = [];
      const expected = [];
      for (let attempts = 0; steps.length < count && attempts < count * 5; attempts++) {
        const step = randomStep(random, data, language);
        if (!step) continue;
        steps.push(step);
        expected.push(model.copy(data));
      }
      yield { name, text, language, steps, expected };
    }
  }
}

function* texts(work) {
  for (const { name, text, language } of goodFiles(work)) yield { name, text, language, rounds: 5, count: 24 };
  for (let index = 0; index < RANDOM_TEXTS; index++) {
    const random = new Random(SEED * 7 + index);
    const language = random.pick(['json', 'jsonc', 'jsonc', 'json5']);
    yield { name: `random text ${index}`, text: randomText(random, language), language, rounds: 1, count: 8 };
  }
}

export function* requests(work) {
  for (const each of makeCases(work)) yield requestFor(each);
}

function requestFor({ text, language, steps }) {
  return {
    do: 'edit', text, language,
    steps: steps.map(({ value, ...step }) => (value === undefined ? step : { ...step, json5: model.toText(value) })),
  };
}

// Answer nothing when the step is right, else what is wrong.
function judgeStep(before, text, step, expected, state) {
  if (typeof text !== 'string') return `refused: ${text.message}`;
  let after;
  try {
    after = read(text, before.language);
  } catch (error) {
    return `the new text is broken: ${error.message}`;
  }
  if (duplicates(before.root) || throughArray(step)) state.ordered = false;
  if (!model.same(model.fromTree(after.root), expected, state.ordered)) return 'another value';
  if (!model.same(model.fromPlain(after.plain), model.fromPlain(model.toPlain(expected)), false)) return 'another plain value';
  return judgeRest(before, text, step) ?? judgeComments(before, after, step) ?? judgeSpelling(before, after, step);
}

// The library chooses which old element of an array a new one is made from. An object keeps the order of
// the keys of the old one, so the order after such a step is not known here.
const throughArray = step => step.op === 'put' && model.pathsOf(step.value).some(path => typeof path.at(-1) === 'number' && model.at(step.value, path) instanceof Map);

function duplicates(node) {
  if (!node.entries) return false;
  return (node.type === 'object' && new Set(node.entries.map(each => each.key)).size < node.entries.length) || node.entries.some(each => duplicates(each.value));
}

// The last member with a key counts.
const entryAt = (node, key) => (node.type === 'array' ? node.entries[key] : node.type === 'object' ? node.entries.findLast(each => each.key === key) : undefined);

function find(root, path) {
  let container = null;
  let entry = { start: root.start, end: root.end, value: root };
  for (const key of path) {
    container = entry.value;
    entry = entryAt(container, key);
    if (!entry) return { container, entry };
  }
  return { container, entry };
}

// From the entry before to the entry after, or to the bracket.
function gapAround(container, first, last) {
  return {
    start: first > 0 ? container.entries[first - 1].end : container.start + 1,
    end: last < container.entries.length ? container.entries[last].start : container.end - 1,
  };
}

function placesOfRemoval(root, path) {
  const { container, entry } = find(root, path);
  const gone = container.type === 'object' ? container.entries.filter(each => each.key === entry.key) : [entry];
  return gone.map(each => container.entries.indexOf(each)).map(index => gapAround(container, index, index + 1));
}

// `left` are the entries of the container that are still there when the new one comes.
function placeOfAddition(container, key, step, left = container.entries) {
  let next;
  if (container.type === 'array') next = left[key];
  else if (step.before !== undefined) next = left.findLast(each => each.key === step.before);
  else if (step.after !== undefined) next = left[left.findLastIndex(each => each.key === step.after) + 1];
  const previous = next ? left[left.indexOf(next) - 1] : left.at(-1);
  const all = container.entries;
  return gapAround(container, previous ? all.indexOf(previous) + 1 : 0, next ? all.indexOf(next) : all.length);
}

function placesOf(root, step) {
  if (step.op === 'remove') return placesOfRemoval(root, step.path);
  if (step.op === 'rename') {
    const { container, entry } = find(root, step.path);
    const others = container.entries.filter(each => each.key === entry.key && each !== entry);
    return [{ start: entry.start, end: entry.keyEnd }, ...others.map(each => gapAround(container, container.entries.indexOf(each), container.entries.indexOf(each) + 1))];
  }
  if (step.op === 'move') {
    const source = find(root, step.path);
    const gone = source.container.type === 'object' ? source.container.entries.filter(each => each.key === source.entry.key) : [source.entry];
    return [...placesOfRemoval(root, step.path), ...placesOfTarget(root, step.to, step, source.container, gone)];
  }
  return placesOfTarget(root, step.op === 'copy' ? step.to : step.path, step, null, []);
}

function placesOfTarget(root, path, step, sourceContainer, gone) {
  let container = root;
  for (const [index, key] of path.entries()) {
    const left = container === sourceContainer ? container.entries.filter(each => !gone.includes(each)) : container.entries;
    const entry = container.type === 'array' ? left[key] : left.findLast(each => each.key === key);
    const isLast = index === path.length - 1;
    if (!entry || (isLast && container.type === 'array' && step.op !== 'put')) return [placeOfAddition(container, key, step, left)];
    if (isLast) return [{ start: entry.value.start, end: entry.value.end }];
    container = entry.value;
  }
  return [{ start: root.start, end: root.end }];
}

// The text outside the places is there, in the same order, and nothing else is.
function judgeRest(before, text, step) {
  const places = placesOf(before.root, step).sort((one, other) => one.start - other.start || one.end - other.end);
  const joined = [];
  for (const place of places) {
    const last = joined.at(-1);
    if (last && place.start <= last.end) last.end = Math.max(last.end, place.end);
    else joined.push({ ...place });
  }
  const kept = [];
  let position = 0;
  for (const place of joined) {
    kept.push(before.text.slice(position, place.start));
    position = place.end;
  }
  kept.push(before.text.slice(position));
  if (!text.startsWith(kept[0]) || !text.endsWith(kept.at(-1)) || text.length < kept[0].length + kept.at(-1).length) return 'the text around the place changed';
  position = kept[0].length;
  const end = text.length - kept.at(-1).length;
  for (const part of kept.slice(1, -1)) {
    const found = text.indexOf(part, position);
    if (found < 0 || found + part.length > end) return 'the text between the places changed';
    position = found + part.length;
  }
}

const textsOf = comments => comments.map(each => each.text);
const sameList = (one, other) => one.length === other.length && one.every((each, index) => each === other[index]);

function isPartInOrder(part, whole) {
  let index = 0;
  for (const each of whole) if (index < part.length && part[index] === each) index++;
  return index === part.length;
}

function judgeComments(before, after, step) {
  const all = before.comments;
  const found = textsOf(after.comments);
  const without = gone => textsOf(all.filter(each => !gone.includes(each)));
  if (step.op === 'remove') {
    const { container, entry } = find(before.root, step.path);
    const same = container.type === 'object' ? container.entries.filter(each => each.key === entry.key) : [entry];
    const gone = same.flatMap(each => commentsWith(each, container, before));
    return sameList(found, without(gone)) ? undefined : `comments: expected ${JSON.stringify(without(gone))}, found ${JSON.stringify(found)}`;
  }
  if (step.op === 'move') return judgeMovedComments(before, after, step);
  if (step.op === 'rename') return duplicates(before.root) || sameList(found, textsOf(all)) ? undefined : 'a comment changed after a new name';
  const target = step.op === 'copy' ? null : find(before.root, step.path).entry;
  if (!target || step.op === 'insert') return sameList(found, textsOf(all)) ? undefined : 'a comment changed after an addition';
  const old = inside(all, target.value);
  const wasContainer = target.value.type !== 'scalar';
  if (!wasContainer || !model.isContainer(step.value)) return sameList(found, without(old)) ? undefined : 'a comment changed after a new value';
  // Only a part of the container changed: some comments inside it can go, and none comes.
  const outside = without(old);
  const start = all.filter(each => each.end <= target.value.start).length;
  const now = found.slice(start, found.length - (outside.length - start));
  if (!sameList([...found.slice(0, start), ...found.slice(start + now.length)], outside)) return 'a comment outside the new value changed';
  if (!isPartInOrder(now, textsOf(old))) return 'a comment inside the new value changed';
  if (model.same(model.fromTree(target.value), step.value, false) && now.length !== old.length) return 'a comment is gone, and the value is the same';
}

function judgeMovedComments(before, after, step) {
  const all = before.comments;
  const source = find(before.root, step.path);
  const isObject = source.container.type === 'object';
  const same = isObject ? source.container.entries.filter(each => each.key === source.entry.key) : [source.entry];
  if (same.length > 1) return undefined;
  const moved = commentsWith(source.entry, source.container, before);
  const target = find(after.root, step.to);
  const found = after.comments;
  // Over a member that was there, only the value comes.
  const old = placesOfTarget(before.root, step.to, step, source.container, same)[0];
  const replaced = isObject || typeof step.to.at(-1) === 'string' ? overOld(before, step, source, same) : null;
  const within = replaced ? inside(all, source.entry.value) : moved;
  const rest = all.filter(each => !moved.includes(each) && !(replaced && each.start >= old.start && each.end <= old.end));
  const now = replaced ? inside(found, target.entry.value) : commentsWith(target.entry, target.container, after);
  const missing = textsOf(within).filter(each => !textsOf(now).includes(each));
  if (missing.length > 0) return `comments that should move: ${JSON.stringify(missing)}`;
  const start = found.indexOf(now[0]);
  const others = within.length === 0 ? found : found.filter(each => !within.some(one => one.text === each.text));
  if (within.length > 0 && start < 0) return 'no moved comment';
  if (!sameList(textsOf(others), textsOf(rest.filter(each => !within.some(one => one.text === each.text))))) return 'a comment that should stay changed';
  const counts = textsOf(found).length;
  if (counts !== rest.length + within.length) return `${counts} comments, expected ${rest.length + within.length}`;
}

function overOld(before, step, source, gone) {
  let container = before.root;
  for (const [index, key] of step.to.entries()) {
    const left = container === source.container ? container.entries.filter(each => !gone.includes(each)) : container.entries;
    const entry = container.type === 'array' ? left[key] : left.findLast(each => each.key === key);
    if (!entry) return null;
    if (index === step.to.length - 1) return container.type === 'object' ? entry : null;
    container = entry.value;
  }
  return null;
}

// A scalar that moves keeps its text, and a comma after the last entry stays there or stays away.
function judgeSpelling(before, after, step) {
  if (step.op !== 'move') return undefined;
  const from = find(before.root, step.path).entry.value;
  const to = find(after.root, step.to).entry.value;
  if (from.type !== 'scalar') return undefined;
  const slice = (parsed, place) => parsed.text.slice(place.start, place.end);
  return slice(before, from) === slice(after, to) ? undefined : 'a value that moved has another spelling';
}

function judgeCase(each, answer) {
  if (answer.error) return { step: -1, problem: answer.error.message };
  let before = read(each.text, each.language);
  const state = { ordered: true };
  for (const [index, step] of each.steps.entries()) {
    const text = answer.texts[index];
    const problem = judgeStep(before, text, step, each.expected[index], state);
    if (problem) return { step: index, problem, before: before.text, after: text, edit: requestFor({ ...each, steps: [step] }).steps[0] };
    before = read(text, each.language);
  }
  return null;
}

export async function* judge(answers, work) {
  let edits = 0;
  const names = new Set();
  const languages = {};
  const cases = makeCases(work);
  for await (const answer of answers) {
    const each = cases.next().value;
    const wrong = judgeCase(each, answer);
    if (wrong) {
      yield { failure: `${each.name} (${each.language}), step ${wrong.step}: ${wrong.problem}\n${JSON.stringify(wrong.edit)}\n${wrong.before}\n-----\n${wrong.after}` };
    }
    edits += each.steps.length;
    languages[each.language] = (languages[each.language] ?? 0) + each.steps.length;
    names.add(each.name);
  }
  if (!cases.next().done) yield { failure: 'some answers are missing' };
  const files = [...names].filter(name => !name.startsWith('random')).length;
  return `${edits} edits with seed ${SEED} on ${files} files and ${names.size - files} random texts (${Object.entries(languages).map(([name, count]) => `${count} ${name}`).join(', ')})`;
}
