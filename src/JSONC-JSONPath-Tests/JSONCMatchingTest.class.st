"
I test the edits of a JSONCDocument at the places that a JSONPath selects.
"
Class {
	#name : 'JSONCMatchingTest',
	#superclass : 'TestCase',
	#instVars : [
		'document'
	],
	#category : 'JSONC-JSONPath-Tests',
	#package : 'JSONC-JSONPath-Tests'
}

{ #category : 'tests' }
JSONCMatchingTest >> setUp [

	super setUp.
	document := JSONCDocument fromString: '{
  // Who may come in
  "users": [
    { "name": "Ann", "old": false }, // the first one
    { "name": "Bob", "old": true }, // left in May
    { "name": "Eve", "old": true } // left in June
  ],
  "name": "list"
}' withUnixLineEndings
]

{ #category : 'tests' }
JSONCMatchingTest >> testApplyEditWithSeveralRules [

	document applyEdit: (JSONPathEdit new
			 remove: '$.users[?@.old == true]';
			 replace: '$.name' with: 'new';
			 yourself).
	self assert: document contents equals: '{
  // Who may come in
  "users": [
    { "name": "Ann", "old": false } // the first one
  ],
  "name": "new"
}' withUnixLineEndings
]

{ #category : 'tests' }
JSONCMatchingTest >> testBrokenTextIsNotEdited [

	document := JSONCDocument fromBrokenString: '{"a": 1'.
	self should: [ document removeMatching: '$.a' ] raise: JSONCEditError.
	self assert: document contents equals: '{"a": 1'
]

{ #category : 'tests' }
JSONCMatchingTest >> testConflictChangesNothing [

	| before |
	before := document contents.
	self should: [ document replaceMatching: '$..*' with: 1 ] raise: JSONPathEditConflict.
	self assert: document contents equals: before
]

{ #category : 'tests' }
JSONCMatchingTest >> testEmptyTextHasNoMatch [

	document := JSONCDocument fromBrokenString: '// nothing'.
	self assertEmpty: (document nodesMatching: '$').
	self assertEmpty: (document replaceMatching: '$' with: 1)
]

{ #category : 'tests' }
JSONCMatchingTest >> testInvalidExpression [

	self should: [ document nodesMatching: '$.' ] raise: JSONPathInvalidExpression
]

{ #category : 'tests' }
JSONCMatchingTest >> testNodesMatching [

	| nodes |
	nodes := document nodesMatching: '$.users[?@.old == true].name'.
	self assert: (nodes collect: [ :node | node text ] as: Array) equals: #( '"Bob"' '"Eve"' ).
	self assert: (nodes collect: [ :node | node path ] as: Array) equals: #( #( 'users' 2 'name' ) #( 'users' 3 'name' ) ).
	self assert: (document nodesMatching: '$') first identicalTo: document tree root
]

{ #category : 'tests' }
JSONCMatchingTest >> testNodesMatchingANameThatIsANumber [

	document := JSONCDocument fromString: '{"1": [true], "a/~b": 2}'.
	self assert: ((document nodesMatching: '$[''1''][0]') collect: [ :node | node path ] as: Array) equals: #( #( '1' 1 ) ).
	self assert: ((document nodesMatching: '$[''a/~b'']') collect: [ :node | node text ] as: Array) equals: #( '2' )
]

{ #category : 'tests' }
JSONCMatchingTest >> testNodesMatchingTheLastOfTwoEqualNames [

	document := JSONCDocument fromString: '{"a": 1, "a": 2}'.
	self assert: ((document nodesMatching: '$.a') collect: [ :node | node text ] as: Array) equals: #( '2' )
]

{ #category : 'tests' }
JSONCMatchingTest >> testNothingMatches [

	| before |
	before := document contents.
	self assertEmpty: (document removeMatching: '$.users[?@.name == "Zoe"]').
	self assert: document contents equals: before
]

{ #category : 'tests' }
JSONCMatchingTest >> testRemoveMatching [

	document removeMatching: '$..old'.
	self assert: document contents equals: '{
  // Who may come in
  "users": [
    { "name": "Ann" }, // the first one
    { "name": "Bob" }, // left in May
    { "name": "Eve" } // left in June
  ],
  "name": "list"
}' withUnixLineEndings
]

{ #category : 'tests' }
JSONCMatchingTest >> testRemoveMatchingRoot [

	self should: [ document removeMatching: '$' ] raise: JSONPathRootRemoval
]

{ #category : 'tests' }
JSONCMatchingTest >> testReplaceMatchingUsing [

	document replaceMatching: '$.users[*].name' using: [ :node | node value asUppercase ].
	self assert: (document at: #( 'users' 3 'name' )) equals: 'EVE'.
	self assert: (document contents includesSubstring: '{ "name": "BOB", "old": true }, // left in May')
]

{ #category : 'tests' }
JSONCMatchingTest >> testReplaceMatchingWith [
	"The first one is false already."

	self assert: (document replaceMatching: '$.users[*].old' with: false) size equals: 2.
	self assert: ((document at: 'users') collect: [ :each | each at: 'old' ]) equals: #( false false false )
]
