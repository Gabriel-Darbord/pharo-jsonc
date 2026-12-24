"
I check what a reader understands of a broken text, and the problems it finds.
"
Class {
	#name : 'JSONCBrokenTextTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests-Reading',
	#package : 'JSONC-Tests',
	#tag : 'Reading'
}

{ #category : 'asserting' }
JSONCBrokenTextTest >> assert: aString means: aValue problems: aCollection [
	"Each problem is a place in the text and what was expected there."

	| tree |
	tree := JSONCReader jsonc brokenTreeOf: aString.
	self assert: tree value equals: aValue.
	self assert: (tree problems collect: [ :each | each start -> each expected ] as: Array) equals: aCollection
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testCommentThatStops [

	self assert: '[1] /* a' means: #( 1 ) problems: { (5 -> '*/ before the end of the text') }
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testEveryBeginningIsUnderstood [
	"Cut a text at each of its characters: the reader always answers a tree, and its places are in the text."

	| text |
	text := '{ // one
  "a": [1, -2.5e+3, {"b\u0041": null}], /* two */ "c": "d\n", "e": true }'.
	0 to: text size do: [ :size |
			| tree |
			tree := JSONCReader jsonc brokenTreeOf: (text first: size).
			self assert: tree problems isEmpty equals: size = text size.
			tree problems do: [ :each | self assert: (each start between: 1 and: size + 1) ].
			tree value ]
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testGoodTextHasNoProblem [

	self assert: '[1, 2,] // fine' means: #( 1 2 ) problems: #(  )
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testMissingColon [

	self assert: '{"a" [1]}' means: (OrderedDictionary with: 'a' -> #( 1 )) problems: { (6 -> 'a colon after the key') }.
	self assert: '{"a", "b": 2}' means: (OrderedDictionary with: 'b' -> 2) problems: { (5 -> 'a colon after the key') }
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testMissingComma [

	self assert: '[1 2]' means: #( 1 2 ) problems: { (4 -> 'a comma or ]') }.
	self assert: '{"a": 1 "b": 2}' means: (OrderedDictionary with: 'a' -> 1 with: 'b' -> 2) problems: { (9 -> 'a comma or }') }
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testMissingValue [

	self assert: '{"a": , "b": 2}' means: (OrderedDictionary with: 'b' -> 2) problems: { (7 -> 'a value') }.
	self assert: '[1, , 2]' means: #( 1 2 ) problems: { (5 -> 'a value') }
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testNoValue [

	self assert: '' means: nil problems: { (1 -> 'a value') }.
	self assert: '// a' means: nil problems: { (5 -> 'a value') }
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testOtherLanguageIsUnderstood [
	"A tree of JSON still has the comments and the keys without quotes."

	| tree |
	tree := JSONCReader json brokenTreeOf: '{a: ''x'', /* c */}'.
	self assert: tree value equals: (OrderedDictionary with: 'a' -> 'x').
	self assert: tree comments size equals: 1.
	self
		assert: (tree problems collect: #kind as: Array)
		equals: #( #keyNotQuoted #doubleQuotesExpected #trailingComma #commentNotAllowed )
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testStringThatStops [
	"The quote is expected at the end of the line. The next line is read as usual."

	self
		assert: '["a,
2]'
		means: #( 'a,' 2 )
		problems: {
				(5 -> 'a closing quote on the same line').
				(6 -> 'a comma or ]') }
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testTextThatStops [

	self
		assert: '{"a": [1, {"b": 2'
		means: (OrderedDictionary with: 'a' -> {
					 1.
					 (OrderedDictionary with: 'b' -> 2) })
		problems: {
				(18 -> '} before the end of the text').
				(18 -> '] before the end of the text').
				(18 -> '} before the end of the text') }
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testWrongBracket [

	| tree |
	tree := JSONCReader jsonc brokenTreeOf: '{"a": [1, 2}, "b": 3}'.
	self assert: (tree value at: 'a') equals: #( 1 2 ).
	self assert: tree problems first start equals: 12
]
