# Format a text

```smalltalk
document := JSONCDocument fromString: '{"a":1, // one
      "b":[ 1,2 ]}'.
document format.
document contents
```

The text is now:

```jsonc
{
  "a": 1, // one
  "b": [
    1,
    2
  ]
}
```

A format gives each entry its line. It changes only spaces and line ends. The comments, the commas, the quotes, the numbers and the order stay as they are.

The indentation and the line ends are the ones that the text has already. A line end inside a comment counts only when there is no other. To choose them, give a formatter:

```smalltalk
formatter := JSONCFormatter new
	indentation: String tab;
	lineEnd: String crlf;
	yourself.
document formatWith: formatter.
```

| Option | Without it |
|---|---|
| `indentation:` what each level adds | two spaces |
| `lineEnd:` | a line feed |
| `keepsLines:` true makes no new line and joins none | false |
| `keepsBlankLines:` false takes the empty lines away. With true, several become one | true |
| `endsWithLineEnd:` true adds a line end after the last line, false takes it away | it stays as it is |
| `objectPadding:` and `arrayPadding:` what goes inside brackets on one line | nothing |

## A part

```smalltalk
document := JSONCDocument fromString: '{"a":[ 1 ], "b":  {"c":1}}'.
formatter := JSONCFormatter new keepsLines: true; yourself.
document formatAt: 'b' with: formatter.
document contents. "{""a"":[ 1 ], ""b"":  {""c"": 1}}"
```

`formatAt:` changes nothing outside the value at this path.

For an editor, `formatter editsOf: tree from: start to: stop` answers the changes of the lines of a selection.
