# Read a text

```smalltalk
JSONCReader json read: '[1, 2.5, true, null]'. "#(1 2.5 true nil)"
JSONCReader jsonc read: '[1, 2, /* three */]'. "#(1 2)"
JSONCReader json5 read: '[+1, .5, 0xFF, ''text'']'. "#(1 0.5 255 'text')"
```

`readFile:` reads a file, and `readUTF8:` reads bytes. To know the places of the values in the text, or to edit, use a [document](editing.md).

## The languages

| Reader | Language |
|---|---|
| `JSONCReader json` | [RFC 8259](https://www.rfc-editor.org/rfc/rfc8259.html), and nothing else |
| `JSONCReader jsonc` | JSON with `//` and `/* */` comments. A comma can follow the last entry |
| `JSONCReader on: JSONCLanguage jsoncWithoutTrailingCommas` | JSON with comments, where this comma is an error |
| `JSONCReader json5` | [JSON5](https://spec.json5.org) |

JSON with comments has no standard. Some programs accept a comma after the last entry and others do not, so there are two languages.

## The values

| JSON | Pharo |
|---|---|
| object | an `OrderedDictionary`, with its keys in the order of the text |
| array | an `Array` |
| string | a `String` |
| number without a point and without an exponent | an integer, which is always exact |
| other number | the `Float` that is nearest |
| `null` | `nil` |

Details:

- `-0` is the float -0.0. An integer has no negative zero.
- **A key that is there twice has its last value**, as in JavaScript.
- **A number that is too large for a float is an error**, such as `1e999`. JavaScript reads it as infinity.
- An escape can hold a half of a surrogate pair, such as `\ud800`. It becomes one character. The writer makes an escape of it again.
- A byte order mark can start a text.
- A file must be in UTF-8. Bytes that are not UTF-8 are an error.

## Options

For a text from somebody you do not know, set limits:

```smalltalk
reader := JSONCReader json
	maximumSize: 1000000;
	maximumDepth: 50;
	refuseDuplicateKeys;
	yourself.
[ reader read: '{"a": 1, "a": 2}' ]
	on: JSONCParseError
	do: [ :error | error messageText ]. "Expected another key: this object already has 'a', at line 1, column 10"
```

- `maximumDepth:` says how many arrays and objects can be inside each other. Without it, the limit is 1000. A deeper text is an error and never stops the image. You can set a much higher limit.
- `maximumSize:` counts the characters of a string or the bytes of a file. Without it there is no limit.
- `maximumNumberLength:` counts the characters of a number. Without it, the limit is 1000. The time to read a number grows faster than its length.
- `refuseDuplicateKeys` makes an error of a key that is there twice.
- `readLargeNumbersAsInfinity` reads `1e999` as infinity.

## Errors

A reader stops at the first problem with a `JSONCParseError`. Its message says what was expected, the line and the column.

An editor or a tool often needs more: every problem, and the value of what is right.

```smalltalk
tree := JSONCReader jsonc brokenTreeOf: '{"a": [1 2], "b": tru}'.
tree problems size. "2"
tree problems first messageText. "Expected a comma or ]"
tree problems first column. "10"
(tree value at: 'a'). "#(1 2)"
```

A problem has a `kind`, a `line`, a `column`, a `start` and a `stop`. The column counts characters. Editors that use the Language Server Protocol count UTF-16 units: ask for `utf16Column`.

A number that is too large or too long is a problem in this list, and it is no value. With `refuseDuplicateKeys`, a key that is there twice is a problem too, and its last value counts. Only two limits are still an error, as the reader stops there: `maximumDepth:` and `maximumSize:`.

The reader finds all of this when it reads the text. So a document or a tree without a problem always has a value. A document with `1e999` in it is an error for `fromString:` too. To edit such a text, use a reader with `readLargeNumbersAsInfinity`.

## The places

A tree knows where each value is. The first character of the text is 1.

```smalltalk
tree := JSONCReader jsonc treeOf: '{"ports": [80, 443]} // public'.
node := tree nodeAt: #( 'ports' 2 ) ifAbsent: [ nil ].
node start. "16"
node text. "443"
node path. "#('ports' 2)"
(tree comments first textIn: tree text). "// public"
```
