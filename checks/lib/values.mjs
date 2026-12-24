// Random values and random texts, with comments that hold quotes, commas and brackets.
const WORDS = [
  '', 'a', 'name', 'tab size', 'with "quotes"', "it's", 'back\\slash', '// no comment', '/* none */', 'line\nend', 'tab\t',
  'caf\u00e9', '\ud83d\ude00', 'a\ud83d\ude00b', '\u2028', '{"a": [1, 2]}', 'a,b', 'x: y', '\u0000', 'null', '12', 'ok', 'build', 'target',
];
const KEYS = [
  ...'abcdefgh', 'name', 'version', 'tabSize', 'editor.fontSize', 'with space', 'quo"te', "it's", '\ud83d\ude00', '\u00e9t\u00e9', '$ref', '_x', '', 'a/b', 'm~n',
  '//', 'null', '7', '-',
];

export const randomKey = random => random.pick(KEYS) + (random.chance(0.3) ? random.below(100) : '');

export function randomScalar(random, language) {
  switch (random.below(6)) {
    case 0: return random.chance(0.5);
    case 1: return null;
    case 2: return random.below(1000) - 300;
    case 3: return language === 'json5' && random.chance(0.3) ? random.pick([NaN, Infinity, -Infinity]) : random.pick([1.5, -0.25, 1e21, 1e-7, 123456789012, 0.1, 3.141592653589793]);
    default: return random.pick(WORDS);
  }
}

// A Map, an array or a scalar.
export function randomValue(random, language, depth = 2) {
  const kind = depth > 0 ? random.below(4) : 3;
  if (kind === 0) return Array.from({ length: random.below(4) }, () => randomValue(random, language, depth - 1));
  if (kind === 1) return new Map(Array.from({ length: random.below(4) }, () => [randomKey(random), randomValue(random, language, depth - 1)]));
  return randomScalar(random, language);
}

export class TextWriter {
  constructor(random, language) {
    this.random = random;
    this.language = language;
    this.layout = language === 'json' ? random.pick(['lines', 'line', 'compact', 'mess']) : random.pick(['lines', 'lines', 'line', 'compact', 'mess', 'commas']);
    this.lineEnd = random.pick(['\n', '\n', '\r\n', '\r', 'mixed']);
    this.unit = random.pick(['  ', '    ', '\t', '']);
    this.trailing = language !== 'json' && random.chance(0.4);
    this.comments = language === 'json' ? 0 : random.pick([0, 0.1, 0.4]);
    this.count = 0;
  }

  write(value) {
    const start = this.random.chance(0.1) ? '\uFEFF' : '';
    return start + this.outside() + this.text(value, '') + this.outside() + (this.random.chance(0.5) ? this.end() : '');
  }

  outside() {
    if (this.random.chance(this.comments)) return this.random.chance(0.5) ? this.lineComment() + this.end() : this.blockComment() + this.end();
    return this.random.chance(0.1) ? this.end() : '';
  }

  end() {
    return this.lineEnd === 'mixed' ? this.random.pick(['\n', '\r\n', '\n\n']) : this.lineEnd;
  }

  lineComment() {
    return `// c${++this.count} ${this.random.pick(['', 'it\'s "here"', ', ]', '} /* x', '\ud83d\ude00', 'https://example.org', 'end\\'])}`;
  }

  blockComment() {
    return `/* c${++this.count} ${this.random.pick(['', '"', "'", ', }', '// x', '\ud83d\ude00', 'two\n lines', '**'])} */`;
  }

  // What can be between two tokens, on one line or not.
  gap(indentation, newLine) {
    const { random } = this;
    let text = '';
    if (this.layout === 'mess') {
      for (let count = random.below(3); count > 0; count--) {
        text += random.pick([' ', '  ', '\t', this.end(), this.end() + indentation]);
        if (random.chance(this.comments)) text += random.chance(0.5) ? this.blockComment() : this.lineComment() + this.end() + indentation;
      }
      return text;
    }
    if (!newLine) return random.chance(this.comments / 4) ? ` ${this.blockComment()} ` : this.layout === 'compact' ? '' : ' ';
    if (random.chance(this.comments)) text += ' ' + (random.chance(0.6) ? this.lineComment() : this.blockComment());
    while (random.chance(this.comments)) text += this.end() + (random.chance(0.2) ? this.end() : '') + indentation + (random.chance(0.6) ? this.lineComment() : this.blockComment());
    if (random.chance(0.1)) text += this.end();
    return text + this.end() + indentation;
  }

  text(value, indentation) {
    if (Array.isArray(value)) return this.container('[', ']', value.map(each => inside => this.text(each, inside)), indentation);
    if (value instanceof Map) {
      const members = [...value].map(([key, each]) => inside => {
        const colon = this.layout === 'mess' ? this.gap(inside, false) + ':' + this.gap(inside, false) : this.layout === 'compact' ? ':' : ': ';
        return this.key(key) + colon + this.text(each, inside);
      });
      return this.container('{', '}', members, indentation);
    }
    return this.scalar(value);
  }

  container(open, close, entries, indentation) {
    const inside = indentation + this.unit;
    const newLines = (this.layout === 'lines' || this.layout === 'commas') && this.random.chance(0.85);
    if (entries.length === 0) return open + (this.random.chance(0.7) ? '' : this.gap(indentation, newLines)) + close;
    let text = open;
    entries.forEach((entry, index) => {
      if (this.layout === 'commas' && newLines) text += this.gap(inside, true) + (index > 0 ? ', ' : '') + entry(inside);
      else {
        text += this.gap(inside, newLines) + entry(inside);
        if (index < entries.length - 1 || this.trailing) text += (this.layout === 'mess' ? this.gap(inside, false) : '') + ',';
      }
    });
    return text + this.gap(indentation, newLines) + close;
  }

  key(key) {
    if (this.language === 'json5' && this.random.chance(0.6) && /^[a-z$_][a-z0-9$_]*$/i.test(key)) return key;
    return this.string(key);
  }

  string(string) {
    const text = JSON.stringify(string);
    if (this.language !== 'json5' || this.random.chance(0.5)) return text;
    return "'" + text.slice(1, -1).replaceAll('\\"', '"').replaceAll("'", "\\'") + "'";
  }

  scalar(value) {
    if (typeof value === 'string') return this.string(value);
    if (typeof value === 'number' && !Number.isFinite(value)) return String(value);
    const text = JSON.stringify(value);
    if (typeof value === 'number' && this.random.chance(0.2)) {
      if (Number.isInteger(value) && Math.abs(value) < 1000) return this.language === 'json5' ? this.random.pick([text + '.0', text + '.', text]) : text + '.0';
    }
    return text;
  }
}

export function randomText(random, language) {
  const value = random.chance(0.8)
    ? new Map(Array.from({ length: 1 + random.below(5) }, (_, index) => ['abcde'[index], randomValue(random, language, 3)]))
    : randomValue(random, language, 3);
  return new TextWriter(random, language).write(value);
}
