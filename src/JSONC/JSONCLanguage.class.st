"
I say what a text may hold. The one who reads a text chooses me:

- `JSONCLanguage json`: RFC 8259, and nothing else.
- `JSONCLanguage jsonc`: JSON with comments, and with or without a comma after the last entry.
- `JSONCLanguage jsoncWithoutTrailingCommas`: JSON with comments, where that comma is an error.
- `JSONCLanguage json5`: https://spec.json5.org

	JSONCReader read: '[1, 2, /* three */]' language: JSONCLanguage jsonc. ""#(1 2)""
	JSONCReader read: '[1, 2, /* three */]' language: JSONCLanguage json. ""signals JSONCParseError""

Every text of an earlier language in this list is a text of `jsonc` or `json5` too, with the same value.
"
Class {
	#name : 'JSONCLanguage',
	#superclass : 'Object',
	#instVars : [
		'name',
		'allowsComments',
		'allowsTrailingCommas',
		'isJSON5'
	],
	#category : 'JSONC-Reading',
	#package : 'JSONC',
	#tag : 'Reading'
}

{ #category : 'private' }
JSONCLanguage class >> identifierCodeAt: anIndex in: aString [
	"Answer the code of a character or of an escape. A wrong escape is a space, which no identifier has."

	| digits |
	(aString at: anIndex) == $\ ifFalse: [ ^ (aString at: anIndex) asInteger ].
	digits := aString copyFrom: (anIndex + 2 min: aString size + 1) to: (anIndex + 5 min: aString size).
	(digits size = 4 and: [
		 (aString at: anIndex + 1) == $u and: [ digits allSatisfy: [ :each | '0123456789abcdefABCDEF' includes: each ] ] ]) ifFalse: [
		^ 32 ].
	^ Integer readFrom: digits base: 16
]

{ #category : 'testing' }
JSONCLanguage class >> isIdentifier: aString [
	"Answer whether this can be a key without quotes in JSON5: an IdentifierName of ECMAScript 5.1. It can hold escapes such as \u0061."

	| index |
	aString isEmpty ifTrue: [ ^ false ].
	index := 1.
	[ index <= aString size ] whileTrue: [
			| code |
			code := self identifierCodeAt: index in: aString.
			((self isIdentifierStart: code) or: [ index > 1 and: [ self isIdentifierPart: code ] ]) ifFalse: [ ^ false ].
			index := index + ((aString at: index) == $\
				          ifTrue: [ 6 ]
				          ifFalse: [ 1 ]) ].
	^ true
]

{ #category : 'private' }
JSONCLanguage class >> isIdentifierPart: aCode [
	"Answer whether this is one of the characters an identifier has after its first one only. The last two are the zero width joiners."

	| character |
	aCode < 128 ifTrue: [ ^ aCode between: 48 and: 57 ].
	character := Character value: aCode.
	^ (Unicode isNonspacingMark: character) or: [
			  (Unicode isSpacingCombiningMark: character) or: [
					  (Unicode isDecimalDigit: character) or: [
						  (Unicode isConnectorPunctuation: character) or: [ aCode == 16r200C or: [ aCode == 16r200D ] ] ] ] ]
]

{ #category : 'private' }
JSONCLanguage class >> isIdentifierStart: aCode [

	| character |
	(aCode between: 97 and: 122) ifTrue: [ ^ true ].
	(aCode between: 65 and: 90) ifTrue: [ ^ true ].
	(aCode == 36 or: [ aCode == 95 ]) ifTrue: [ ^ true ]. "$ and _"
	aCode < 128 ifTrue: [ ^ false ].
	character := Character value: aCode.
	^ (Unicode isLetter: character) or: [ Unicode isLetterNumber: character ]
]

{ #category : 'instance creation' }
JSONCLanguage class >> json [
	"RFC 8259."

	^ self new
		  initializeName: 'JSON'
		  comments: false
		  trailingCommas: false
		  json5: false
]

{ #category : 'instance creation' }
JSONCLanguage class >> json5 [
	"https://spec.json5.org"

	^ self new
		  initializeName: 'JSON5'
		  comments: true
		  trailingCommas: true
		  json5: true
]

{ #category : 'instance creation' }
JSONCLanguage class >> jsonc [
	"JSON with comments, with or without a comma after the last entry."

	^ self new
		  initializeName: 'JSON with comments'
		  comments: true
		  trailingCommas: true
		  json5: false
]

{ #category : 'instance creation' }
JSONCLanguage class >> jsoncWithoutTrailingCommas [
	"JSON with comments. A comma after the last entry is an error."

	^ self new
		  initializeName: 'JSON with comments, without trailing commas'
		  comments: true
		  trailingCommas: false
		  json5: false
]

{ #category : 'testing' }
JSONCLanguage >> allowsComments [

	^ allowsComments
]

{ #category : 'testing' }
JSONCLanguage >> allowsTrailingCommas [

	^ allowsTrailingCommas
]

{ #category : 'initialization' }
JSONCLanguage >> initializeName: aString comments: aBoolean trailingCommas: anotherBoolean json5: yetAnotherBoolean [

	name := aString.
	allowsComments := aBoolean.
	allowsTrailingCommas := anotherBoolean.
	isJSON5 := yetAnotherBoolean
]

{ #category : 'testing' }
JSONCLanguage >> isJSON5 [

	^ isJSON5
]

{ #category : 'accessing' }
JSONCLanguage >> name [

	^ name
]

{ #category : 'printing' }
JSONCLanguage >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: name;
		nextPut: $)
]
