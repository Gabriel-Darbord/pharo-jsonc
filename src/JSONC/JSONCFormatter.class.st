"
I lay out a text again: one entry per line, indented by its depth. I change only the spaces and the line ends between the tokens. The comments, the commas, the quotes and the numbers stay as they are.

	tree := JSONCReader jsonc treeOf: '{""a"":1, // one
	""b"":[ ]}'.
	JSONCFormatter new format: tree.
	(JSONCFormatter like: tree) format: tree. ""with the indentation and the line end that the text has""

What I do with the lines:

- An empty line between two entries stays, and several become one. `keepsBlankLines: false` takes them all away.
- `keepsLines: true` makes no new line and joins none: I only indent, and put the spaces between the tokens.
- The last line keeps its line end when it has one. `endsWithLineEnd: true` adds one, and false takes it away.

`editsOf:from:to:` changes only the lines of a part of the text, and `editsOf:at:` only one value. I format a broken text too, except around the places that I do not understand.

The algorithm is the one of jsonc-parser, which is Copyright (c) Microsoft Corporation, under the MIT License. See licenses/jsonc-parser.txt.
"
Class {
	#name : 'JSONCFormatter',
	#superclass : 'Object',
	#instVars : [
		'indentation',
		'lineEnd',
		'objectPadding',
		'arrayPadding',
		'keepsLines',
		'keepsBlankLines',
		'endsWithLineEnd',
		'scanner',
		'text',
		'language',
		'kind',
		'start',
		'stop',
		'last',
		'lineEnds',
		'hasProblem',
		'base',
		'depth',
		'edits',
		'range',
		'gapStart',
		'tabWidth'
	],
	#category : 'JSONC-Formatting',
	#package : 'JSONC',
	#tag : 'Formatting'
}

{ #category : 'instance creation' }
JSONCFormatter class >> like: aTree [
	"Answer a formatter with the indentation, the line end and the spaces that this text has."

	| textLayout style |
	textLayout := JSONCLayout on: aTree.
	style := textLayout style.
	^ self new
		  indentation: style indentation;
		  lineEnd: (textLayout lineEndNear: 1);
		  objectPadding: style objectPadding;
		  arrayPadding: style arrayPadding;
		  yourself
]

{ #category : 'accessing' }
JSONCFormatter >> arrayPadding: aString [

	arrayPadding := aString
]

{ #category : 'private' }
JSONCFormatter >> editFrom: first to: lastIndex with: aString [
	"Change the spaces between two tokens, if there is a change and if they are in the range."

	(first <= range last and: [ lastIndex >= range first ]) ifFalse: [ ^ self ].
	(lastIndex - first + 1 = aString size and: [
		 (first to: lastIndex) allSatisfy: [ :index | (text at: index) == (aString at: index - first + 1) ] ]) ifTrue: [ ^ self ].
	edits addLast: (JSONCTextEdit from: first to: lastIndex with: aString)
]

{ #category : 'formatting' }
JSONCFormatter >> editsOf: aTree [

	self start: aTree at: 1 to: aTree text size.
	range := 0 to: last + 1.
	kind == #end ifTrue: [ ^ edits ].
	self indentFirstTokenFrom: (text first asInteger == 16rFEFF
			 ifTrue: [ 2 ]
			 ifFalse: [ 1 ]).
	self formatTokens.
	self formatEnd.
	^ edits
]

{ #category : 'formatting' }
JSONCFormatter >> editsOf: aTree at: aNode [
	"Format one value. Its lines are indented from the line on which it starts."

	self start: aTree at: aNode start to: aNode stop.
	base := (JSONCLayout on: aTree) indentationAt: aNode start.
	range := aNode start to: aNode stop.
	self formatTokens.
	^ edits
]

{ #category : 'formatting' }
JSONCFormatter >> editsOf: aTree from: first to: stopIndex [
	"Format the lines of these characters, as an editor does with a selection. The indentation of the first line says the depth."

	| textLayout |
	textLayout := JSONCLayout on: aTree.
	self start: aTree at: (textLayout startOfLineAt: first) to: (textLayout endOfLineAt: stopIndex).
	range := first to: stopIndex.
	kind == #end ifTrue: [ ^ edits ].
	depth := self levelOf: (textLayout indentationAt: start).
	(textLayout startsLine: start) ifTrue: [ self indentFirstTokenFrom: (textLayout startOfLineAt: start) ].
	self formatTokens.
	self editFrom: gapStart to: last with: ''.
	^ edits
]

{ #category : 'accessing' }
JSONCFormatter >> endsWithLineEnd: aBooleanOrNil [
	"Nil keeps the line end of the last line when there is one."

	endsWithLineEnd := aBooleanOrNil
]

{ #category : 'formatting' }
JSONCFormatter >> format: aTree [
	"Answer the new text."

	^ JSONCTextEdit apply: (self editsOf: aTree) to: aTree text
]

{ #category : 'formatting' }
JSONCFormatter >> formatEnd [
	"The spaces after the last token."

	| lines |
	lines := keepsLines
		         ifTrue: [ lineEnds ]
		         ifFalse: [ lineEnds min: 1 ].
	endsWithLineEnd ifNotNil: [
			lines := endsWithLineEnd
				         ifTrue: [ lines max: 1 ]
				         ifFalse: [ 0 ] ].
	self editFrom: gapStart to: last with: (String streamContents: [ :stream | lines timesRepeat: [ stream nextPutAll: lineEnd ] ])
]

{ #category : 'formatting' }
JSONCFormatter >> formatTokens [
	"Go through the pairs of tokens, and write again what is between them."

	[ kind == #end ] whileFalse: [
			| first firstHasProblem afterComment |
			first := kind.
			firstHasProblem := hasProblem.
			afterComment := self scanNextAfterComments.
			kind == #end ifFalse: [
					(self spacesAfter: first comment: afterComment) ifNotNil: [ :spaces |
						(firstHasProblem or: [ hasProblem ]) ifFalse: [ self editFrom: gapStart to: start - 1 with: spaces ] ] ] ]
]

{ #category : 'private' }
JSONCFormatter >> indentFirstTokenFrom: first [

	| lines |
	lines := keepsLines
		         ifTrue: [ lineEnds ]
		         ifFalse: [ 0 ].
	hasProblem ifTrue: [ ^ self ].
	self editFrom: first to: start - 1 with: (self lines: lines)
]

{ #category : 'accessing' }
JSONCFormatter >> indentation: aString [
	"What each level adds before a line, such as two spaces or a tab."

	indentation := aString
]

{ #category : 'initialization' }
JSONCFormatter >> initialize [

	super initialize.
	indentation := '  '.
	tabWidth := 4.
	lineEnd := String lf.
	objectPadding := ''.
	arrayPadding := ''.
	keepsLines := false.
	keepsBlankLines := true
]

{ #category : 'testing' }
JSONCFormatter >> isClose: aKind [

	^ aKind == #closeBrace or: [ aKind == #closeBracket ]
]

{ #category : 'testing' }
JSONCFormatter >> isComment: aKind [

	^ aKind == #lineComment or: [ aKind == #blockComment ]
]

{ #category : 'testing' }
JSONCFormatter >> isOpen: aKind [

	^ aKind == #openBrace or: [ aKind == #openBracket ]
]

{ #category : 'accessing' }
JSONCFormatter >> keepsBlankLines: aBoolean [
	"Whether an empty line between two entries stays."

	keepsBlankLines := aBoolean
]

{ #category : 'accessing' }
JSONCFormatter >> keepsLines: aBoolean [
	"Whether the lines stay as they are, so that only the spaces in them change."

	keepsLines := aBoolean
]

{ #category : 'private' }
JSONCFormatter >> levelOf: aString [
	"Answer the depth that this indentation stands for."

	| unit width |
	unit := (indentation includes: Character tab)
		        ifTrue: [ tabWidth ]
		        ifFalse: [ indentation size max: 1 ].
	width := aString inject: 0 into: [ :sum :each |
			         sum + (each == Character tab
				          ifTrue: [ unit ]
				          ifFalse: [ 1 ]) ].
	^ width // unit
]

{ #category : 'accessing' }
JSONCFormatter >> lineEnd: aString [

	lineEnd := aString
]

{ #category : 'private' }
JSONCFormatter >> lineEndsFrom: first to: lastIndex [
	"Count the lines, but no more than the ones that can stay. CR LF is one."

	| count maximum previous |
	maximum := keepsLines
		           ifTrue: [ SmallInteger maxVal ]
		           ifFalse: [
				           keepsBlankLines
					           ifTrue: [ 2 ]
					           ifFalse: [ 1 ] ].
	count := previous := 0.
	first to: lastIndex do: [ :index |
			| code |
			code := (text at: index) asInteger.
			((scanner isLineEnd: code) and: [ (code == 10 and: [ previous == 13 ]) not ]) ifTrue: [ count := count + 1 ].
			previous := code ].
	^ count min: maximum
]

{ #category : 'spaces' }
JSONCFormatter >> lines: aCount [
	"Answer line ends, and the indentation of the last line."

	^ String streamContents: [ :stream |
			  aCount timesRepeat: [ stream nextPutAll: lineEnd ].
			  stream nextPutAll: base.
			  depth timesRepeat: [ stream nextPutAll: indentation ] ]
]

{ #category : 'spaces' }
JSONCFormatter >> newLine [
	"Answer a new line, with an empty one before it when there was one."

	^ self lines: (lineEnds max: 1)
]

{ #category : 'spaces' }
JSONCFormatter >> newLineInBrackets [
	"There is no empty line next to a bracket."

	^ keepsLines
		  ifTrue: [ self newLine ]
		  ifFalse: [ self lines: 1 ]
]

{ #category : 'accessing' }
JSONCFormatter >> objectPadding: aString [
	"What is between the entries and each bracket of an object that stays on one line."

	objectPadding := aString
]

{ #category : 'spaces' }
JSONCFormatter >> paddingOf: aKind [

	^ (aKind == #openBrace or: [ aKind == #closeBrace ])
		  ifTrue: [ objectPadding ]
		  ifFalse: [ arrayPadding ]
]

{ #category : 'private' }
JSONCFormatter >> scanNext [

	| before |
	before := stop.
	hasProblem := false.
	kind := scanner scan.
	start := scanner start.
	stop := scanner stop.
	start > last ifTrue: [
			kind := #end.
			start := last + 1.
			stop := last ].
	kind == #end ifTrue: [ hasProblem := false ].
	(kind == #word and: [ language isJSON5 not and: [ (#( 'true' 'false' 'null' ) includes: scanner tokenText) not ] ]) ifTrue: [
		hasProblem := true ].
	lineEnds := self lineEndsFrom: before + 1 to: start - 1
]

{ #category : 'private' }
JSONCFormatter >> scanNextAfterComments [
	"The comments on the same line stay there. Answer the new line that the last one needs, an empty string when it needs none, or nil when there is no comment."

	| spaces |
	gapStart := stop + 1.
	self scanNext.
	[ lineEnds = 0 and: [ self isComment: kind ] ] whileTrue: [
			| isLineComment |
			self editFrom: gapStart to: start - 1 with: ' '.
			isLineComment := kind == #lineComment.
			gapStart := stop + 1.
			self scanNext.
			spaces := isLineComment
				          ifTrue: [ self newLineInBrackets ]
				          ifFalse: [ '' ] ].
	^ spaces
]

{ #category : 'spaces' }
JSONCFormatter >> spacesAfter: aKind comment: aStringOrNil [
	"Answer what goes between a token of this kind and mine, or nil when nobody knows. The string is what the comment needs that is between them on the same line."

	(self isClose: kind) ifTrue: [ ^ self spacesBeforeCloseAfter: aKind comment: aStringOrNil ].
	(self isOpen: aKind) ifTrue: [
			depth := depth + 1.
			^ (keepsLines and: [ lineEnds = 0 ])
				  ifTrue: [ self paddingOf: aKind ]
				  ifFalse: [ self newLineInBrackets ] ].
	(self isComment: kind) ifTrue: [ ^ self newLine ].
	aKind == #comma ifTrue: [
			^ (keepsLines and: [ lineEnds = 0 ])
				  ifTrue: [ ' ' ]
				  ifFalse: [ self newLine ] ].
	(self isComment: aKind) ifTrue: [
			^ lineEnds > 0
				  ifTrue: [ self newLine ]
				  ifFalse: [ ' ' ] ].
	(keepsLines and: [ lineEnds > 0 ]) ifTrue: [ ^ self newLine ].
	aStringOrNil isEmptyOrNil ifFalse: [ ^ aStringOrNil ].
	aKind == #colon ifTrue: [ ^ ' ' ].
	^ (kind == #colon or: [ kind == #comma ]) ifTrue: [ '' ]
]

{ #category : 'spaces' }
JSONCFormatter >> spacesBeforeCloseAfter: aKind comment: aStringOrNil [

	(self isOpen: aKind)
		ifTrue: [
				aStringOrNil ifNil: [
						^ (keepsLines and: [ lineEnds > 0 ])
							  ifTrue: [ self newLine ]
							  ifFalse: [ '' ] ].
				keepsLines ifFalse: [ ^ aStringOrNil ] ]
		ifFalse: [ depth := depth - 1 max: 0 ].
	^ (keepsLines and: [ lineEnds = 0 ])
		  ifTrue: [ self paddingOf: kind ]
		  ifFalse: [ self newLineInBrackets ]
]

{ #category : 'private' }
JSONCFormatter >> start: aTree at: first to: lastIndex [
	"Go to the first token that ends here or later. The tokens before it are read too, as this place can be inside a comment."

	text := aTree text.
	language := aTree language.
	scanner := JSONCScanner on: text language: language.
	scanner problemBlock: [ :problem | hasProblem := true ].
	last := lastIndex.
	base := ''.
	depth := 0.
	edits := OrderedCollection new.
	stop := 0.
	[
		self scanNext.
		kind ~~ #end and: [ stop < first ] ] whileTrue
]

{ #category : 'accessing' }
JSONCFormatter >> tabWidth: anInteger [
	"How many spaces stand for a tab, when a part of a text is indented with spaces and I indent with tabs. It is 4 when you do not set it."

	tabWidth := anInteger
]
