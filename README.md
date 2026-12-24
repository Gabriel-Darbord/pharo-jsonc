# JSON with comments for Pharo

[![Pharo 13-15](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-jsonc/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-jsonc/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

Change one setting in a file that a person wrote, and leave the rest of the file as it is: the comments, the order, the empty lines and the quotes. This library reads, edits, formats and writes three languages:

- JSON, as [RFC 8259](https://www.rfc-editor.org/rfc/rfc8259.html) defines it,
- JSON with comments, the language of the settings of Visual Studio Code and of `tsconfig.json`,
- [JSON5](https://spec.json5.org).

```smalltalk
document := JSONCDocument fromString: '{
  // How wide a tab is
  "editor": { "tabSize": 2, "wrap": true }, // the same for everybody

  "files": ["*.log"]
}'.
document at: #( 'editor' 'tabSize' ) put: 4.
document at: #( 'files' 2 ) put: '*.tmp'.
document contents
```

The text is now:

```jsonc
{
  // How wide a tab is
  "editor": { "tabSize": 4, "wrap": true }, // the same for everybody

  "files": ["*.log", "*.tmp"]
}
```

With a file, use `JSONCDocument fromFile: 'settings.json' asFileReference`, then `document save`. The file always holds the old text or the new one, even when the image dies during the save.

## Load it

In Pharo 13 or later:

```smalltalk
Metacello new
	baseline: 'JSONC';
	repository: 'github://Gabriel-Darbord/pharo-jsonc:main/src';
	load
```

This loads the library and its page in the inspector. It loads no other project. Other groups:

- `load: 'Core'` loads the library alone.
- `load: 'Matching'` also loads [pharo-jsonpath](https://github.com/Gabriel-Darbord/pharo-jsonpath), to edit all the places that a JSONPath selects.
- `load: 'Tests'` loads everything with the tests.

## What it does not cover

- It does not make objects of your own classes from JSON. A reader answers dictionaries, arrays, strings, numbers, booleans and `nil`. [NeoJSON](https://github.com/svenvc/NeoJSON) makes objects.
- It reads a whole text at once, not a stream.
- It does not check a document against a JSON Schema. [JSONSchema](https://github.com/ApptiveGrid/JSONSchema) does.
- It does not edit a broken text. It reads one, and says what is wrong and where.
- It does not sort keys, and does not change the text of a comment.

If you only read or write plain JSON, STONJSON, which is in Pharo, or NeoJSON is enough. [The comparison](docs/comparison.md) says more.

## Documentation

- [Read a text](docs/reading.md): the three languages, the values, the limits, broken texts.
- [Edit a document](docs/editing.md): the paths, the operations, and which comments go with an entry.
- [Save a file](docs/saving.md): what a save checks, and what it refuses.
- [Patches](docs/patches.md): JSON Patch and JSON Merge Patch, and the smallest change between two values.
- [Edit what a JSONPath selects](docs/jsonpath.md)
- [Format a text](docs/formatting.md): all of it or a part.
- [Write a new text](docs/writing.md)
- [See a document in the inspector](docs/inspector.md)
- [Performance](docs/performance.md)
- [Comparison with other projects](docs/comparison.md)
- [Tests and checks](docs/checks.md): how to run them, what they compare, and the known differences.
- [Changelog](CHANGELOG.md)

## License

[MIT](LICENSE). The formatter uses the algorithm of [jsonc-parser](https://github.com/microsoft/node-jsonc-parser), whose license is in [`licenses`](licenses/jsonc-parser.txt).
