"
I turn the places of a JSONCTree into Pharo values. A node calls me back with what it is, and my JSONCReader has the options.

A decimal number is the float nearest to it. An integer is exact, whatever its size. `-0` is the float -0.0, as a Pharo integer has no negative zero.
"
Class {
	#name : 'JSONCValueReader',
	#superclass : 'Object',
	#instVars : [
		'text',
		'reader'
	],
	#category : 'JSONC-Reading',
	#package : 'JSONC',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
JSONCValueReader class >> on: aString reader: aReader [

	^ self new initializeText: aString reader: aReader
]

{ #category : 'private' }
JSONCValueReader >> checkKey: aString of: aMember in: aDictionary [

	(aDictionary includesKey: aString) ifTrue: [
			self
				problem: #duplicateKey
				detail: aString printString
				from: aMember start
				to: aMember keyStop ]
]

{ #category : 'private' }
JSONCValueReader >> decode: first to: last [

	| raw |
	raw := text copyFrom: first to: last.
	(raw includes: $\) ifTrue: [ raw := self decodeEscapesOf: raw ].
	^ (raw isWideString and: [ raw isOctetString ])
		  ifTrue: [ raw asOctetString ]
		  ifFalse: [ raw ]
]

{ #category : 'private' }
JSONCValueReader >> decodeEscapeFrom: in on: out [
	"The backslash is read. In a broken text, a wrong escape gives nothing."

	| character index |
	character := in next.
	character == $u ifTrue: [ ^ self decodeUnicodeFrom: in on: out ].
	index := '"\/bfnrt' indexOf: character.
	index > 0 ifTrue: [ ^ out nextPut: (self escapedCharacters at: index) ].
	reader language isJSON5 ifTrue: [ self decodeJSON5Escape: character from: in on: out ]
]

{ #category : 'private' }
JSONCValueReader >> decodeEscapesOf: aString [

	^ String streamContents: [ :out |
			  | in |
			  in := aString readStream.
			  [ in atEnd ] whileFalse: [
					  out nextPutAll: (in upTo: $\).
					  in atEnd ifFalse: [ self decodeEscapeFrom: in on: out ] ] ]
]

{ #category : 'private' }
JSONCValueReader >> decodeJSON5Escape: aCharacter from: in on: out [

	aCharacter == $x ifTrue: [ ^ (self hexadecimal: 2 from: in) ifNotNil: [ :code | out nextPut: (Character value: code) ] ].
	aCharacter == $v ifTrue: [ ^ out nextPut: (Character value: 11) ].
	aCharacter == $0 ifTrue: [ ^ out nextPut: (Character value: 0) ].
	aCharacter == Character cr ifTrue: [ ^ in peekFor: Character lf ].
	(aCharacter == Character lf or: [ aCharacter asInteger between: 16r2028 and: 16r2029 ]) ifFalse: [ out nextPut: aCharacter ]
]

{ #category : 'private' }
JSONCValueReader >> decodeUnicodeFrom: in on: out [
	"Two escapes that are the halves of a surrogate pair give one character. A half that is alone stays as it is."

	| code |
	code := (self hexadecimal: 4 from: in) ifNil: [ ^ self ].
	(code between: 16rD800 and: 16rDBFF) ifTrue: [
		(self lowSurrogateFrom: in) ifNotNil: [ :low | code := code - 16rD800 << 10 + (low - 16rDC00) + 16r10000 ] ].
	out nextPut: (Character value: code)
]

{ #category : 'private' }
JSONCValueReader >> escapedCharacters [

	^ {
		  $".
		  $\.
		  $/.
		  Character backspace.
		  Character newPage.
		  Character lf.
		  Character cr.
		  Character tab }
]

{ #category : 'private' }
JSONCValueReader >> exponentFrom: first to: last [

	| digits |
	first > last ifTrue: [ ^ 0 ].
	digits := (text at: first) == $+
		          ifTrue: [ first + 1 ]
		          ifFalse: [ first ].
	^ (text copyFrom: digits to: last) asInteger
]

{ #category : 'private' }
JSONCValueReader >> float: mantissa exponent: exponent [
	"Answer the nearest float, or nil when it is too large. Do not compute the power of an exponent that makes any number too large or zero. The first case is exact, as both numbers are."

	| digits float |
	mantissa = 0 ifTrue: [ ^ 0.0 ].
	(mantissa <= 16r1FFFFFFFFFFFFF and: [ exponent abs <= 22 ]) ifTrue: [
			^ exponent < 0
				  ifTrue: [ mantissa asFloat / (10 raisedTo: exponent negated) asFloat ]
				  ifFalse: [ mantissa asFloat * (10 raisedTo: exponent) asFloat ] ].
	digits := mantissa numberOfDigits + exponent.
	digits > 310 ifTrue: [ ^ nil ].
	digits < -330 ifTrue: [ ^ 0.0 ].
	float := (exponent < 0
		          ifTrue: [ mantissa / (10 raisedTo: exponent negated) ]
		          ifFalse: [ mantissa * (10 raisedTo: exponent) ]) asFloat.
	^ float isInfinite ifFalse: [ float ]
]

{ #category : 'private' }
JSONCValueReader >> floatFrom: first to: last mantissa: anInteger at: anIndex [
	"The digits before the point or the exponent are read. Add the ones after it to them, then read the exponent."

	| mantissa index decimals code |
	mantissa := anInteger.
	index := anIndex.
	decimals := 0.
	(text at: index) == $. ifTrue: [
			index := index + 1.
			[
				index <= last and: [
						code := (text at: index) asInteger.
						code >= 48 and: [ code <= 57 ] ] ] whileTrue: [
					mantissa := mantissa * 10 + code - 48.
					decimals := decimals + 1.
					index := index + 1 ] ].
	^ (self float: mantissa exponent: (self exponentFrom: index + 1 to: last) - decimals) ifNil: [
			  self
				  problem: #numberTooLarge
				  detail: ''
				  from: first
				  to: last.
			  Float infinity ]
]

{ #category : 'private' }
JSONCValueReader >> hexadecimal: aCount from: in [
	"Answer the number these digits make, or nil when one is missing."

	| code |
	code := 0.
	aCount timesRepeat: [
			| digit |
			digit := in peek ifNil: [ -1 ] ifNotNil: [ :character | character asUppercase digitValue ].
			(digit between: 0 and: 15) ifFalse: [ ^ nil ].
			in next.
			code := code * 16 + digit ].
	^ code
]

{ #category : 'initialization' }
JSONCValueReader >> initializeText: aString reader: aReader [

	text := aString.
	reader := aReader
]

{ #category : 'reading' }
JSONCValueReader >> keyOf: aMember [

	^ self stringFrom: aMember start to: aMember keyStop
]

{ #category : 'reading' }
JSONCValueReader >> literalAt: anIndex [

	| first |
	first := text at: anIndex.
	first == $t ifTrue: [ ^ true ].
	first == $f ifTrue: [ ^ false ].
	^ nil
]

{ #category : 'private' }
JSONCValueReader >> lowSurrogateFrom: in [
	"Read the second half of a surrogate pair. Read nothing and answer nil when there is none."

	| position code |
	position := in position.
	((in peekFor: $\) and: [ in peekFor: $u ]) ifTrue: [ code := self hexadecimal: 4 from: in ].
	(code isNotNil and: [ code between: 16rDC00 and: 16rDFFF ]) ifTrue: [ ^ code ].
	in position: position.
	^ nil
]

{ #category : 'private' }
JSONCValueReader >> negate: aNumber [
	"An integer has no negative zero, and a float has one."

	aNumber isZero ifTrue: [ ^ Float negativeZero ].
	^ aNumber negated
]

{ #category : 'reading' }
JSONCValueReader >> numberFrom: first to: last [

	| code |
	last - first >= reader maximumNumberLength ifTrue: [
			self
				problem: #numberTooLong
				detail: reader maximumNumberLength printString
				from: first
				to: last ].
	code := text at: first.
	code == $- ifTrue: [ ^ self negate: (self positiveNumberFrom: first + 1 to: last) ].
	^ self
		  positiveNumberFrom: (code == $+
				   ifTrue: [ first + 1 ]
				   ifFalse: [ first ])
		  to: last
]

{ #category : 'reading' }
JSONCValueReader >> objectFrom: members [
	"The last value of a key that is there twice is at the place of the first one, as in JavaScript. A member without a value in a broken text is left out."

	| object |
	object := OrderedDictionary new: members size.
	members do: [ :member |
			member valueNode ifNotNil: [ :node |
					| key |
					key := self keyOf: member.
					reader refusesDuplicateKeys ifTrue: [ self checkKey: key of: member in: object ].
					object at: key put: (node readWith: self) ] ].
	^ object
]

{ #category : 'private' }
JSONCValueReader >> positiveNumberFrom: first to: last [

	| mantissa index code |
	mantissa := 0.
	index := first.
	[
		index <= last and: [
				code := (text at: index) asInteger.
				code >= 48 and: [ code <= 57 ] ] ] whileTrue: [
			mantissa := mantissa * 10 + code - 48.
			index := index + 1 ].
	index > last ifTrue: [ ^ mantissa ].
	code == 73 ifTrue: [ ^ Float infinity ]. "I"
	code == 78 ifTrue: [ ^ Float nan ]. "N"
	(code == 120 or: [ code == 88 ]) ifTrue: [ ^ Integer readFrom: (text copyFrom: index + 1 to: last) asUppercase base: 16 ]. "x"
	^ self
		  floatFrom: first
		  to: last
		  mantissa: mantissa
		  at: index
]

{ #category : 'private' }
JSONCValueReader >> problem: aSymbol detail: aString from: first to: last [
	"A number too large is no problem for a reader that takes infinity."

	(aSymbol == #numberTooLarge and: [ reader readsLargeNumbersAsInfinity ]) ifTrue: [ ^ self ].
	(JSONCProblem
		 kind: aSymbol
		 detail: aString
		 in: text
		 from: first
		 to: last) signal
]

{ #category : 'reading' }
JSONCValueReader >> stringFrom: first to: last [
	"Answer the string between two quotes, or a key without quotes. A broken string can have no closing quote."

	| quote from to |
	quote := text at: first.
	(quote == $" or: [ quote == $' ]) ifFalse: [ ^ self decode: first to: last ].
	from := first + 1.
	to := (last > first and: [ (text at: last) == quote ])
		      ifTrue: [ last - 1 ]
		      ifFalse: [ last ].
	^ self decode: from to: to
]
