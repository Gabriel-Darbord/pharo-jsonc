// Random edits. Each one is made on the plain data here, and on the text by the Pharo library.
import * as model from './model.mjs';
import { randomKey, randomScalar, randomValue } from './values.mjs';

const isPrefix = (path, other) => path.length < other.length && path.every((key, index) => key === other[index]);

function newKey(random, map) {
  let key = randomKey(random);
  while (map.has(key)) key += random.below(10);
  return key;
}

const pathsWhere = (data, test) => model.pathsOf(data).filter(path => test(model.at(data, path), path));

// Answer a step and make it on the data, or answer nothing when the data has no place for it.
export function randomStep(random, data, language) {
  const kind = random.pick(['put', 'put', 'change', 'add', 'add', 'insert', 'remove', 'remove', 'remove', 'rename', 'move', 'move', 'copy', 'deep']);
  const value = () => randomValue(random, language);
  const objects = () => pathsWhere(data, each => each instanceof Map);
  const arrays = () => pathsWhere(data, Array.isArray);
  const entries = () => pathsWhere(data, (each, path) => path.length > 0);

  if (kind === 'put') {
    const paths = entries();
    if (paths.length === 0) return;
    const path = random.pick(paths);
    const step = { op: 'put', path, value: random.chance(0.7) ? randomScalar(random, language) : value() };
    return put(data, step);
  }
  if (kind === 'change') {
    // The whole container is given, but only a part of it is different.
    const paths = pathsWhere(data, (each, path) => model.isContainer(each) && path.length > 0);
    if (paths.length === 0) return;
    const path = random.pick(paths);
    const changed = model.copy(model.at(data, path));
    randomStep(random, changed, language);
    return put(data, { op: 'put', path, value: changed });
  }
  if (kind === 'add') {
    const paths = objects();
    if (paths.length === 0) return;
    const path = random.pick(paths);
    const map = model.at(data, path);
    const key = newKey(random, map);
    const step = { op: 'put', path: [...path, key], value: value() };
    if (map.size > 0 && random.chance(0.4)) {
      const near = random.pick([...map.keys()]);
      const where = random.pick(['before', 'after']);
      step[where] = near;
      placeKey(map, key, step.value, where, near);
      return step;
    }
    map.set(key, model.copy(step.value));
    return step;
  }
  if (kind === 'insert') {
    const paths = arrays();
    if (paths.length === 0) return;
    const path = random.pick(paths);
    const array = model.at(data, path);
    const index = random.below(array.length + 1);
    const step = { op: index === array.length && random.chance(0.5) ? 'put' : 'insert', path: [...path, index], value: value() };
    array.splice(index, 0, model.copy(step.value));
    return step;
  }
  if (kind === 'remove') {
    const paths = entries();
    if (paths.length === 0) return;
    const path = random.pick(paths);
    model.removeAt(data, path);
    return { op: 'remove', path };
  }
  if (kind === 'rename') {
    const paths = pathsWhere(data, (each, path) => typeof path.at(-1) === 'string');
    if (paths.length === 0) return;
    const path = random.pick(paths);
    const map = model.at(data, path.slice(0, -1));
    const key = newKey(random, map);
    model.refill(map, [...map].map(([each, inside]) => [each === path.at(-1) ? key : each, inside]));
    return { op: 'rename', path, key };
  }
  if (kind === 'copy') {
    const paths = entries();
    const targets = objects();
    if (paths.length === 0 || targets.length === 0) return;
    const path = random.pick(paths);
    const target = random.pick(targets);
    const map = model.at(data, target);
    const key = newKey(random, map);
    map.set(key, model.copy(model.at(data, path)));
    return { op: 'copy', path, to: [...target, key] };
  }
  if (kind === 'deep') {
    // The object and the array on the way are not there yet.
    const paths = objects();
    if (paths.length === 0) return;
    const path = random.pick(paths);
    const map = model.at(data, path);
    const [first, last] = [newKey(random, map), randomKey(random)];
    const step = { op: 'put', path: [...path, first, 0, last], value: randomScalar(random, language) };
    map.set(first, [new Map([[last, step.value]])]);
    return step;
  }
  return randomMove(random, data, entries());
}

function put(data, step) {
  const container = model.at(data, step.path.slice(0, -1));
  const key = step.path.at(-1);
  const old = model.at(data, step.path);
  const value = model.copy(step.value);
  // An object that stays keeps the order of its keys, inside too.
  if (Array.isArray(container)) container[key] = merged(old, value);
  else container.set(key, merged(old, value));
  return step;
}

// The order of the keys that a change of the text gives. The keys that are new come last.
function merged(old, value) {
  if (!(old instanceof Map && value instanceof Map)) return value;
  const result = new Map();
  for (const [key, each] of old) if (value.has(key)) result.set(key, merged(each, value.get(key)));
  for (const [key, each] of value) if (!old.has(key)) result.set(key, each);
  return result;
}

function placeKey(map, key, value, where, near) {
  const entries = [...map].filter(([each]) => each !== key);
  const index = entries.findIndex(([each]) => each === near) + (where === 'after' ? 1 : 0);
  entries.splice(index, 0, [key, model.copy(value)]);
  model.refill(map, entries);
}

function randomMove(random, data, paths) {
  if (paths.length === 0) return;
  const path = random.pick(paths);
  const value = model.removeAt(data, path);
  // A place that looks as if it was inside the entry that moves is refused, as in a JSON Patch.
  const containers = pathsWhere(data, (each, other) => model.isContainer(each) && !isPrefix(path, [...other, 0]));
  const target = random.pick(containers);
  const container = model.at(data, target);
  const step = { op: 'move', path };
  if (Array.isArray(container)) {
    const index = random.below(container.length + 1);
    container.splice(index, 0, value);
    step.to = [...target, index];
    return step;
  }
  if (container.size > 0 && random.chance(0.15)) {
    // Over a member that is there: this one keeps its place.
    const key = random.pick([...container.keys()]);
    container.set(key, value);
    step.to = [...target, key];
    return step;
  }
  // A move to the same path changes nothing, and is not made here.
  let key = newKey(random, container);
  while (key === path.at(-1) || container.has(key)) key += 'x';
  step.to = [...target, key];
  if (container.size > 0 && random.chance(0.4)) {
    const near = random.pick([...container.keys()]);
    const where = random.pick(['before', 'after']);
    step[where] = near;
    placeKey(container, key, value, where, near);
    return step;
  }
  container.set(key, value);
  return step;
}
