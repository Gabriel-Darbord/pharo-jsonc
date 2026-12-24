"
I cut a text into tokens. I skip the spaces and the line breaks between them.

	scanner := JSONCScanner on: '[1] // one' language: JSONCLanguage jsonc.
	[ scanner scan = #end ] whileFalse: [ Transcript show: scanner kind; space; show: scanner tokenText; cr ]

After `scan`, `kind` is one of #openBrace, #closeBrace, #openBracket, #closeBracket, #colon, #comma, #string, #number, #word, #lineComment, #blockComment, #unknown or #end, and `start` and `stop` are the first and the last character of the token. A word is a name without quotes, such as `true`: my user says which words it knows.

I tell each JSONCProblem to `problemBlock`. When this block returns, I go on after the problem, so that a broken text can be read to its end. By default the block signals a JSONCParseError.
"
Class {
	#name : 'JSONCScanner',
	#superclass : 'Object',
	#instVars : [
		'text',
		'size',
		'position',
		'language',
		'kind',
		'start',
		'stop',
		'problemBlock'
	],
	#category : 'JSONC-Reading',
	#package : 'JSONC',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
JSONCScanner class >> on: aString language: aLanguage [

	^ self new initializeText: aString language: aLanguage
]

{ #category : 'private' }
JSONCScanner >> checkCommentTo: last [

	language allowsComments ifFalse: [ self problem: #commentNotAllowed from: start to: last ]
]

{ #category : 'initialization' }
JSONCScanner >> from: first to: last [
	"Scan only a part of the text."

	position := first.
	size := last
]

{ #category : 'initialization' }
JSONCScanner >> initialize [

	super initialize.
	problemBlock := [ :problem | problem signal ]
]

{ #category : 'initialization' }
JSONCScanner >> initializeText: aString language: aLanguage [
	"A byte order mark can start the text. It is no part of the JSON."

	text := aString.
	language := aLanguage.
	self
		from: ((text beginsWith: (Character value: 16rFEFF) asString)
				 ifTrue: [ 2 ]
				 ifFalse: [ 1 ])
		to: text size
]

{ #category : 'testing' }
JSONCScanner >> isAtHexadecimal [

	^ position < size and: [ (text at: position) == $0 and: [ 'xX' includes: (text at: position + 1) ] ]
]

{ #category : 'testing' }
JSONCScanner >> isComment [

	^ kind == #lineComment or: [ kind == #blockComment ]
]

{ #category : 'testing' }
JSONCScanner >> isDigitAt: anIndex [

	| code |
	anIndex > size ifTrue: [ ^ false ].
	code := (text at: anIndex) asInteger.
	^ code >= 48 and: [ code <= 57 ]
]

{ #category : 'testing' }
JSONCScanner >> isHexadecimalDigitAt: anIndex [

	anIndex > size ifTrue: [ ^ false ].
	^ '0123456789abcdefABCDEF' includes: (text at: anIndex)
]

{ #category : 'testing' }
JSONCScanner >> isJSON5Space: aCode [
	"The white space and the line terminators of JSON5 that JSON has not: vertical tab, form feed, no-break space, byte order mark, line and paragraph separators, and the category Zs of Unicode."

	aCode < 128 ifTrue: [ ^ aCode == 11 or: [ aCode == 12 ] ].
	^ (#( 16rA0 16r1680 16r2028 16r2029 16r202F 16r205F 16r3000 16rFEFF ) includes: aCode) or: [ aCode between: 16r2000 and: 16r200A ]
]

{ #category : 'testing' }
JSONCScanner >> isLineEnd: aCode [
	"JSON5 has two line terminators that JSON has not."

	aCode == 10 ifTrue: [ ^ true ].
	aCode == 13 ifTrue: [ ^ true ].
	^ (aCode == 16r2028 or: [ aCode == 16r2029 ]) and: [ language isJSON5 ]
]

{ #category : 'testing' }
JSONCScanner >> isWordCharacter: aCode [

	aCode <= 32 ifTrue: [ ^ false ].
	aCode < 128 ifTrue: [ ^ ('"''[]{}:,/' includes: (Character value: aCode)) not ].
	^ (language isJSON5 and: [ self isJSON5Space: aCode ]) not
]

{ #category : 'accessing' }
JSONCScanner >> kind [

	^ kind
]

{ #category : 'private' }
JSONCScanner >> kindOf: aCode [
	"Answer the kind of a token from the code of its first character."

	aCode == 34 ifTrue: [ ^ #string ]. "double quote"
	aCode == 44 ifTrue: [ ^ #comma ].
	aCode == 58 ifTrue: [ ^ #colon ].
	(aCode <= 57 and: [ aCode >= 48 or: [ aCode == 45 ] ]) ifTrue: [ ^ #number ]. "digit or minus"
	aCode == 123 ifTrue: [ ^ #openBrace ].
	aCode == 125 ifTrue: [ ^ #closeBrace ].
	aCode == 91 ifTrue: [ ^ #openBracket ].
	aCode == 93 ifTrue: [ ^ #closeBracket ].
	aCode == 47 ifTrue: [ ^ #comment ]. "slash"
	aCode == 39 ifTrue: [ ^ #string ]. "single quote"
	(language isJSON5 and: [ aCode == 43 or: [ aCode == 46 ] ]) ifTrue: [ ^ #number ]. "plus or point"
	^ #word
]

{ #category : 'private' }
JSONCScanner >> problem: aSymbol detail: aString from: first to: last [

	problemBlock value: (JSONCProblem
			 kind: aSymbol
			 detail: aString
			 in: text
			 from: first
			 to: last)
]

{ #category : 'private' }
JSONCScanner >> problem: aSymbol from: first to: last [

	self
		problem: aSymbol
		detail: ''
		from: first
		to: last
]

{ #category : 'accessing' }
JSONCScanner >> problemBlock: aBlock [

	problemBlock := aBlock
]

{ #category : 'scanning' }
JSONCScanner >> scan [
	"Read the next token, and answer its kind."

	| code |
	self skipSpaces.
	start := position.
	position > size ifTrue: [
			stop := size.
			^ kind := #end ].
	code := (text at: position) asInteger.
	kind := self kindOf: code.
	kind == #string
		ifTrue: [ self scanString ]
		ifFalse: [
				kind == #number
					ifTrue: [ self scanNumber ]
					ifFalse: [
							kind == #word
								ifTrue: [ self scanWord ]
								ifFalse: [
										position := position + 1.
										kind == #comment ifTrue: [ self scanComment ] ] ] ].
	stop := position - 1.
	^ kind
]

{ #category : 'scanning' }
JSONCScanner >> scanBlockComment [

	kind := #blockComment.
	position := position + 1.
	[ position < size and: [ (text at: position) == $* and: [ (text at: position + 1) == $/ ] ] ] whileFalse: [
			position >= size ifTrue: [
					position := size + 1.
					^ self problem: #commentNotClosed from: start to: size ].
			position := position + 1 ].
	position := position + 2.
	self checkCommentTo: position - 1
]

{ #category : 'scanning' }
JSONCScanner >> scanComment [
	"The position is after the slash."

	| next |
	next := position <= size ifTrue: [ text at: position ].
	next == $/ ifTrue: [ ^ self scanLineComment ].
	next == $* ifTrue: [ ^ self scanBlockComment ].
	kind := #unknown.
	self problem: #unknownCharacter from: start to: start
]

{ #category : 'scanning' }
JSONCScanner >> scanDigits [
	"Read one digit or more, and answer whether there was one."

	(self isDigitAt: position) ifFalse: [
			self problem: #digitExpected from: position to: (position min: size).
			^ false ].
	[
		position := position + 1.
		self isDigitAt: position ] whileTrue.
	^ true
]

{ #category : 'scanning' }
JSONCScanner >> scanEscape [
	"Go from the backslash to the last character of the escape."

	| character |
	position < size ifFalse: [ ^ self ].
	character := text at: position + 1.
	('"\/bfnrt' includes: character) ifTrue: [ ^ position := position + 1 ].
	character == $u ifTrue: [ ^ self scanHexadecimalDigits: 4 ].
	language isJSON5 ifTrue: [ ^ self scanJSON5Escape: character ].
	(String crlf includes: character) ifTrue: [ ^ self ].
	self
		problem: #invalidEscape
		detail: '"\/bfnrtu'
		from: position
		to: position + 1.
	position := position + 1
]

{ #category : 'scanning' }
JSONCScanner >> scanExponent [
	"Answer whether the number is still right."

	(position <= size and: [ 'eE' includes: (text at: position) ]) ifFalse: [ ^ true ].
	position := position + 1.
	(position <= size and: [ '+-' includes: (text at: position) ]) ifTrue: [ position := position + 1 ].
	^ self scanDigits
]

{ #category : 'scanning' }
JSONCScanner >> scanFraction [
	"Answer whether the number is still right."

	(position <= size and: [ (text at: position) == $. ]) ifFalse: [ ^ true ].
	position := position + 1.
	^ self scanDigits
]

{ #category : 'scanning' }
JSONCScanner >> scanHexadecimal [
	"Answer whether there is a digit after 0x."

	position := position + 2.
	(self isHexadecimalDigitAt: position) ifFalse: [
			self problem: #digitExpected from: position to: (position min: size).
			^ false ].
	[ self isHexadecimalDigitAt: position ] whileTrue: [ position := position + 1 ].
	^ true
]

{ #category : 'scanning' }
JSONCScanner >> scanHexadecimalDigits: aCount [
	"Go from the backslash to the last digit."

	| first |
	first := position.
	position := position + 1.
	aCount timesRepeat: [
			(self isHexadecimalDigitAt: position + 1) ifFalse: [
					^ self
						  problem: #invalidUnicodeEscape
						  detail: aCount printString
						  from: first
						  to: position ].
			position := position + 1 ]
]

{ #category : 'scanning' }
JSONCScanner >> scanInteger [
	"Answer whether there is one."

	| first |
	first := position.
	self scanDigits ifFalse: [ ^ false ].
	((text at: first) == $0 and: [ position > (first + 1) ]) ifTrue: [ self problem: #leadingZero from: first to: first ].
	^ true
]

{ #category : 'scanning' }
JSONCScanner >> scanJSON5Decimal [

	(position <= size and: [ (text at: position) == $. ]) ifTrue: [ ^ self scanFraction and: [ self scanExponent ] ].
	self scanInteger ifFalse: [ ^ false ].
	(position <= size and: [ (text at: position) == $. ]) ifTrue: [
			position := position + 1.
			[ self isDigitAt: position ] whileTrue: [ position := position + 1 ] ].
	^ self scanExponent
]

{ #category : 'scanning' }
JSONCScanner >> scanJSON5Escape: aCharacter [
	"A backslash before a line end continues the string on the next line. Before any other character that has no meaning of its own, it says this character."

	aCharacter == $x ifTrue: [ ^ self scanHexadecimalDigits: 2 ].
	((aCharacter between: $1 and: $9) or: [ aCharacter == $0 and: [ self isDigitAt: position + 2 ] ]) ifTrue: [
			self
				problem: #invalidEscape
				detail: '''"\bfnrtv0xu or no digit'
				from: position
				to: position + 1 ].
	position := (aCharacter == Character cr and: [ position + 2 <= size and: [ (text at: position + 2) == Character lf ] ])
		            ifTrue: [ position + 2 ]
		            ifFalse: [ position + 1 ]
]

{ #category : 'scanning' }
JSONCScanner >> scanJSON5Number [
	"A sign, then Infinity, NaN, a hexadecimal integer, or a decimal number with digits on at least one side of its point."

	| right |
	('+-' includes: (text at: position)) ifTrue: [ position := position + 1 ].
	right := (self skipWord: 'Infinity') or: [
			         (self skipWord: 'NaN') or: [
					         self isAtHexadecimal
						         ifTrue: [ self scanHexadecimal ]
						         ifFalse: [ self scanJSON5Decimal ] ] ].
	right ifFalse: [ kind := #unknown ]
]

{ #category : 'scanning' }
JSONCScanner >> scanLineComment [
	"The line end is not part of the comment."

	kind := #lineComment.
	[ position <= size and: [ (self isLineEnd: (text at: position) asInteger) not ] ] whileTrue: [ position := position + 1 ].
	self checkCommentTo: position - 1
]

{ #category : 'scanning' }
JSONCScanner >> scanNumber [
	"Leave the position after the number. One that is wrong becomes #unknown."

	language isJSON5 ifTrue: [ ^ self scanJSON5Number ].
	(text at: position) == $- ifTrue: [ position := position + 1 ].
	(self scanInteger and: [ self scanFraction and: [ self scanExponent ] ]) ifFalse: [ kind := #unknown ]
]

{ #category : 'scanning' }
JSONCScanner >> scanString [
	"Leave the position after the closing quote."

	| quote code |
	quote := (text at: position) asInteger.
	(quote == 39 and: [ language isJSON5 not ]) ifTrue: [ self problem: #doubleQuotesExpected from: position to: position ].
	[
		position := position + 1.
		position > size ifTrue: [ ^ self problem: #stringNotClosed from: position to: size ].
		code := (text at: position) asInteger.
		code == quote ] whileFalse: [
			code == 92
				ifTrue: [ self scanEscape ]
				ifFalse: [
						code < 32 ifTrue: [
								(code == 10 or: [ code == 13 ]) ifTrue: [ ^ self problem: #stringNotClosed from: position to: position ].
								language isJSON5 ifFalse: [ self problem: #controlCharacter from: position to: position ] ].
						(code >= 16rD800 and: [ code <= 16rDFFF ]) ifTrue: [ self problem: #surrogate from: position to: position ] ] ].
	position := position + 1
]

{ #category : 'scanning' }
JSONCScanner >> scanWord [
	"A word ends before a space, a quote, a slash or a character that JSON uses. It can be wrong: my user knows."

	[ position <= size and: [ self isWordCharacter: (text at: position) asInteger ] ] whileTrue: [ position := position + 1 ].
	"A control character or a no-break space can be alone."
	position = start ifTrue: [
			position := position + 1.
			kind := #unknown.
			self problem: #unknownCharacter from: start to: start ]
]

{ #category : 'private' }
JSONCScanner >> skipSpaces [

	| code |
	[ position <= size ] whileTrue: [
			code := (text at: position) asInteger.
			(code == 32 or: [ code == 10 or: [ code == 13 or: [ code == 9 ] ] ]) ifFalse: [
					(code > 32 and: [ code < 160 ]) ifTrue: [ ^ self ].
					(language isJSON5 and: [ self isJSON5Space: code ]) ifFalse: [ ^ self ] ].
			position := position + 1 ]
]

{ #category : 'scanning' }
JSONCScanner >> skipWord: aString [
	"Answer whether this word is here, and go after it."

	position + aString size - 1 > size ifTrue: [ ^ false ].
	aString withIndexDo: [ :character :index | (text at: position + index - 1) == character ifFalse: [ ^ false ] ].
	position := position + aString size.
	^ true
]

{ #category : 'accessing' }
JSONCScanner >> start [

	^ start
]

{ #category : 'accessing' }
JSONCScanner >> stop [

	^ stop
]

{ #category : 'accessing' }
JSONCScanner >> tokenText [

	^ text copyFrom: start to: stop
]
