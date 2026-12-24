Class {
	#name : 'JSONCEditLayoutTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests',
	#package : 'JSONC-Tests'
}

{ #category : 'helpers' }
JSONCEditLayoutTest >> change: aString in: aLanguage with: aBlock gives: anotherString [

	| document |
	document := JSONCDocument fromString: aString language: aLanguage.
	aBlock value: document.
	self assert: document contents equals: anotherString
]

{ #category : 'helpers' }
JSONCEditLayoutTest >> change: aString with: aBlock gives: anotherString [

	self
		change: aString
		in: JSONCLanguage jsonc
		with: aBlock
		gives: anotherString
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testAMovedEntryGetsTheIndentationOfItsPlace [
	"The lines inside a comment stay as they are."

	self
		change: '{
  "a": {
    "b": {
      /* one
      two */
      "c": [
        1
      ]
    }
  }
}'
		with: [ :document | document move: #( 'a' 'b' ) to: 'b' ]
		gives: '{
  "a": {
  },
  "b": {
    /* one
      two */
    "c": [
      1
    ]
  }
}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testANewEntryLooksLikeItsNeighbours [

	self
		change: '{
  "x": [
    { "a": 1, "b": 2 },
    { "a": 3, "b": 4 }
  ]
}'
		with: [ :document |
				document at: #( 'x' 3 ) put: ({
						 (#a -> 5).
						 (#b -> 6) } as: OrderedDictionary) ]
		gives: '{
  "x": [
    { "a": 1, "b": 2 },
    { "a": 3, "b": 4 },
    { "a": 5, "b": 6 }
  ]
}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testANewNameHasTheQuotesOfTheKey [

	self
		change: '{"a": ''x'', ''b'': ["y"]}'
		in: JSONCLanguage json5
		with: [ :document |
				document rename: 'a' to: 'c'.
				document rename: 'b' to: 'it''s' ]
		gives: '{"c": ''x'', ''it\''s'': ["y"]}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testANewNameKeepsTheQuotes [

	self
		change: '{"a": 1, b: 2, ''c'': 3}'
		in: JSONCLanguage json5
		with: [ :document |
				document rename: 'a' to: 'x'.
				document rename: 'b' to: 'y'.
				document rename: 'c' to: 'z' ]
		gives: '{"x": 1, y: 2, ''z'': 3}'.
	self
		change: '{b: "x"}'
		in: JSONCLanguage json5
		with: [ :document | document rename: 'b' to: 'two words' ]
		gives: '{"two words": "x"}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testBeforeAndAfterAnEmptyLine [

	| text |
	text := '{
  "a": 1,

  "b": 2
}'.
	self change: text with: [ :document | document at: 'x' put: 0 before: 'b' ] gives: '{
  "a": 1,

  "x": 0,
  "b": 2
}'.
	self change: text with: [ :document | document at: 'x' put: 0 after: 'a' ] gives: '{
  "a": 1,
  "x": 0,

  "b": 2
}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testCommasAtTheStartOfTheLines [

	| text |
	text := '{ "a": 1
, "b": 2
, "c": 3
}'.
	self change: text with: [ :document | document remove: 'b' ] gives: '{ "a": 1
, "c": 3
}'.
	self change: text with: [ :document | document remove: 'c' ] gives: '{ "a": 1
, "b": 2
}'.
	self change: text with: [ :document | document remove: 'a' ] gives: '{ "b": 2
, "c": 3
}'.
	self change: text with: [ :document | document at: 'd' put: 4 ] gives: '{ "a": 1
, "b": 2
, "c": 3
, "d": 4
}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testCompactTextStaysCompact [

	self
		change: '{"a":1,"b":[1,2]}'
		with: [ :document |
				document at: 'c' put: { (#d -> #( 1 2 )) } asDictionary.
				document remove: 'a' ]
		gives: '{"b":[1,2],"c":{"d":[1,2]}}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testEmptyLinesStay [

	self
		change: '{
  "a": 1,

  "b": 2,

  "c": 3
}'
		with: [ :document | document remove: 'b' ]
		gives: '{
  "a": 1,

  "c": 3
}'.
	self
		change: '{
  "a": 1,
  "b": 2,

  "c": 3
}'
		with: [ :document | document remove: 'a' ]
		gives: '{
  "b": 2,

  "c": 3
}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testOneLineStaysOneLine [

	self
		change: '{ "a": [1,2], "b": {} }'
		with: [ :document |
				document at: #( 'a' 3 ) put: 3.
				document at: #( 'b' 'c' ) put: 1.
				document at: 'd' put: #( 4 5 ) ]
		gives: '{ "a": [1,2,3], "b": { "c": 1 }, "d": [4,5] }'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testQuotesOfJSON5 [

	self
		change: '{
  name: ''x'',
  list: [''a''],
}'
		in: JSONCLanguage json5
		with: [ :document |
				document at: 'other' put: 'it is'.
				document at: 'two words' put: Float nan.
				document at: #( 'list' 2 ) put: 'b' ]
		gives: '{
  name: ''x'',
  list: [''a'', ''b''],
  other: ''it is'',
  ''two words'': NaN,
}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testQuotesOfTheKeysOfJSON5 [
	"The keys and the strings can have different quotes. Without a string to look at, a new one gets the quotes of the keys."

	| add |
	add := [ :document | document at: 'new' put: 'v' ].
	self
		change: '{"a": 1}'
		in: JSONCLanguage json5
		with: add
		gives: '{"a": 1, "new": "v"}'.
	self
		change: '{"a": 1, "b": [true]}'
		in: JSONCLanguage json5
		with: add
		gives: '{"a": 1, "b": [true], "new": "v"}'.
	self
		change: '{"a": ''x''}'
		in: JSONCLanguage json5
		with: add
		gives: '{"a": ''x'', "new": ''v''}'.
	self
		change: '{''a'': "x"}'
		in: JSONCLanguage json5
		with: add
		gives: '{''a'': "x", ''new'': "v"}'.
	self
		change: '{"a": ''x'', "b": 1}'
		in: JSONCLanguage json5
		with: add
		gives: '{"a": ''x'', "b": 1, "new": ''v''}'.
	self
		change: '{a: 1}'
		in: JSONCLanguage json5
		with: add
		gives: '{a: 1, new: ''v''}'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testTabsAndWindowsLineEnds [

	| lines |
	lines := [ :string | (string copyReplaceAll: '>' with: String tab) copyReplaceAll: '|' with: String crlf ].
	self
		change: (lines value: '{|>"a": {|>>"b": 1|>}|}|')
		with: [ :document |
				document at: #( 'a' 'c' ) put: #( 1 ).
				document at: 'd' put: 2 ]
		gives: (lines value: '{|>"a": {|>>"b": 1,|>>"c": [|>>>1|>>]|>},|>"d": 2|}|')
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testTheLastEntryLeavesTheBrackets [

	self
		change: '{
  "a": 1
}'
		with: [ :document | document remove: 'a' ]
		gives: '{
}'.
	self change: '{ "a": 1 }' with: [ :document | document remove: 'a' ] gives: '{ }'.
	self change: '[1]' with: [ :document | document remove: 1 ] gives: '[]'
]

{ #category : 'tests' }
JSONCEditLayoutTest >> testTrailingCommasStayAsTheyAre [

	self
		change: '[
  1,
  2,
]'
		with: [ :document | document at: 3 put: 3 ]
		gives: '[
  1,
  2,
  3,
]'.
	self
		change: '[
  1,
  2,
]'
		with: [ :document | document remove: 2 ]
		gives: '[
  1,
]'.
	self
		change: '[
  1,
  2
]'
		with: [ :document | document remove: 2 ]
		gives: '[
  1
]'
]
