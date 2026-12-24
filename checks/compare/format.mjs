// Format real files and random texts of the three languages, or one value of them. Only spaces may change,
// the reference library must find the same value and the same comments, and a second time must change nothing.
import { goodFiles } from '../lib/files.mjs';
import { read } from '../lib/languages.mjs';
import * as model from '../lib/model.mjs';
import { Random } from '../lib/random.mjs';
import { randomText } from '../lib/values.mjs';

const SEED = Number(process.env.SEED ?? 1);
const RANDOM_TEXTS = 4000;

function* cases(work) {
  let seed = SEED * 10000;
  for (const { name, text, language } of goodFiles(work)) {
    yield { name, text, language };
    yield withPath({ name, text, language }, new Random(seed++));
  }
  for (let index = 0; index < RANDOM_TEXTS; index++) {
    const random = new Random(SEED * 77000 + index);
    const language = random.pick(['json', 'jsonc', 'json5', 'json5']);
    const each = { name: `random text ${index}`, text: randomText(random, language), language };
    yield random.chance(0.5) ? each : withPath(each, random);
  }
}

function withPath(each, random) {
  const data = model.fromTree(read(each.text, each.language).root);
  return { ...each, path: random.pick(model.pathsOf(data)) };
}

export function* requests(work) {
  for (const { name, ...each } of cases(work)) yield { do: 'format', ...each };
}

// A format of one value can move the line on which a later value starts. Then the document shows another
// indentation, and only the same formatter changes nothing the second time.
const showsAnotherStyle = ({ path }, { text, again, againWithSameFormatter }) => path && again !== text && againWithSameFormatter === text;

function problemOf({ text: before, language, path }, { text, again, error }, otherStyle) {
  if (error) return JSON.stringify(error);
  if (again !== text && !otherStyle) return `the second time makes another text:\n${again}`;
  if (withoutSpaces(before) !== withoutSpaces(text)) return 'more than spaces changed';
  const [old, now] = [read(before, language), read(text, language)];
  if (!model.same(model.fromTree(old.root), model.fromTree(now.root), true)) return 'another value';
  const texts = ({ comments }) => JSON.stringify(comments.map(comment => comment.text));
  if (texts(old) !== texts(now)) return 'other comments';
  if (path && !outsideIsSame(old, now, path)) return 'the text outside the value changed';
}

const withoutSpaces = text => text.replaceAll(/\s/g, '');

function placeOf(root, path) {
  let node = root;
  for (const step of path) node = (typeof step === 'number' ? node.entries[step] : node.entries.findLast(({ key }) => key === step)).value;
  return node;
}

function outsideIsSame(old, now, path) {
  const [before, after] = [placeOf(old.root, path), placeOf(now.root, path)];
  return old.text.slice(0, before.start) === now.text.slice(0, after.start) && old.text.slice(before.end) === now.text.slice(after.end);
}

export async function* judge(answers, work) {
  const wanted = cases(work);
  let count = 0;
  let otherStyles = 0;
  for await (const answer of answers) {
    const each = wanted.next().value;
    const otherStyle = showsAnotherStyle(each, answer);
    const problem = problemOf(each, answer, otherStyle);
    count++;
    if (otherStyle) otherStyles++;
    if (problem) yield { failure: `${each.name} (${each.language}) ${JSON.stringify(each.path)}: ${problem}\n${each.text}\n--- given\n${answer.text}` };
  }
  if (!wanted.next().done) yield { failure: 'some answers are missing' };
  return `${count} texts, ${otherStyles} where the format of one value shows another indentation for the document`;
}
