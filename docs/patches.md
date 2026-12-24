# Patches

## Apply a JSON Patch

```smalltalk
document := JSONCDocument fromString: '{"a": [1, 2] /* two */, "b": true}'.
document applyPatch: (JSONCReader json read: '[
	{"op": "add", "path": "/a/-", "value": 3},
	{"op": "remove", "path": "/b"}]').
document contents. "{""a"": [1, 2, 3] /* two */}"
```

This is [RFC 6902](https://www.rfc-editor.org/rfc/rfc6902.html), with its six operations. **The patch works completely or not at all**: when an operation fails, such as a `test`, you get a `JSONCEditError` and the document stays as it was.

The paths in a patch are pointers of [RFC 6901](https://www.rfc-editor.org/rfc/rfc6901.html). There the first index is 0.

## Apply a JSON Merge Patch

```smalltalk
document := JSONCDocument fromString: '{"a": 1, "b": {"c": 2, "d": 3}}'.
document mergePatch: (JSONCReader json read: '{"a": null, "b": {"c": 5}}').
document contents. "{""b"": {""c"": 5, ""d"": 3}}"
```

This is [RFC 7396](https://www.rfc-editor.org/rfc/rfc7396.html). `null` takes a member away.

## From one value to another

`updateTo:` gives the document a new value, and changes as little of the text as it can. `patchTo:` answers the same change as a patch, and does not touch the document.

```smalltalk
document := JSONCDocument fromString: '["one", /* 2 */ "two", "three"]'.
patch := document patchTo: #( 'one' 'two' 'new' 'three' ).
JSONCWriter write: patch operations language: JSONCLanguage json.
document updateTo: #( 'one' 'two' 'new' 'three' ).
document contents. "[""one"", /* 2 */ ""two"", ""new"", ""three""]"
```

An array is compared element by element, to find the elements that stayed. For two long arrays with almost nothing in common, this would take too long, so the library then compares the elements at the same index.
