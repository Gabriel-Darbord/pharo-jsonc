"
I write Pharo objects as JSON, JSON with comments or JSON5.

	JSONCWriter write: { 'tabSize' -> 4 } asDictionary language: JSONCLanguage json.
	JSONCWriter write: #( 1 2 ) language: JSONCLanguage json5.
	(JSONCWriter on: (JSONCStyle for: JSONCLanguage json) compact; yourself) write: #( 1 2 ). ""'[1,2]'""

I write dictionaries, collections, strings, numbers, booleans and nil. Everything else is a JSONCWriteError: turn it into one of these first, or give its class a method `jsoncWriteOn:` that calls me.

- A fraction is written as the float nearest to it.
- NaN and the infinities exist in JSON5 only.
- A dictionary keeps its order. Its keys are strings or symbols.
- Half of a surrogate pair is written as an escape, as no file can hold it.
- A collection that holds itself is an error too: nothing is written deeper than `maximumDepth:`, which is 1000 when you do not set it.
"
Class {
	#name : 'JSONCWriter',
	#superclass : 'Object',
	#instVars : [
		'style',
		'maximumDepth',
		'stream',
		'indentation',
		'path'
	],
	#category : 'JSONC-Writing',
	#package : 'JSONC',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
JSONCWriter class >> on: aStyle [

	^ self new
		  style: aStyle;
		  yourself
]

{ #category : 'writing' }
JSONCWriter class >> write: anObject [
	"Answer JSON, one entry per line. It is JSON with comments too."

	^ self write: anObject language: JSONCLanguage json
]

{ #category : 'writing' }
JSONCWriter class >> write: anObject language: aLanguage [

	^ (self on: (JSONCStyle for: aLanguage)) write: anObject
]

{ #category : 'accessing' }
JSONCWriter >> indentation: aString [
	"What is before the line on which the text starts. The lines I add have it too."

	indentation := aString
]

{ #category : 'initialization' }
JSONCWriter >> initialize [

	super initialize.
	maximumDepth := 1000.
	indentation := ''.
	path := OrderedCollection new
]

{ #category : 'accessing' }
JSONCWriter >> maximumDepth: anInteger [

	maximumDepth := anInteger
]

{ #category : 'private' }
JSONCWriter >> mustEscape: aCode [
	"The control characters, half of a surrogate pair, and the two characters that end a line in JavaScript."

	aCode < 32 ifTrue: [ ^ true ].
	aCode < 16r2028 ifTrue: [ ^ false ].
	^ aCode <= 16r2029 or: [ aCode between: 16rD800 and: 16rDFFF ]
]

{ #category : 'private' }
JSONCWriter >> nest: aString do: aBlock [
	"Write the entries between two brackets, and what is before the last bracket."

	| outside |
	outside := indentation.
	indentation := outside , style indentation.
	aBlock value.
	indentation := outside.
	style multiline ifFalse: [ ^ stream nextPutAll: aString ].
	style trailingCommas ifTrue: [ stream nextPut: $, ].
	self startLine
]

{ #category : 'private' }
JSONCWriter >> put: anObject at: aKeyOrIndex [

	path addLast: aKeyOrIndex.
	path size > maximumDepth ifTrue: [ self signal: ('Expected at most {1} collections inside each other' format: { maximumDepth }) ].
	anObject jsoncWriteOn: self.
	path removeLast
]

{ #category : 'visiting' }
JSONCWriter >> putArray: aCollection [

	| index |
	aCollection isEmpty ifTrue: [ ^ stream nextPutAll: '[]' ].
	index := 0.
	stream nextPut: $[.
	self nest: style arrayPadding do: [
			aCollection do: [ :each |
					index := index + 1.
					self startEntry: index padding: style arrayPadding.
					self put: each at: index ] ].
	stream nextPut: $]
]

{ #category : 'visiting' }
JSONCWriter >> putBoolean: aBoolean [

	stream nextPutAll: (aBoolean
			 ifTrue: [ 'true' ]
			 ifFalse: [ 'false' ])
]

{ #category : 'private' }
JSONCWriter >> putEscape: aCode [

	| index |
	stream nextPut: $\.
	index := #( 8 9 10 12 13 ) indexOf: aCode.
	index > 0 ifTrue: [ ^ stream nextPut: ('btnfr' at: index) ].
	stream nextPut: $u.
	stream nextPutAll: (aCode printPaddedWith: $0 to: 4 base: 16) asLowercase
]

{ #category : 'visiting' }
JSONCWriter >> putFloat: aFloat [

	aFloat isFinite ifTrue: [ ^ aFloat printOn: stream base: 10 ].
	style language isJSON5 ifFalse: [ self refuse: aFloat ].
	aFloat isNaN ifTrue: [ ^ stream nextPutAll: 'NaN' ].
	aFloat < 0 ifTrue: [ stream nextPut: $- ].
	stream nextPutAll: 'Infinity'
]

{ #category : 'visiting' }
JSONCWriter >> putInteger: anInteger [

	anInteger printOn: stream base: 10
]

{ #category : 'private' }
JSONCWriter >> putKey: aString [

	aString isString ifFalse: [ self signal: 'Expected a string as a key, not ' , aString printString ].
	(style quotesKeys or: [ (aString includes: $\) or: [ (JSONCLanguage isIdentifier: aString) not ] ])
		ifTrue: [ self putString: aString quote: style keyQuote ]
		ifFalse: [ stream nextPutAll: aString ]
]

{ #category : 'visiting' }
JSONCWriter >> putNull [

	stream nextPutAll: 'null'
]

{ #category : 'visiting' }
JSONCWriter >> putObject: aDictionary [

	| index |
	aDictionary isEmpty ifTrue: [ ^ stream nextPutAll: '{}' ].
	index := 0.
	stream nextPut: ${.
	self nest: style objectPadding do: [
			aDictionary keysAndValuesDo: [ :key :value |
					index := index + 1.
					self startEntry: index padding: style objectPadding.
					self putKey: key.
					stream nextPutAll: style colon.
					self put: value at: key ] ].
	stream nextPut: $}
]

{ #category : 'visiting' }
JSONCWriter >> putString: aString [

	self putString: aString quote: style quote
]

{ #category : 'private' }
JSONCWriter >> putString: aString quote: quote [

	stream nextPut: quote.
	aString do: [ :character |
			(character == quote or: [ character == $\ ])
				ifTrue: [
						stream
							nextPut: $\;
							nextPut: character ]
				ifFalse: [
						(self mustEscape: character asInteger)
							ifTrue: [ self putEscape: character asInteger ]
							ifFalse: [ stream nextPut: character ] ] ].
	stream nextPut: quote
]

{ #category : 'visiting' }
JSONCWriter >> refuse: anObject [

	self signal: ('Expected an object that {1} can hold, not {2},' format: {
				 style language name.
				 (anObject printStringLimitedTo: 60) })
]

{ #category : 'private' }
JSONCWriter >> signal: aString [

	JSONCWriteError signal: aString at: path asArray
]

{ #category : 'private' }
JSONCWriter >> startEntry: anIndex padding: aString [

	anIndex > 1 ifTrue: [ stream nextPut: $, ].
	style multiline ifTrue: [ ^ self startLine ].
	stream nextPutAll: (anIndex > 1
			 ifTrue: [ style commaSpace ]
			 ifFalse: [ aString ])
]

{ #category : 'private' }
JSONCWriter >> startLine [

	stream
		nextPutAll: style lineEnd;
		nextPutAll: indentation
]

{ #category : 'accessing' }
JSONCWriter >> style: aStyle [

	style := aStyle
]

{ #category : 'writing' }
JSONCWriter >> write: anObject [

	^ String streamContents: [ :aStream | self write: anObject on: aStream ]
]

{ #category : 'writing' }
JSONCWriter >> write: anObject on: aStream [

	stream := aStream.
	anObject jsoncWriteOn: self
]

{ #category : 'writing' }
JSONCWriter >> writeKey: aString [
	"Answer the text of a key, with quotes or without."

	^ String streamContents: [ :aStream |
			  stream := aStream.
			  self putKey: aString ]
]
