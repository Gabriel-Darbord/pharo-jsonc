"
I am one thing that is wrong in a text, with its place.

	problem := (JSONCDocument fromBrokenString: '{""a"": 1 ""b"": 2}') problems first.
	problem kind. ""#commaExpected""
	problem messageText. ""'Expected a comma or }'""
	problem line. ""1""
	problem column. ""9""

My kind is a symbol for programs, and my message is for people. `start` and `stop` are the first and the last character of what is wrong, counted from 1. At the end of the text, `stop` is before `start`.

Lines and columns count from 1. A line ends with LF, CR or CR LF. A column counts characters, so one outside the Basic Multilingual Plane is one column. `utf16Column` counts it as two, as JavaScript and the Language Server Protocol do.
"
Class {
	#name : 'JSONCProblem',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'text',
		'start',
		'stop',
		'detail'
	],
	#category : 'JSONC-Reading',
	#package : 'JSONC',
	#tag : 'Reading'
}

{ #category : 'accessing' }
JSONCProblem class >> expectations [
	"What was expected, for each kind of problem. A {1} is replaced by the detail of the problem."

	^ Dictionary new
		  at: #valueExpected put: 'a value';
		  at: #unknownWord put: 'a value, not the word {1}';
		  at: #keyExpected put: 'a key';
		  at: #keyNotQuoted put: 'a key in double quotes';
		  at: #doubleQuotesExpected put: 'double quotes';
		  at: #colonExpected put: 'a colon after the key';
		  at: #commaExpected put: 'a comma or {1}';
		  at: #trailingComma put: 'an entry after the comma';
		  at: #closeExpected put: '{1} before the end of the text';
		  at: #closeMismatch put: '{1}';
		  at: #endExpected put: 'the end of the text after the value';
		  at: #commentNotAllowed put: 'no comment, as this language has none';
		  at: #commentNotClosed put: '*/ before the end of the text';
		  at: #unknownCharacter put: 'JSON, not this character';
		  at: #stringNotClosed put: 'a closing quote on the same line';
		  at: #controlCharacter put: 'an escape such as \n in place of a control character';
		  at: #invalidEscape put: 'one of the characters {1} after the backslash';
		  at: #invalidUnicodeEscape put: '{1} hexadecimal digits';
		  at: #invalidIdentifier put: 'quotes around a key that is no identifier';
		  at: #surrogate put: 'a character, or \u and four digits for half of a surrogate pair';
		  at: #digitExpected put: 'a digit';
		  at: #leadingZero put: 'no zero before another digit';
		  at: #numberTooLarge put: 'a number that a float can hold';
		  at: #numberTooLong put: 'a number of at most {1} characters';
		  at: #duplicateKey put: 'another key: this object already has {1}';
		  at: #invalidUTF8 put: 'UTF-8';
		  at: #tooDeep put: 'at most {1} arrays and objects inside each other';
		  at: #tooLarge put: 'a text of at most {1} characters or bytes';
		  yourself
]

{ #category : 'instance creation' }
JSONCProblem class >> kind: aSymbol detail: aString in: aText from: start to: stop [

	^ self new
		  initializeKind: aSymbol
		  detail: aString
		  in: aText
		  from: start
		  to: stop
]

{ #category : 'accessing' }
JSONCProblem >> column [

	^ start - self lineStart + 1
]

{ #category : 'accessing' }
JSONCProblem >> expected [
	"What should be there: 'a comma or ]'."

	^ (self class expectations at: kind) format: { detail }
]

{ #category : 'initialization' }
JSONCProblem >> initializeKind: aSymbol detail: aString in: aText from: first to: last [

	kind := aSymbol.
	detail := aString.
	text := aText.
	start := first.
	stop := last
]

{ #category : 'accessing' }
JSONCProblem >> kind [

	^ kind
]

{ #category : 'accessing' }
JSONCProblem >> line [
	"Count the line ends before me. CR LF is one."

	| line |
	line := 1.
	1 to: (start - 1 min: text size) do: [ :index |
			| character |
			character := text at: index.
			(character = Character lf or: [
				 character = Character cr and: [ (index < text size and: [ (text at: index + 1) = Character lf ]) not ] ]) ifTrue: [
				line := line + 1 ] ].
	^ line
]

{ #category : 'private' }
JSONCProblem >> lineStart [
	"Answer the place of the first character of my line."

	| index |
	index := start min: text size + 1.
	[ index > 1 and: [ (String crlf includes: (text at: index - 1)) not ] ] whileTrue: [ index := index - 1 ].
	^ index
]

{ #category : 'accessing' }
JSONCProblem >> messageText [

	^ 'Expected ' , self expected
]

{ #category : 'printing' }
JSONCProblem >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self messageText;
		nextPutAll: ', at line ';
		print: self line;
		nextPutAll: ', column ';
		print: self column;
		nextPut: $)
]

{ #category : 'signaling' }
JSONCProblem >> signal [

	^ JSONCParseError new
		  initializeProblem: self;
		  signal
]

{ #category : 'accessing' }
JSONCProblem >> start [

	^ start
]

{ #category : 'accessing' }
JSONCProblem >> stop [

	^ stop
]

{ #category : 'accessing' }
JSONCProblem >> utf16Column [
	"My column, when a character outside the Basic Multilingual Plane counts as two."

	^ self column + ((self lineStart to: (start - 1 min: text size)) count: [ :index | (text at: index) asInteger > 16rFFFF ])
]
