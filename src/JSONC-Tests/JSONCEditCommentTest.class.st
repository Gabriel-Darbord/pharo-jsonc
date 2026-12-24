Class {
	#name : 'JSONCEditCommentTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests',
	#package : 'JSONC-Tests'
}

{ #category : 'helpers' }
JSONCEditCommentTest >> remove: aPath from: aString gives: anotherString [

	| document |
	document := JSONCDocument fromString: aString.
	document remove: aPath.
	self assert: document contents equals: anotherString
]

{ #category : 'tests' }
JSONCEditCommentTest >> testACommentBeforeAnEmptyLineStays [

	self
		remove: 'b'
		from: '{
  "a": 1,

  // Numbers

  // two
  "b": 2,
  "c": 3
}'
		gives: '{
  "a": 1,

  // Numbers

  "c": 3
}'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testACommentBetweenKeyAndValueMovesToAnArray [

	| document |
	document := JSONCDocument fromString: '{"a": /* one */ 1, "b": []}'.
	document move: 'a' to: #( 'b' 1 ).
	self assert: document contents equals: '{"b": [/* one */ 1]}'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testACommentThatHoldsAQuote [

	self
		remove: 'a'
		from: '{
  "a": 1, // it''s "one", [
  "b": 2 /* " */
}'
		gives: '{
  "b": 2 /* " */
}'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testALineCommentKeepsItsLine [

	| document |
	document := JSONCDocument fromString: '{"a": [1, 2 // two
], "b": [3]}'.
	document move: #( 'a' 2 ) to: #( 'b' 1 ).
	self assert: document comments size equals: 1.
	self assert: (document at: 'b') equals: #( 2 3 )
]

{ #category : 'tests' }
JSONCEditCommentTest >> testANewValueRemovesOnlyTheCommentsInside [

	| document |
	document := JSONCDocument fromString: '{
  // list
  "a": /* here */ [
    1 // one
  ] // end
}'.
	document at: 'a' put: 'x'.
	self assert: document contents equals: '{
  // list
  "a": /* here */ "x" // end
}'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testAPartOfANewContainerKeepsItsComments [

	| document |
	document := JSONCDocument fromString: '[
  "a", // first
  "b", // second
  "c" // third
]'.
	document at: #(  ) put: #( 'a' 'c' 'd' ).
	self assert: document contents equals: '[
  "a", // first
  "c", // third
  "d"
]'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testOnOneLineTheCommaSeparates [

	self remove: 1 from: '[1 /* one */, /* two */ 2]' gives: '[/* two */ 2]'.
	self remove: 2 from: '[1 /* one */, /* two */ 2]' gives: '[1 /* one */]'.
	self remove: 1 from: '[/* one */ 1, 2]' gives: '[2]'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testTheCommentOfTheContainerStays [

	self
		remove: 'a'
		from: '{ // Numbers
  "a": 1,
  "b": 2
}'
		gives: '{ // Numbers
  "b": 2
}'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testTheCommentOnTheLineGoes [

	self
		remove: 'a'
		from: '{
  "a": 1, // one
  "b": 2 // two
}'
		gives: '{
  "b": 2 // two
}'.
	self
		remove: 'b'
		from: '{
  "a": 1, // one
  "b": 2 // two
}'
		gives: '{
  "a": 1 // one
}'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testTheCommentsAboveGo [

	self
		remove: 'b'
		from: '{
  "a": 1,
  // two
  /* and more */
  "b": 2,
  "c": 3
}'
		gives: '{
  "a": 1,
  "c": 3
}'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testTheCommentsAtTheEndStay [

	self
		remove: 'a'
		from: '{
  "a": 1
  // "b": 2
}'
		gives: '{
  // "b": 2
}'
]

{ #category : 'tests' }
JSONCEditCommentTest >> testTheCommentsMoveWithTheEntry [

	| document |
	document := JSONCDocument fromString: '{
  // one
  "a": 1, // 1
  "b": {
    "c": 3
  }
}'.
	document move: 'a' to: #( 'b' 'a' ).
	self assert: document contents equals: '{
  "b": {
    "c": 3,
    // one
    "a": 1 // 1
  }
}'
]
