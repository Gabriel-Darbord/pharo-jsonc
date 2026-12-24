# Tests and checks

## SUnit

Load the group `Tests`, and run the packages `JSONC-Tests`, `JSONC-Inspector-Tests` and `JSONC-JSONPath-Tests`. Or run all of it in a new image, which the script downloads:

```sh
PHARO_VM=/path/to/pharo PHARO_VERSION=14 scripts/check --unit
```

## Comparison with other programs

Without `--unit`, the script also compares the library with other programs. It needs Node.js. The programs are in the directory `checks`, and nothing of it is needed to use the library. They write requests to a file, the image answers them, and they judge the answers.

| Check | What it compares |
|---|---|
| `suites` | [JSONTestSuite](https://github.com/nst/JSONTestSuite) and [json5-tests](https://github.com/json5/json5-tests): each file is read or refused, and gives the value that the `json5` package gives |
| `jsonc-parser-read`, `-edit`, `-format` | The cases in the tests of [jsonc-parser](https://github.com/microsoft/node-jsonc-parser), which a script takes out of their source |
| `edits` | Random edits of settings files from public repositories, and of random texts. The values must be right, and each comment that stays must belong to the same entry as before |
| `patches` | Random conversions between two values. [fast-json-patch](https://github.com/Starcounter-Jack/JSON-Patch) applies each patch |
| `format` | A second format changes nothing, and values and comments stay. After a format of one value, the document can show another indentation: then the same formatter must change nothing |
| `bytes` | Reading and writing gives the same bytes, also with a byte order mark and mixed line ends |
| `faults` | A fault in the library is found |

`node kill.mjs` kills the image while it saves a file, many times. The file must be complete after each kill.

The script also runs the examples of this documentation, also with `--unit`. The class `JSONCExamples` says how.

After each random edit, the reference library reads the new text. It must find the value that the same edit gives on plain data. All the text outside the place of the edit must be the same, and each comment that should stay must be there once, in the same order. The scanner of jsonc-parser finds the comments, so a fault of this library cannot hide itself.

`checks/files.json` and `checks/suites.json` name the files, each at a commit. They are downloaded and are not in this repository.

To run one check, with an image that has the group `Checks`:

```sh
cd checks
npm ci
node fetch.mjs
PHARO_VM=/path/to/pharo PHARO_IMAGE=/path/to/some.image node run.mjs edits
```

`SEED=2` makes other random texts, edits and values. `SHOW=20` prints more failures.

## JSON that the standard leaves open

JSONTestSuite has files that a reader can accept or refuse. [`checks/undecided.json`](../checks/undecided.json) has the answer of this library to each one, with the reason. In short:

- A number that is too large for a float is refused. One that is too small is read as zero.
- An integer of any size is read, and is exact.
- Half of a surrogate pair in an escape is read.
- Bytes that are not UTF-8, and UTF-16, are refused.
- A byte order mark is read, and so are 500 arrays inside each other.

## Differences with jsonc-parser

[`checks/differences.json`](../checks/differences.json) has each case where this library does something else, with the reason. A difference that is not there makes the check fail, and so does one that is there and no longer happens. In short:

- In a broken text, the two do not always agree on where an entry ends.
- New text looks like its neighbours. In jsonc-parser it follows options.
- An index after the end of an array is an error.
- When the last entry goes away, the one before keeps a comma only if the array had a comma at its end.
