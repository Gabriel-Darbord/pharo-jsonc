"
I turn the bytes of a file into a string and back, without a loss.

	JSONCUTF8 decode: #[ 91 195 169 93 ]. ""'[é]'""
	JSONCUTF8 encode: '[é]'. ""#[91 195 169 93]""

Bytes that are not UTF-8 are an error with a place. To read a broken file to its end, `decode:onProblem:` tells the problems to a block and keeps each wrong byte as a character between U+DC80 and U+DCFF. No valid text holds one of these, so `encode:` gives the same bytes again.
"
Class {
	#name : 'JSONCUTF8',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'problemBlock'
	],
	#category : 'JSONC-Reading',
	#package : 'JSONC',
	#tag : 'Reading'
}

{ #category : 'converting' }
JSONCUTF8 class >> decode: aByteArray [
	"Signal a JSONCParseError for bytes that are not UTF-8."

	^ self decode: aByteArray onProblem: [ :problem | problem signal ]
]

{ #category : 'converting' }
JSONCUTF8 class >> decode: aByteArray onProblem: aBlock [

	^ self new
		  initializeBytes: aByteArray problemBlock: aBlock;
		  decode
]

{ #category : 'converting' }
JSONCUTF8 class >> encode: aString [

	| size bytes index |
	size := aString inject: 0 into: [ :sum :character | sum + (self sizeOf: character asInteger) ].
	size = aString size ifTrue: [ ^ aString asByteArray ].
	bytes := ByteArray new: size.
	index := 1.
	aString do: [ :character | index := self encode: character asInteger in: bytes at: index ].
	^ bytes
]

{ #category : 'private' }
JSONCUTF8 class >> encode: aCode in: bytes at: index [
	"Answer the index after the character."

	| size lead |
	aCode < 16r80 ifTrue: [
			bytes at: index put: aCode.
			^ index + 1 ].
	(aCode between: 16rDC80 and: 16rDCFF) ifTrue: [
			bytes at: index put: aCode - 16rDC00.
			^ index + 1 ].
	size := self sizeOf: aCode.
	lead := #( 0 16rC0 16rE0 16rF0 ) at: size.
	bytes at: index put: lead + (aCode >> (6 * (size - 1))).
	1 to: size - 1 do: [ :offset | bytes at: index + offset put: 16r80 + (aCode >> (6 * (size - 1 - offset)) bitAnd: 16r3F) ].
	^ index + size
]

{ #category : 'private' }
JSONCUTF8 class >> sizeOf: aCode [
	"A character that stands for a wrong byte becomes this byte again. The other halves of surrogate pairs are no characters of UTF-8."

	aCode < 16r80 ifTrue: [ ^ 1 ].
	aCode < 16r800 ifTrue: [ ^ 2 ].
	aCode < 16rD800 ifTrue: [ ^ 3 ].
	aCode <= 16rDFFF ifTrue: [
			(aCode between: 16rDC80 and: 16rDCFF) ifTrue: [ ^ 1 ].
			^ JSONCError signal: 'Half of a surrogate pair has no UTF-8' ].
	aCode < 16r10000 ifTrue: [ ^ 3 ].
	^ 4
]

{ #category : 'decoding' }
JSONCUTF8 >> codeAt: anIndex [
	"Answer the code of the character that starts at this byte, or -1 when the bytes are wrong. The smallest second byte refuses a character written with too many bytes, and the largest one refuses surrogates and codes after 10FFFF."

	| lead |
	lead := bytes at: anIndex.
	lead < 16r80 ifTrue: [ ^ lead ].
	lead < 16rC2 ifTrue: [ ^ -1 ].
	lead < 16rE0 ifTrue: [
			^ self
				  codeAt: anIndex
				  lead: lead - 16rC0
				  count: 1
				  from: 16r80
				  to: 16rBF ].
	lead < 16rF0 ifTrue: [
			lead = 16rE0 ifTrue: [
					^ self
						  codeAt: anIndex
						  lead: 0
						  count: 2
						  from: 16rA0
						  to: 16rBF ].
			lead = 16rED ifTrue: [
					^ self
						  codeAt: anIndex
						  lead: 16rD
						  count: 2
						  from: 16r80
						  to: 16r9F ].
			^ self
				  codeAt: anIndex
				  lead: lead - 16rE0
				  count: 2
				  from: 16r80
				  to: 16rBF ].
	lead = 16rF0 ifTrue: [
			^ self
				  codeAt: anIndex
				  lead: 0
				  count: 3
				  from: 16r90
				  to: 16rBF ].
	lead < 16rF4 ifTrue: [
			^ self
				  codeAt: anIndex
				  lead: lead - 16rF0
				  count: 3
				  from: 16r80
				  to: 16rBF ].
	lead = 16rF4 ifTrue: [
			^ self
				  codeAt: anIndex
				  lead: 4
				  count: 3
				  from: 16r80
				  to: 16r8F ].
	^ -1
]

{ #category : 'private' }
JSONCUTF8 >> codeAt: anIndex lead: anInteger count: aCount from: smallest to: largest [
	"Join the bits of the first byte and of the ones after it."

	| code byte |
	anIndex + aCount > bytes size ifTrue: [ ^ -1 ].
	byte := bytes at: anIndex + 1.
	(byte >= smallest and: [ byte <= largest ]) ifFalse: [ ^ -1 ].
	code := anInteger << 6 + (byte - 16r80).
	2 to: aCount do: [ :offset |
			byte := bytes at: anIndex + offset.
			(byte >= 16r80 and: [ byte <= 16rBF ]) ifFalse: [ ^ -1 ].
			code := code << 6 + (byte - 16r80) ].
	^ code
]

{ #category : 'decoding' }
JSONCUTF8 >> decode [
	"Count the characters first, to make a string of the right size and width."

	| size index largest string wrong |
	size := 0.
	largest := 0.
	index := 1.
	wrong := OrderedCollection new.
	[ index <= bytes size ] whileTrue: [
			| code |
			code := self codeAt: index.
			size := size + 1.
			code < 0 ifTrue: [
					wrong addLast: size.
					code := 16rDC80 ].
			code > largest ifTrue: [ largest := code ].
			index := index + (self sizeOf: code) ].
	string := largest < 256
		          ifTrue: [ ByteString new: size ]
		          ifFalse: [ WideString new: size ].
	self fill: string.
	wrong do: [ :position |
			problemBlock value: (JSONCProblem
					 kind: #invalidUTF8
					 detail: ''
					 in: string
					 from: position
					 to: position) ].
	^ string
]

{ #category : 'private' }
JSONCUTF8 >> fill: aString [

	| index |
	index := 1.
	1 to: aString size do: [ :position |
			| code |
			code := self codeAt: index.
			code < 0 ifTrue: [ code := 16rDC00 + (bytes at: index) ].
			aString at: position put: (Character value: code).
			index := index + (self sizeOf: code) ]
]

{ #category : 'initialization' }
JSONCUTF8 >> initializeBytes: aByteArray problemBlock: aBlock [

	bytes := aByteArray.
	problemBlock := aBlock
]

{ #category : 'private' }
JSONCUTF8 >> sizeOf: aCode [

	aCode < 16r80 ifTrue: [ ^ 1 ].
	aCode < 16r800 ifTrue: [ ^ 2 ].
	(aCode between: 16rDC80 and: 16rDCFF) ifTrue: [ ^ 1 ].
	aCode < 16r10000 ifTrue: [ ^ 3 ].
	^ 4
]
