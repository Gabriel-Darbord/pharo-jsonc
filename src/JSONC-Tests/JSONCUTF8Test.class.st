"
I check that bytes become characters and come back the same, and that wrong bytes are found.
"
Class {
	#name : 'JSONCUTF8Test',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests-Reading',
	#package : 'JSONC-Tests',
	#tag : 'Reading'
}

{ #category : 'tests' }
JSONCUTF8Test >> testHalfOfASurrogatePairHasNoBytes [

	self should: [ JSONCUTF8 encode: (Character value: 16rD800) asString ] raise: JSONCError
]

{ #category : 'tests' }
JSONCUTF8Test >> testNarrowTextIsAByteString [

	self assert: (JSONCUTF8 decode: #[ 65 195 169 ]) class equals: ByteString
]

{ #category : 'tests' }
JSONCUTF8Test >> testRoundTrip [

	#( 16r41 16r7F 16r80 16rE9 16r7FF 16r800 16rD7FF 16rE000 16rFEFF 16rFFFF 16r10000 16r1F600 16r10FFFF ) do: [ :each |
			| string bytes |
			string := 'a' , (Character value: each) asString , 'b'.
			bytes := JSONCUTF8 encode: string.
			self assert: bytes equals: string utf8Encoded.
			self assert: (JSONCUTF8 decode: bytes) equals: string ]
]

{ #category : 'tests' }
JSONCUTF8Test >> testWrongByteHasItsPlace [

	[ JSONCUTF8 decode: #[ 91 10 195 169 16rFF ] ]
		on: JSONCParseError
		do: [ :error |
				self assert: error line equals: 2.
				self assert: error column equals: 2.
				^ self ].
	self fail
]

{ #category : 'tests' }
JSONCUTF8Test >> testWrongBytes [
	"A lonely second byte, a character written with too many bytes, half of a surrogate pair, a code after 10FFFF, and a character that stops."

	{
		#[ 16r80 ].
		#[ 16rC0 16r80 ].
		#[ 16rE0 16r80 16r80 ].
		#[ 16rED 16rA0 16r80 ].
		#[ 16rF4 16r90 16r80 16r80 ].
		#[ 16rF0 16r9F 16r98 ].
		#[ 16rFF ] } do: [ :each | self should: [ JSONCUTF8 decode: each ] raise: JSONCParseError ]
]

{ #category : 'tests' }
JSONCUTF8Test >> testWrongBytesComeBack [

	| bytes problems |
	bytes := (0 to: 255) asByteArray , #[ 195 169 16rED 16rA0 16r80 ].
	problems := OrderedCollection new.
	self assert: (JSONCUTF8 encode: (JSONCUTF8 decode: bytes onProblem: [ :each | problems addLast: each ])) equals: bytes.
	self assert: problems size equals: 131
]
