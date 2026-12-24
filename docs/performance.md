# Performance

The time grows in line with the size of the text. This is one run of the benchmark on Pharo 14 and an Apple laptop, in December 2026. The text is plain JSON: an array of small objects, one entry per line.

| Milliseconds | 1 MB | 2 MB | 4 MB | 10 MB |
| --- | ---: | ---: | ---: | ---: |
| Read values | 31 | 64 | 132 | 453 |
| Read the tree of places | 17 | 34 | 71 | 204 |
| Read, set one value | 41 | 76 | 156 | 534 |
| Format | 47 | 86 | 161 | 449 |
| Write values | 24 | 48 | 95 | 335 |
| STONJSON: read values | 47 | 92 | 190 | 547 |
| STONJSON: write values | 36 | 72 | 145 | 464 |
| NeoJSON: read values | 42 | 80 | 178 | 445 |
| NeoJSON: write values | 21 | 41 | 87 | 288 |

Run it yourself, on your computer:

```smalltalk
Metacello new
	baseline: 'JSONC';
	repository: 'github://Gabriel-Darbord/pharo-jsonc:main/src';
	load: 'Benchmark'
```

Then print `JSONCBenchmark run`.

## What costs time

- **One edit reads the whole text again.** For many edits of a large text, use `change:`. It reads the text once, for all of them.
- `applyPatch:`, `mergePatch:`, `updateTo:` and the edits with a JSONPath work this way already.

## Why the tree does not hold the spaces

A tree holds only the places of the values, the keys and the comments. The spaces, the commas and the colons are found in the text when an edit needs them. The other design, a tree that holds every space, was measured before the choice: for a text of 10 MB it took three times the memory and twice the time to read.

## Depth

The reader calls itself for each array or object inside another one. In Pharo such calls use memory of the image, not a stack of a fixed size. So a text with 100,000 arrays inside each other can be read, when `maximumDepth:` allows it. Without this option, the reader refuses more than 1000 of them.
