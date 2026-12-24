# Write a new text

To change a file that exists, use a [document](editing.md). For a new one:

```smalltalk
settings := OrderedDictionary new
	at: 'tabSize' put: 4;
	at: 'rulers' put: #( 80 120 );
	yourself.
JSONCWriter write: settings language: JSONCLanguage json
```

The text is now:

```json
{
  "tabSize": 4,
  "rulers": [
    80,
    120
  ]
}
```

A new text in JSON5 looks like the one of the `json5` package:

```smalltalk
JSONCWriter write: settings language: JSONCLanguage json5
```

The text is now:

```json5
{
  tabSize: 4,
  rulers: [
    80,
    120,
  ],
}
```

## Styles

```smalltalk
style := (JSONCStyle for: JSONCLanguage json) onOneLine.
(JSONCWriter on: style) write: settings. "{""tabSize"": 4, ""rulers"": [80, 120]}"

style := (JSONCStyle for: JSONCLanguage json) compact.
(JSONCWriter on: style) write: settings. "{""tabSize"":4,""rulers"":[80,120]}"
```

A style also has an `indentation:`, a `lineEnd:`, a `colon:` and more. See the comment of `JSONCStyle`.

## Values

The writer takes dictionaries, collections, strings, symbols, numbers, booleans and `nil`. Any other object is a `JSONCWriteError`. To write your own class, give it a method `jsoncWriteOn: aWriter`, which calls the writer with a value of this list:

```smalltalk
JSONCWriter write: { 1/2. #symbol. nil } language: JSONCLanguage json5.
[ JSONCWriter write: { Float nan } language: JSONCLanguage json ]
	on: JSONCWriteError
	do: [ :error | 'JSON has no NaN' ]. "JSON has no NaN"
```

- A fraction becomes the nearest float.
- NaN and the infinities exist only in JSON5.
- A float is written with the fewest digits that give the same float again.
- A collection that holds itself is an error.

To add comments, write the text first, then put them in with your own code, or start from a text that has them: the library has no message to add a comment.
