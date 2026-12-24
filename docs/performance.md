# Performance

The time grows in line with the size of the text. This is one run of the benchmark on Pharo 14 and an Apple laptop, in December 2026. The text is plain JSON: an array of small objects, one entry per line. A text of 10 MB has about 45,000 objects, and one `change:` sets a value in each of them.

| Milliseconds | 1 MB | 2 MB | 4 MB | 10 MB |
| --- | ---: | ---: | ---: | ---: |
| Read values | 32 | 70 | 149 | 465 |
| Read the tree of places | 17 | 38 | 79 | 203 |
| Read, set one value | 47 | 98 | 196 | 560 |
| Read, set a value of each object | 101 | 190 | 514 | 1195 |
| The same, for a text on one line | 85 | 177 | 446 | 1126 |
| Format | 42 | 78 | 160 | 384 |
| Write values | 25 | 43 | 89 | 277 |
| STONJSON: read values | 48 | 101 | 213 | 515 |
| STONJSON: write values | 29 | 60 | 124 | 374 |
| NeoJSON: read values | 43 | 87 | 172 | 441 |
| NeoJSON: write values | 18 | 39 | 75 | 255 |

Run it yourself, on your computer:

```smalltalk
Metacello new
	baseline: 'JSONC';
	repository: 'github://Gabriel-Darbord/pharo-jsonc:main/src';
	load: 'Benchmark'
```

Then print `JSONCBenchmark run`.

## What costs time

- **One edit reads the whole text again.** For many edits of a large text, use `change:`. It reads the text once, for all of them. Its time grows in line with the number of the edits, also when the whole text is on one line.
- `applyPatch:`, `mergePatch:`, `updateTo:` and the edits with a JSONPath work this way already.

## Why the tree does not hold the spaces

A tree holds only the places of the values, the keys and the comments. The spaces, the commas and the colons are found in the text when an edit needs them. The other design, a tree that holds every space, was measured before the choice: for a text of 10 MB it took three times the memory and twice the time to read.

## Depth

The reader calls itself for each array or object inside another one. In Pharo such calls use memory of the image, not a stack of a fixed size. So a text with 100,000 arrays inside each other can be read, when `maximumDepth:` allows it. Without this option, the reader refuses more than 1000 of them.
