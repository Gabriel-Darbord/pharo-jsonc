"
I check what each language accepts and refuses, and that an error gives its place and what was expected.
"
Class {
	#name : 'JSONCLanguageTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests-Reading',
	#package : 'JSONC-Tests',
	#tag : 'Reading'
}

{ #category : 'asserting' }
JSONCLanguageTest >> assert: aString in: aLanguage fails: aMessage [

	| message |
	message := [
		           JSONCReader read: aString language: aLanguage.
		           'no error' ]
		           on: JSONCParseError
		           do: [ :error | error messageText ].
	self assert: message equals: aMessage
]

{ #category : 'tests' }
JSONCLanguageTest >> testColumnInUTF16 [
	"An editor that counts as JavaScript does sees a character outside the Basic Multilingual Plane as two."

	| problem |
	problem := (JSONCReader jsonc brokenTreeOf: ('["{1}" x]' format: { (Character value: 16r1F600) asString })) problems first.
	self assert: problem column equals: 6.
	self assert: problem utf16Column equals: 7
]

{ #category : 'tests' }
JSONCLanguageTest >> testComments [

	self
		assert: (JSONCReader jsonc read: '// first
/* second */ [1 /* third */, // fourth
2] // last')
		equals: #( 1 2 )
]

{ #category : 'tests' }
JSONCLanguageTest >> testErrorHasItsPlace [

	[
		JSONCReader read: '{
  "a": 1
  "b": 2
}' ]
		on: JSONCParseError
		do: [ :error |
				self assert: error line equals: 3.
				self assert: error column equals: 3.
				self assert: error position equals: 14.
				self assert: error expected equals: 'a comma or }'.
				^ self ].
	self fail
]

{ #category : 'tests' }
JSONCLanguageTest >> testIdentifiers [

	{
		'a'.
		'$'.
		'_x9'.
		(String with: (Character value: 233)).
		'\u0061b' } do: [ :each | self assert: (JSONCLanguage isIdentifier: each) ].
	#( '' '9a' 'a b' 'a-b' '\u002d' '\u00' '\x61' ) do: [ :each | self deny: (JSONCLanguage isIdentifier: each) ]
]

{ #category : 'tests' }
JSONCLanguageTest >> testJSON [

	self assert: (JSONCReader json read: ' [1, -2.5e3, "a", true, false, null, {}, []] ') equals: {
			1.
			-2500.0.
			'a'.
			true.
			false.
			nil.
			OrderedDictionary new.
			#(  ) }
]

{ #category : 'tests' }
JSONCLanguageTest >> testJSON5Keys [

	self
		assert: (JSONCReader json5 read: '{ a: 1, $b_2: 2, ''c d'': 3, \u0065f: 4, null: 5 }') keys
		equals: #( 'a' '$b_2' 'c d' 'ef' 'null' ).
	self
		assert: '{ \u0020a: 1 }'
		in: JSONCLanguage json5
		fails: 'Expected quotes around a key that is no identifier, at line 1, column 3'.
	self should: [ JSONCReader json5 read: '{ a-b: 1 }' ] raise: JSONCParseError
]

{ #category : 'tests' }
JSONCLanguageTest >> testJSON5Spaces [

	| spaces |
	spaces := #( 9 10 11 12 13 32 16rA0 16r2028 16r2029 16rFEFF 16r2003 ) collect: [ :each | Character value: each ] as: String.
	self assert: (JSONCReader json5 read: spaces , '1' , spaces) equals: 1.
	self should: [ JSONCReader jsonc read: spaces , '1' ] raise: JSONCParseError
]

{ #category : 'tests' }
JSONCLanguageTest >> testJSON5Values [

	self assert: (JSONCReader json5 read: '[+1, .5, 5., 0xfF, -0x10, Infinity, -Infinity, ''a"b'']') equals: {
			1.
			0.5.
			5.0.
			255.
			-16.
			Float infinity.
			Float infinity negated.
			'a"b' }.
	self assert: (JSONCReader json5 read: '-NaN') isNaN
]

{ #category : 'tests' }
JSONCLanguageTest >> testJSONRefusesNumbersOfJSON5 [

	#( '+1' '.5' '5.' '0x1F' 'NaN' 'Infinity' '-Infinity' '-' '1e' '1.e1' ) do: [ :each |
			self should: [ JSONCReader json read: each ] raise: JSONCParseError.
			self should: [ JSONCReader jsonc read: each ] raise: JSONCParseError ]
]

{ #category : 'tests' }
JSONCLanguageTest >> testJSONRefusesTheOthers [

	{
		('[1] // no' -> 'Expected no comment, as this language has none, at line 1, column 5').
		('[/* no */ 1]' -> 'Expected no comment, as this language has none, at line 1, column 2').
		('[1,]' -> 'Expected an entry after the comma, at line 1, column 3').
		('{"a": 1,}' -> 'Expected an entry after the comma, at line 1, column 8').
		('{a: 1}' -> 'Expected a key in double quotes, at line 1, column 2').
		('[''a'']' -> 'Expected double quotes, at line 1, column 2').
		('[01]' -> 'Expected no zero before another digit, at line 1, column 2') } do: [ :each |
		self assert: each key in: JSONCLanguage json fails: each value ]
]

{ #category : 'tests' }
JSONCLanguageTest >> testLinesOfEveryKind [
	"CR LF is one line end, and CR alone is one too."

	| text |
	text := String streamContents: [ :stream |
			        stream
				        nextPutAll: '[';
				        nextPutAll: String crlf;
				        nextPutAll: '1,';
				        nextPutAll: String cr;
				        nextPutAll: '2,';
				        nextPutAll: String lf;
				        nextPutAll: 'x]' ].
	self assert: text in: JSONCLanguage jsonc fails: 'Expected a value, not the word x, at line 4, column 1'
]

{ #category : 'tests' }
JSONCLanguageTest >> testTextWithoutValue [

	self assert: '' in: JSONCLanguage json fails: 'Expected a value, at line 1, column 1'.
	self assert: '// only' in: JSONCLanguage jsonc fails: 'Expected a value, at line 1, column 8'.
	self assert: '1 2' in: JSONCLanguage json fails: 'Expected the end of the text after the value, at line 1, column 3'
]

{ #category : 'tests' }
JSONCLanguageTest >> testTrailingCommas [

	self assert: (JSONCReader jsonc read: '[1, {"a": 2,},]') equals: {
			1.
			(OrderedDictionary with: 'a' -> 2) }.
	self assert: '[1,]' in: JSONCLanguage jsoncWithoutTrailingCommas fails: 'Expected an entry after the comma, at line 1, column 3'.
	self assert: '[,]' in: JSONCLanguage jsonc fails: 'Expected a value, at line 1, column 2'
]
