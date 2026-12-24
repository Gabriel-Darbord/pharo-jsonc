# Edit a document

A `JSONCDocument` holds a text. Each edit changes the text at one place, and every other character stays the same.

```smalltalk
document := JSONCDocument fromString: '{
  "name": "demo", // shown in the title
  "ports": [80, 443],
  "debug": true
}'.
document at: 'name' put: 'shop'.
document remove: 'debug'.
document contents
```

The text is now:

```jsonc
{
  "name": "shop", // shown in the title
  "ports": [80, 443]
}
```

`fromString:` reads JSON with comments. For another language, use `fromString:language:`. For limits on the text, use `fromString:reader:` with a [reader](reading.md). `fromFile:` reads JSON5 when the name ends with `.json5`. [Save a file](saving.md) says how to write it.

## Paths

A path is an array of keys and indexes, such as `#( 'servers' 1 'port' )`. **The first index is 1**, as everywhere in Pharo. One key or one index can stand for a path of one step. The empty path is the whole value.

## Operations

| Message | What it does |
|---|---|
| `at: path` | Answers the value, in plain Pharo objects |
| `at: path ifAbsent: aBlock` | The same, or the value of the block |
| `includesPath: path` | Answers whether there is a value |
| `at: path put: value` | Sets a value, or adds it at the end of its array or object |
| `at: path put: value before: key` | The same, and places the member. There is also `after:` |
| `at: path insert: value` | Adds an element to an array, before the one at this index |
| `remove: path` | Takes an entry away |
| `rename: path to: key` | Changes a key. The member stays at its place |
| `move: path to: path` | Takes an entry to another place, with its comments |
| `copy: path to: path` | Writes a value a second time, without its comments |

Rules:

- `at:put:` makes the objects and arrays that are missing on the way.
- When the old and the new value are both objects, or both arrays, `at:put:` changes only the entries that are different. The others keep their text and their comments.
- An index after the last one plus one is an error. So is an operation on a path that is not there.
- In a move, the second path is the one after the entry went away. This matters inside one array.
- A move over a key that is there replaces its value, and keeps its place.
- When a key is there twice, its last value counts. An edit of this key takes the other ones away.
- 0 and -0 are different values, as in the [reader](reading.md). Only the `test` of a JSON Patch says that they are equal.
- An error is a `JSONCEditError`, and the document stays as it was.

Each edit answers the changes of the text, as `JSONCTextEdit` objects with a `start`, a `stop` and a `text`. An editor can apply them to its own copy.

## How new text looks

New text looks like the text around it: the indentation, the line ends, the spaces after a colon and in brackets, an array on one line or on several, the comma after the last entry, commas at the start of the lines. In JSON5, it also takes the quotes and the keys without quotes of its neighbours. The quotes of the keys and of the strings can be different. When the text shows only one of the two, new text uses it for both.

## Which comments go with an entry

When an entry goes away or moves, its comments go with it. The rule has four parts:

1. A comment on the line where the entry ends belongs to the entry. But when it is after the comma, and the next entry is on the same line, it belongs to the next entry.
2. The comments above an entry belong to it, when no empty line is between them.
3. A comment on the line of the opening bracket belongs to the array or the object, unless the first entry is on this line too.
4. All other comments belong to nobody, and always stay. For example, the title of a group, with an empty line after it.

```smalltalk
document := JSONCDocument fromString: '{ // settings
  // ---- Network ----

  // The public port
  "port": 80, // needs root
  "host": "localhost"
}'.
document remove: 'port'.
document contents
```

The text is now:

```jsonc
{ // settings
  // ---- Network ----

  "host": "localhost"
}
```

A new value takes away only the comments inside the old one.

An edit never gives a comment to another entry. For this, it can write a comma after a comment, or keep a line end. When `"host"` is added to `{"port": 80 /* needs root */}`, the text becomes `{"port": 80 /* needs root */, "host": "x"}`: with the comma before the comment, the comment would belong to `"host"`.

## Many edits at once

```smalltalk
document := JSONCDocument fromString: '{"a": 1, "b": 2, "c": 3}'.
document change: [ :draft |
	draft remove: 'a'.
	draft rename: 'b' to: 'd'.
	draft at: 'c' put: 4 ].
document contents. "{""d"": 2, ""c"": 4}"
```

The block gets a draft with the same operations. **Either all the changes happen or none.** This is also faster, as each edit alone reads the whole text again.

## Broken texts

`fromBrokenString:` reads a text with errors. You can ask for its `problems` and for its values, but an edit is an error: nobody can say what it means. One case is allowed: a text with no value at all, such as an empty file or one with only comments, can get its first value.
