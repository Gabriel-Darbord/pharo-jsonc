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

	self
		assert: aString
		readWith: JSONCReader jsonc
		means: aValue
		problems: aCollection
]

{ #category : 'asserting' }
JSONCBrokenTextTest >> assert: aString readWith: aReader means: aValue problems: aCollection [

	| tree |
	tree := aReader brokenTreeOf: aString.
	self assert: tree value equals: aValue.
	self assert: (tree problems collect: [ :each | each start -> each expected ] as: Array) equals: aCollection
]

{ #category : 'asserting' }
JSONCBrokenTextTest >> assertEveryBeginningOf: aString isUnderstoodBy: aReader [

	0 to: aString size do: [ :size |
			| tree |
			tree := aReader brokenTreeOf: (aString first: size).
			self assert: tree problems isEmpty equals: size = aString size.
			tree problems do: [ :each | self assert: (each start between: 1 and: size + 1) ].
			tree value ]
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testCommentThatStops [

	self assert: '[1] /* a' means: #( 1 ) problems: { (5 -> '*/ before the end of the text') }
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testDuplicateKeysThatAreRefused [
	"The problem is in the list, and the last value counts as usual. Each object has its own keys."

	self
		assert: '{"a": {"a": 1}, "b": 2, "a": 3 "b": 4}'
		readWith: (JSONCReader jsonc
				 refuseDuplicateKeys;
				 yourself)
		means: (OrderedDictionary with: 'a' -> 3 with: 'b' -> 4)
		problems: {
				(25 -> 'another key: this object already has ''a''').
				(32 -> 'a comma or }').
				(32 -> 'another key: this object already has ''b''') }
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testEveryBeginningIsUnderstood [
	"Cut a text at each of its characters: the reader always answers a tree, and its places are in the text."

	self
		assertEveryBeginningOf: '{ // one
  "a": [1, -2.5e+3, {"b\u0041": null}], /* two */ "c": "d\n", "e": true }'
		isUnderstoodBy: JSONCReader jsonc
]

{ #category : 'tests' }
JSONCBrokenTextTest >> testEveryBeginningOfJSON5IsUnderstood [

	self
		assertEveryBeginningOf: '{ // one
  a: [+.5, 5., -0xAE, 0Xe1, 1E5, 2e-3, -Infinity, NaN], ''b\x41\v\0'': "\u0041", c: ''d\
 e'', $f_\u0041: [0xE, ], }'
		isUnderstoodBy: JSONCReader json5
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
JSONCBrokenTextTest >> testNumbersThatAreRefused [
	"They are no values."

	self assert: '[1, 1e999, -2E+400, 1e-999]' means: #( 1 0.0 ) problems: {
			(5 -> 'a number that a float can hold').
			(12 -> 'a number that a float can hold') }.
	self assert: '{"a": 1e999 "b": 2}' means: (OrderedDictionary with: 'b' -> 2) problems: {
			(7 -> 'a number that a float can hold').
			(13 -> 'a comma or }') }.
	self
		assert: '[123456, 12345]'
		readWith: (JSONCReader jsonc
				 maximumNumberLength: 5;
				 yourself)
		means: #( 12345 )
		problems: { (2 -> 'a number of at most 5 characters') }.
	self
		assert: '[1e999]'
		readWith: (JSONCReader jsonc
				 readLargeNumbersAsInfinity;
				 yourself)
		means: { Float infinity }
		problems: #(  )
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
