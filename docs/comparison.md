# Comparison with other projects

## In Pharo

**[NeoJSON](https://github.com/svenvc/NeoJSON) and STONJSON** (a part of [STON](https://github.com/svenvc/ston), in every Pharo image) read and write JSON. Use them when:

- the text is plain JSON,
- a program writes it, so that no person cares about the order of the keys and the layout,
- for NeoJSON, you want objects of your own classes, or to read a long stream one value at a time.

Both read a text into values, and write a new text from values. What a person put in the text and is no value is lost. This library is for this case. The differences when reading:

| | This library | NeoJSON and STONJSON |
|---|---|---|
| Comments | read, and kept by an edit | an error. STON has `STONCStyleCommentsSkipStream`, which takes them out before |
| A comma after the last entry | read in two of the languages | an error |
| Order of the keys | kept | a `Dictionary` has none. NeoJSON can use another class |
| Text after the value, such as `[1] 2` | an error | not read, so that the next value can be read from the same stream |
| A zero before a number, such as `01` | an error, as RFC 8259 says | 1 |
| `1e999` | an error, or infinity | an integer with 1000 digits |
| Errors | the line, the column and what was expected. All of them if asked | the first one |

**[JSONSchema](https://github.com/ApptiveGrid/JSONSchema)** checks values against a schema. It works on values that a reader answered, so it goes together with this library.

**[gt4json](https://github.com/feenkcom/gt4json)** has tools for JSON in Glamorous Toolkit, and works with the values of NeoJSON.

**[pharo-toml](https://github.com/Gabriel-Darbord/pharo-toml)** does for TOML what this library does for JSON. The documents of both have similar messages.

## In other languages

[jsonc-parser](https://github.com/microsoft/node-jsonc-parser) for JavaScript is the parser of Visual Studio Code. It also edits by path and formats. The checks of this library compare with it. The main difference is what happens to comments, as jsonc-parser has no rule to say which ones belong to an entry. When version 3.3.1 takes this `a` away, the comment about `b` goes too:

```jsonc
{
  // about a
  "a": 1,
  // about b
  "b": 2
}
```

And when the last entry goes away, a comment on its line stays, and is then on the line of the entry before.
