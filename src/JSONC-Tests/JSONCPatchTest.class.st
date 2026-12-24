Class {
	#name : 'JSONCPatchTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests',
	#package : 'JSONC-Tests'
}

{ #category : 'helpers' }
JSONCPatchTest >> assert: aString patched: patch gives: expected [

	| document |
	document := JSONCDocument fromString: aString.
	document applyPatch: (JSONCReader json read: patch).
	self assert: document contents equals: expected
]

{ #category : 'helpers' }
JSONCPatchTest >> assert: aString refuses: patch saying: anotherString [

	| document |
	document := JSONCDocument fromString: aString.
	self should: [ document applyPatch: (JSONCReader json read: patch) ] raise: JSONCEditError whoseDescriptionIncludes: anotherString description: 'The patch is refused'.
	self assert: document contents equals: aString
]

{ #category : 'helpers' }
JSONCPatchTest >> operationsFrom: aString to: anotherString [

	| style |
	style := (JSONCStyle for: JSONCLanguage json)
		         compact;
		         yourself.
	^ (JSONCWriter on: style) write: (JSONCPatch from: (JSONCReader json read: aString) to: (JSONCReader json read: anotherString)) operations
]

{ #category : 'tests - make' }
JSONCPatchTest >> testAPatchMadeHereIsAppliedHere [

	| document patch |
	document := JSONCDocument fromString: '{
  // the first
  "a": [1, 2, 3], // numbers
  "b": true
}'.
	patch := document patchTo: (JSONCReader json read: '{"a": [1, 3], "b": false}').
	document applyPatch: patch.
	self assert: document contents equals: '{
  // the first
  "a": [1, 3], // numbers
  "b": false
}'
]

{ #category : 'tests - apply' }
JSONCPatchTest >> testAddOverAMemberReplacesIt [

	self assert: '{"a": 1, "b": 2}' patched: '[{"op": "add", "path": "/a", "value": 3}]' gives: '{"a": 3, "b": 2}'
]

{ #category : 'tests - apply' }
JSONCPatchTest >> testAddsReplacesAndRemoves [

	self
		assert: '{"a": [1, 3], /* two */ "b": 2}'
		patched: '[{"op": "add", "path": "/a/1", "value": 2}, {"op": "add", "path": "/a/-", "value": 4},
			{"op": "replace", "path": "/b", "value": [null]}, {"op": "remove", "path": "/a/0"}]'
		gives: '{"a": [2, 3, 4], /* two */ "b": [null]}'
]

{ #category : 'tests - apply' }
JSONCPatchTest >> testAllOrNothing [

	self
		assert: '{"a": 1}'
		refuses: '[{"op": "replace", "path": "/a", "value": 2}, {"op": "test", "path": "/a", "value": 1}]'
		saying: 'Operation 2 of the patch'
]

{ #category : 'tests - make' }
JSONCPatchTest >> testAnElementInTheMiddle [

	self assert: (self operationsFrom: '[1, 2, 3, 4]' to: '[1, 9, 2, 3, 4]') equals: '[{"op":"add","path":"/1","value":9}]'.
	self assert: (self operationsFrom: '[1, 2, 3, 4]' to: '[1, 3, 4]') equals: '[{"op":"remove","path":"/1"}]'.
	self assert: (self operationsFrom: '[1, {"a": 1, "b": 2}, 3]' to: '[1, {"a": 1, "b": 3}, 3]') equals: '[{"op":"replace","path":"/1/b","value":3}]'
]

{ #category : 'tests - apply' }
JSONCPatchTest >> testEscapesInAPointer [

	self assert: '{"a/b": 1, "m~n": 2}' patched: '[{"op": "remove", "path": "/a~1b"}, {"op": "replace", "path": "/m~0n", "value": 3}]' gives: '{"m~n": 3}'
]

{ #category : 'tests - merge' }
JSONCPatchTest >> testExamplesOfRFC7396 [
	"The table of its appendix A."

	#( '{"a":"b"}' '{"a":"c"}' '{"a":"c"}' '{"a":"b"}' '{"b":"c"}' '{"a":"b","b":"c"}' '{"a":"b"}' '{"a":null}' '{}'
		'{"a":"b","b":"c"}' '{"a":null}' '{"b":"c"}' '{"a":["b"]}' '{"a":"c"}' '{"a":"c"}' '{"a":"c"}' '{"a":["b"]}' '{"a":["b"]}'
		'{"a":{"b":"c"}}' '{"a":{"b":"d","c":null}}' '{"a":{"b":"d"}}' '{"a":[{"b":"c"}]}' '{"a":[1]}' '{"a":[1]}'
		'["a","b"]' '["c","d"]' '["c","d"]' '{"a":"b"}' '["c"]' '["c"]' '{"a":"foo"}' 'null' 'null' '{"a":"foo"}' '"bar"' '"bar"'
		'{"e":null}' '{"a":1}' '{"e":null,"a":1}' '[1,2]' '{"a":"b","c":null}' '{"a":"b"}' '{}' '{"a":{"bb":{"ccc":null}}}' '{"a":{"bb":{}}}' )
		groupsOf: 3
		atATimeDo: [ :original :patch :result |
				| document |
				document := JSONCDocument fromString: original.
				document mergePatch: (JSONCReader json read: patch).
				self assert: (document contents reject: #isSeparator) equals: result ]
]

{ #category : 'tests - merge' }
JSONCPatchTest >> testMergePatch [

	| document |
	document := JSONCDocument fromString: '{
  "a": 1, // one
  // two
  "b": {"c": 2, "d": 3}
}'.
	document mergePatch: (JSONCReader json read: '{"a": null, "b": {"c": null, "d": [null]}, "e": {"f": null}}').
	self assert: document value equals: (JSONCReader json read: '{"b": {"d": [null]}, "e": {}}').
	self assert: (document contents beginsWith: '{
  // two
  "b": {"d": [null]},')
]

{ #category : 'tests - apply' }
JSONCPatchTest >> testMovesCopiesAndTests [

	self
		assert: '{"a": {"b": 1}, "c": []}'
		patched: '[{"op": "test", "path": "/a", "value": {"b": 1.0}}, {"op": "copy", "from": "/a/b", "path": "/c/0"},
			{"op": "move", "from": "/a/b", "path": "/d"}]'
		gives: '{"a": {}, "c": [1], "d": 1}'
]

{ #category : 'tests - make' }
JSONCPatchTest >> testNamesOnlyWhatIsDifferent [

	self
		assert: (self operationsFrom: '{"a": 1, "b": {"c": 2, "d": 3}, "e": 4}' to: '{"a": 1, "b": {"c": 5, "d": 3}, "f": 6}')
		equals: '[{"op":"remove","path":"/e"},{"op":"replace","path":"/b/c","value":5},{"op":"add","path":"/f","value":6}]'
]

{ #category : 'tests - apply' }
JSONCPatchTest >> testRefusesWhatIsNoOperation [

	self assert: '[]' refuses: '[{"op": "join", "path": ""}]' saying: 'Expected add, remove, replace, move, copy or test'.
	self assert: '[]' refuses: '[{"op": "add", "path": "/-"}]' saying: 'Expected the member value'.
	self assert: '[]' refuses: '[1]' saying: 'Expected an object with the member op'
]

{ #category : 'tests - apply' }
JSONCPatchTest >> testRefusesWhatIsNotThere [

	self assert: '{"a": [1]}' refuses: '[{"op": "remove", "path": "/b"}]' saying: '/b'.
	self assert: '{"a": [1]}' refuses: '[{"op": "add", "path": "/a/2", "value": 2}]' saying: '/a/2'.
	self assert: '{"a": [1]}' refuses: '[{"op": "add", "path": "/b/c", "value": 2}]' saying: '/b'.
	self assert: '{"a": [1]}' refuses: '[{"op": "remove", "path": "/a/01"}]' saying: 'not ''01'''.
	self assert: '{"a": [1]}' refuses: '[{"op": "move", "from": "/a", "path": "/a/0"}]' saying: 'Operation 1'
]

{ #category : 'tests - make' }
JSONCPatchTest >> testTheSameValueNeedsNothing [

	self assert: (self operationsFrom: '{"a": 1, "b": [2]}' to: '{"b": [2.0], "a": 1}') equals: '[]'
]

{ #category : 'tests - make' }
JSONCPatchTest >> testUpdatesToAValue [

	| document |
	document := JSONCDocument fromString: '{
  "a": 1, // one
  // two
  "b": {"c": 2}
}'.
	document updateTo: (JSONCReader json read: '{"b": {"c": 3}, "a": 1}').
	self assert: document contents equals: '{
  "a": 1, // one
  // two
  "b": {"c": 3}
}'
]

{ #category : 'tests - apply' }
JSONCPatchTest >> testZeroIsEqualToMinusZero [
	"RFC 6902 compares the numbers by their value."

	self assert: '[0, -0]' patched: '[{"op": "test", "path": "", "value": [-0, 0]}]' gives: '[0, -0]'.
	self assert: '[0]' refuses: '[{"op": "test", "path": "/0", "value": 1}]' saying: 'Expected another value'
]
