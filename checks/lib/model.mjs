// Plain data that keeps the order of every key: a Map, an array or a scalar.
export function fromTree(node) {
  if (node.type === 'array') return node.entries.map(entry => fromTree(entry.value));
  if (node.type === 'object') return new Map(node.entries.map(entry => [entry.key, fromTree(entry.value)]));
  return node.value;
}

export function fromPlain(value) {
  if (Array.isArray(value)) return value.map(fromPlain);
  if (value !== null && typeof value === 'object') return new Map(Object.entries(value).map(([key, each]) => [key, fromPlain(each)]));
  return value;
}

export function toPlain(model) {
  if (Array.isArray(model)) return model.map(toPlain);
  if (model instanceof Map) return Object.fromEntries([...model].map(([key, each]) => [key, toPlain(each)]));
  return model;
}

// JSON5 text. A plain object would put the keys that look like numbers first.
export function toText(model) {
  if (Array.isArray(model)) return `[${model.map(toText).join()}]`;
  if (model instanceof Map) return `{${[...model].map(([key, each]) => `${JSON.stringify(key)}:${toText(each)}`).join()}}`;
  return typeof model === 'number' && !Number.isFinite(model) ? String(model) : JSON.stringify(model);
}

export function copy(model) {
  if (Array.isArray(model)) return model.map(copy);
  if (model instanceof Map) return new Map([...model].map(([key, each]) => [key, copy(each)]));
  return model;
}

export const isContainer = model => Array.isArray(model) || model instanceof Map;

export function same(one, other, ordered = true) {
  if (Array.isArray(one)) {
    return Array.isArray(other) && one.length === other.length && one.every((each, index) => same(each, other[index], ordered));
  }
  if (one instanceof Map) {
    if (!(other instanceof Map) || one.size !== other.size) return false;
    if (ordered) {
      const keys = [...other.keys()];
      if (![...one.keys()].every((key, index) => key === keys[index])) return false;
    }
    return [...one].every(([key, each]) => other.has(key) && same(each, other.get(key), ordered));
  }
  return Object.is(one, other);
}

export const at = (model, path) => path.reduce((inside, key) => (Array.isArray(inside) ? inside[key] : inside.get(key)), model);

// Give a Map a new order or new keys, in place.
export function refill(map, entries) {
  map.clear();
  for (const [key, value] of entries) map.set(key, value);
}

export function removeAt(model, path) {
  const container = at(model, path.slice(0, -1));
  const key = path.at(-1);
  if (Array.isArray(container)) return container.splice(key, 1)[0];
  const value = container.get(key);
  container.delete(key);
  return value;
}

// Every path to a value, the root first.
export function pathsOf(model, path = [], found = []) {
  found.push(path);
  if (Array.isArray(model)) model.forEach((each, index) => pathsOf(each, [...path, index], found));
  if (model instanceof Map) model.forEach((each, key) => pathsOf(each, [...path, key], found));
  return found;
}
