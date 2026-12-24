"
I check the Pharo objects a reader makes: numbers, strings, keys, and the limits.
"
Class {
	#name : 'JSONCValueTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests-Reading',
	#package : 'JSONC-Tests',
	#tag : 'Reading'
}

{ #category : 'tests' }
JSONCValueTest >> testATreeWithoutAProblemHasAValue [
	"So the limits are checked with the text, not later."

	| reader |
	reader := JSONCReader json5
		          refuseDuplicateKeys;
		          maximumNumberLength: 400;
		          yourself.
	self should: [ reader treeOf: '{a: 1, "a": 2}' ] raise: JSONCParseError.
	self should: [ reader treeOf: '1e999' ] raise: JSONCParseError.
	self should: [ reader treeOf: (String new: 401 withAll: $1) ] raise: JSONCParseError.
	self assert: (reader treeOf: (String new: 400 withAll: $1)) value equals: (10 raisedTo: 400) - 1 / 9
]

{ #category : 'tests' }
JSONCValueTest >> testDepth [

	| reader |
	reader := JSONCReader json
		          maximumDepth: 3;
		          yourself.
	self assert: (reader read: '[[[]]]') equals: #( #( #(  ) ) ).
	self
		should: [ reader read: '[[[[]]]]' ]
		raise: JSONCParseError
		whoseDescriptionIncludes: 'at most 3 arrays and objects'
		description: 'Too deep'.
	self should: [ reader brokenTreeOf: '[[[[]]]]' ] raise: JSONCParseError
]

{ #category : 'tests' }
JSONCValueTest >> testEscapes [

	self
		assert: ((JSONCReader read: '"\"\\\/\b\f\n\r\t\u00e9"') collect: #asInteger as: Array)
		equals: #( 34 92 47 8 12 10 13 9 233 ).
	self assert: ((JSONCReader json5 read: '"\x41\v\0\q\''"') collect: #asInteger as: Array) equals: #( 65 11 0 113 39 )
]

{ #category : 'tests' }
JSONCValueTest >> testFloatsAreTheNearestOnes [
	"The first ones are halfway cases, and the last one is the largest float."

	self assert: (JSONCReader read: '9007199254740993.0') equals: 9007199254740992.0.
	self assert: (JSONCReader read: '9007199254740993.00000000000000000001') equals: 9007199254740994.0.
	self assert: (JSONCReader read: '2.2250738585072011e-308') equals: 2.2250738585072011e-308.
	self assert: (JSONCReader read: '4.9e-324') equals: Float fminDenormalized.
	self assert: (JSONCReader read: '1e-400') equals: 0.0.
	self assert: (JSONCReader read: '1.7976931348623157e308') equals: Float fmax
]

{ #category : 'tests' }
JSONCValueTest >> testHexadecimalNumbers [
	"The digit E is no exponent, also at the end of the text."

	#( '0xE' 14 '0xe' 14 '-0xE' -14 '+0XE' 14 '0xFFFFFFFFFFe' 16rFFFFFFFFFFE '0xE5' 229 '0xF' 15 ) pairsDo: [ :text :value |
		self assert: (JSONCReader json5 read: text) equals: value ].
	self assert: (JSONCDocument fromString: '0xE' language: JSONCLanguage json5) value equals: 14.
	self assert: (JSONCReader json5 read: '0x' , (String new: 400 withAll: $E)) equals: (16 raisedTo: 400) - 1 / 15 * 14
]

{ #category : 'tests' }
JSONCValueTest >> testIntegersAreExact [

	self assert: (JSONCReader read: '123456789012345678901234567890') equals: 123456789012345678901234567890.
	self assert: (JSONCReader read: '1.0') class equals: 1.0 class.
	self assert: (JSONCReader read: '1e2') equals: 100.0
]

{ #category : 'tests' }
JSONCValueTest >> testLastDuplicateKeyCounts [

	| object |
	object := JSONCReader read: '{"a": 1, "b": 2, "a": 3}'.
	self assert: object equals: (OrderedDictionary with: 'a' -> 3 with: 'b' -> 2).
	self assert: object keys equals: #( 'a' 'b' )
]

{ #category : 'tests' }
JSONCValueTest >> testLinesInAStringOfJSON5 [

	{
		String lf.
		String cr.
		String crlf.
		(Character value: 16r2028) asString } do: [ :each |
		self assert: (JSONCReader json5 read: ('''a\%b''' copyReplaceAll: '%' with: each)) equals: 'ab' ]
]

{ #category : 'tests' }
JSONCValueTest >> testManyNestedArrays [

	| text |
	text := (String new: 100000 withAll: $[) , (String new: 100000 withAll: $]).
	self should: [ JSONCReader read: text ] raise: JSONCParseError.
	self
		assert: (JSONCReader jsonc
				 maximumDepth: 100000;
				 read: text) size
		equals: 1
]

{ #category : 'tests' }
JSONCValueTest >> testNegativeZero [

	self assert: (JSONCReader read: '[-0, -0.0, 0]') printString equals: #( -0.0 -0.0 0 ) printString
]

{ #category : 'tests' }
JSONCValueTest >> testNumberLength [

	| reader |
	reader := JSONCReader json
		          maximumNumberLength: 5;
		          yourself.
	self assert: (reader read: '12345') equals: 12345.
	self should: [ reader read: '123456' ] raise: JSONCParseError
]

{ #category : 'tests' }
JSONCValueTest >> testNumberTooLarge [

	self
		should: [ JSONCReader read: '[1e999999999999]' ]
		raise: JSONCParseError
		whoseDescriptionIncludes: 'a number that a float can hold, at line 1, column 2'
		description: 'Too large'.
	self
		assert: (JSONCReader jsonc
				 readLargeNumbersAsInfinity;
				 read: '[1e400, -1e400]')
		equals: {
				Float infinity.
				Float infinity negated }
]

{ #category : 'tests' }
JSONCValueTest >> testObjectsKeepTheirOrder [

	| object |
	object := JSONCReader read: '{"z": 1, "a": 2, "m": 3}'.
	self assert: object class equals: OrderedDictionary.
	self assert: object keys equals: #( 'z' 'a' 'm' )
]

{ #category : 'tests' }
JSONCValueTest >> testReadFile [

	| file |
	file := FileSystem memory / 'settings.json'.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: #[ 16rEF 16rBB 16rBF 34 195 169 34 ] ].
	self assert: (JSONCReader json readFile: file) equals: (Character value: 233) asString
]

{ #category : 'tests' }
JSONCValueTest >> testRefuseDuplicateKeys [

	self
		should: [
				JSONCReader json
					refuseDuplicateKeys;
					read: '{"a": 1, "\u0061": 3}' ]
		raise: JSONCParseError
		whoseDescriptionIncludes: 'this object already has ''a'', at line 1, column 10'
		description: 'An escape writes the same key'
]

{ #category : 'tests' }
JSONCValueTest >> testSize [

	| reader |
	reader := JSONCReader json
		          maximumSize: 3;
		          yourself.
	self assert: (reader read: '[1]') equals: #( 1 ).
	self should: [ reader read: '[12]' ] raise: JSONCParseError.
	self should: [ reader readUTF8: '[12]' asByteArray ] raise: JSONCParseError
]

{ #category : 'tests' }
JSONCValueTest >> testSmallStringsOfAWideText [

	| wide value |
	wide := (Character value: 16r4E00) asString.
	value := JSONCReader read: ('["\u4e00", "%", "abc"]' copyReplaceAll: '%' with: wide).
	self assert: value equals: {
			wide.
			wide.
			'abc' }.
	self assert: value third class equals: ByteString
]

{ #category : 'tests' }
JSONCValueTest >> testSurrogates [
	"Two halves are one character. Half of a pair stays as it is."

	self assert: (JSONCReader read: '"\ud83d\ude00"') equals: (Character value: 16r1F600) asString.
	self assert: ((JSONCReader read: '"\ud83dx"') collect: #asInteger as: Array) equals: #( 16rD83D 120 ).
	self assert: ((JSONCReader read: '"\ude00\ud83d"') collect: #asInteger as: Array) equals: #( 16rDE00 16rD83D )
]

{ #category : 'tests' }
JSONCValueTest >> testTheLargestNumbers [
	"Without an exponent, only a number with many digits before its point is too large."

	| digits |
	digits := String new: 309 withAll: $1.
	self assert: (JSONCReader read: digits , '.5') equals: digits asInteger asFloat.
	self should: [ JSONCReader read: digits , '1.5' ] raise: JSONCParseError.
	self assert: (JSONCReader read: '1.7976931348623157e308') equals: Float fmax.
	self should: [ JSONCReader read: '1.7976931348623159e308' ] raise: JSONCParseError.
	self assert: (JSONCReader json5 read: '[0xE5, +Infinity]') equals: {
			229.
			Float infinity }
]
