# Edit what a JSONPath selects

This is an optional part. It uses [pharo-jsonpath](https://github.com/Gabriel-Darbord/pharo-jsonpath) to find the places:

```smalltalk
Metacello new
	baseline: 'JSONC';
	repository: 'github://Gabriel-Darbord/pharo-jsonc:main/src';
	load: 'Matching'
```

```smalltalk
document := JSONCDocument fromString: '[
  { "name": "Ann", "old": false }, // the first one
  { "name": "Bob", "old": true } // left in May
]'.
document replaceMatching: '$[*].name' using: [ :node | node value asUppercase ].
document removeMatching: '$[?@.old == true]'.
document contents
```

The text is now:

```jsonc
[
  { "name": "ANN", "old": false } // the first one
]
```

| Message | What it does |
|---|---|
| `nodesMatching: path` | Answers the places in the text |
| `removeMatching: path` | Takes the matches away, with their comments |
| `replaceMatching: path with: value` | Puts this value at each match |
| `replaceMatching: path using: aBlock` | Puts what the block answers for each node, which has a `value` and a `path` |
| `applyEdit: aJSONPathEdit` | Makes several of these changes together |

A path is a string or a `JSONPath`. A path that selects nothing changes nothing.

[The rules of pharo-jsonpath](https://github.com/Gabriel-Darbord/pharo-jsonpath/blob/main/docs/edits.md) apply: all the changes happen or none, and two changes of the same place are an error. In a JSONPath the first index is 0. In the `path` of a place in a document it is 1.
