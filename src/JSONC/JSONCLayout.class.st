"
I look at how a text is written, so that new text looks like the text around it.

	layout := JSONCLayout on: (JSONCReader read: ...).
	layout indentationAt: 40. ""the spaces before the line of the 40th character""
	layout lineEndNear: 40.

My style is that of the document: the first indentation, quotes and spaces that I find in it. `styleNear:` takes what it can from one entry, as a file can mix several styles.
"
Class {
	#name : 'JSONCLayout',
	#superclass : 'Object',
	#instVars : [
		'tree',
		'text',
		'style',
		'lineEnds'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCLayout class >> on: aTree [

	^ self new initializeTree: aTree
]

{ #category : 'line ends' }
JSONCLayout >> afterLastLineEndIn: aString [

	^ aString copyFrom: (self indexOfLastLineEndIn: aString) + 1 to: aString size
]

{ #category : 'line ends' }
JSONCLayout >> endOfLineAt: aPosition [
	"Answer the place of the last character before the line end."

	| index |
	index := aPosition.
	[ index <= text size and: [ (self isLineEnd: (text at: index)) not ] ] whileTrue: [ index := index + 1 ].
	^ index - 1
]

{ #category : 'line ends' }
JSONCLayout >> firstLineEnd [
	"Answer the first line end between two tokens. One inside a comment or a string is a part of what a person wrote: it counts only when there is no other one."

	| scanner last |
	scanner := JSONCScanner on: text language: tree language.
	scanner problemBlock: [ :problem |  ].
	last := 0.
	[
		scanner scan.
		last + 1 to: scanner start - 1 do: [ :index | (self isLineEnd: (text at: index)) ifTrue: [ ^ self lineEndAt: index ] ].
		last := scanner stop.
		scanner kind == #end ] whileFalse.
	^ self lineEndNear: 1
]

{ #category : 'line ends' }
JSONCLayout >> fromFirstLineEndIn: aString [

	^ aString copyFrom: (aString findFirst: [ :each | self isLineEnd: each ]) to: aString size
]

{ #category : 'line ends' }
JSONCLayout >> hasLineEnd: aString [

	^ aString anySatisfy: [ :each | self isLineEnd: each ]
]

{ #category : 'testing' }
JSONCLayout >> hasLineEndFrom: first to: last [
	"Look at the spaces only, not inside the comments."

	^ self spacesFrom: first to: last anySatisfy: [ :spaces | self hasLineEnd: spaces ]
]

{ #category : 'testing' }
JSONCLayout >> hasTrailingComma: aContainer [

	aContainer children isEmpty ifTrue: [ ^ false ].
	^ self spacesFrom: aContainer children last stop + 1 to: aContainer stop - 1 anySatisfy: [ :spaces | spaces includes: $, ]
]

{ #category : 'indentation' }
JSONCLayout >> indentationAt: aPosition [
	"Answer the spaces and tabs at the start of the line of this place."

	| first last |
	first := last := self startOfLineAt: aPosition.
	[ last < aPosition and: [ (text at: last) == Character space or: [ (text at: last) == Character tab ] ] ] whileTrue: [
		last := last + 1 ].
	^ text copyFrom: first to: last - 1
]

{ #category : 'indentation' }
JSONCLayout >> indentationIn: aContainer [
	"Answer what the lines of the entries add to the line of their container, or nil when this is not clear."

	| inside outside |
	aContainer children isEmpty ifTrue: [ ^ nil ].
	(self isMultiline: aContainer) ifFalse: [ ^ nil ].
	(self startsLine: aContainer children first start) ifFalse: [ ^ nil ].
	(self isInComment: (self startOfLineAt: aContainer start)) ifTrue: [ ^ nil ].
	outside := self indentationAt: aContainer start.
	inside := self indentationAt: aContainer children first start.
	^ (inside size > outside size and: [ inside beginsWith: outside ]) ifTrue: [ inside allButFirst: outside size ]
]

{ #category : 'line ends' }
JSONCLayout >> indexOfLastLineEndIn: aString [

	aString size to: 1 by: -1 do: [ :index | (self isLineEnd: (aString at: index)) ifTrue: [ ^ index ] ].
	^ 0
]

{ #category : 'initialization' }
JSONCLayout >> initializeTree: aTree [

	tree := aTree.
	text := aTree text
]

{ #category : 'testing' }
JSONCLayout >> isInComment: aPosition [
	"The first character of a comment is not inside it."

	| index |
	index := (tree indexOfCommentAfter: aPosition) - 1.
	^ index > 0 and: [ (tree comments at: index) stop >= aPosition ]
]

{ #category : 'line ends' }
JSONCLayout >> isLineEnd: aCharacter [
	"JSON5 has two more, as JavaScript."

	| code |
	code := aCharacter asInteger.
	(code == 10 or: [ code == 13 ]) ifTrue: [ ^ true ].
	^ code >= 16r2028 and: [ code <= 16r2029 and: [ tree language isJSON5 ] ]
]

{ #category : 'testing' }
JSONCLayout >> isMultiline: aContainer [
	"Answer whether new entries get their own lines. An empty container does as the one around it."

	| children |
	children := aContainer children.
	children isEmpty ifFalse: [ ^ self hasLineEndFrom: aContainer start + 1 to: children first start - 1 ].
	(self hasLineEndFrom: aContainer start + 1 to: aContainer stop - 1) ifTrue: [ ^ true ].
	^ aContainer container isNil or: [ self isMultiline: aContainer container ]
]

{ #category : 'line ends' }
JSONCLayout >> lineEndAt: anIndex [
	"The two characters of CR LF are one line end."

	| character |
	character := text at: anIndex.
	(character == Character lf and: [ anIndex > 1 and: [ (text at: anIndex - 1) == Character cr ] ]) ifTrue: [ ^ String crlf ].
	(character == Character cr and: [ anIndex < text size and: [ (text at: anIndex + 1) == Character lf ] ]) ifTrue: [ ^ String crlf ].
	^ character asString
]

{ #category : 'line ends' }
JSONCLayout >> lineEndNear: aPosition [
	"Answer the line end before this place, else the first one after it, else LF."

	self lineEnds isEmpty ifTrue: [ ^ String lf ].
	^ self lineEndAt: (self lineEnds at: ((self numberOfLineEndsBefore: aPosition) max: 1))
]

{ #category : 'line ends' }
JSONCLayout >> lineEnds [
	"Answer the places of all the characters that end a line. Many edits ask for the start of their line, and in a text on one line this is far away."

	^ lineEnds ifNil: [
			  | places |
			  places := OrderedCollection new.
			  1 to: text size do: [ :index | (self isLineEnd: (text at: index)) ifTrue: [ places addLast: index ] ].
			  lineEnds := places asArray ]
]

{ #category : 'line ends' }
JSONCLayout >> lineEndsIn: aString [
	"Count them. CR LF is one."

	| count |
	count := 0.
	aString doWithIndex: [ :character :index |
			((self isLineEnd: character) and: [
				 (character == Character lf and: [ index > 1 and: [ (aString at: index - 1) == Character cr ] ]) not ]) ifTrue: [
				count := count + 1 ] ].
	^ count
]

{ #category : 'styles' }
JSONCLayout >> neighbourLike: aDraftValue near: anEntry in: aContainer [
	"Answer an array for an array and an object for an object: the value of the entry next to it, or of another one of its container, or nil."

	| candidates |
	(aDraftValue isObject or: [ aDraftValue isArray ]) ifFalse: [ ^ nil ].
	candidates := OrderedCollection new.
	anEntry ifNotNil: [ candidates addLast: anEntry ].
	aContainer ifNotNil: [ candidates addAll: (aContainer children first: (aContainer children size min: 50)) ].
	candidates do: [ :each |
			| node |
			node := each valueNode.
			(node isObject = aDraftValue isObject and: [ node isArray = aDraftValue isArray and: [ node children isNotEmpty ] ]) ifTrue: [
				^ node ] ].
	^ nil
]

{ #category : 'line ends' }
JSONCLayout >> numberOfLineEndsBefore: aPosition [

	| low high places |
	places := self lineEnds.
	low := 1.
	high := places size.
	[ low <= high ] whileTrue: [
			| middle |
			middle := low + high // 2.
			(places at: middle) < aPosition
				ifTrue: [ low := middle + 1 ]
				ifFalse: [ high := middle - 1 ] ].
	^ high
]

{ #category : 'private' }
JSONCLayout >> spacesFrom: first to: last anySatisfy: aBlock [
	"Give the block what is between the comments, piece by piece."

	| position |
	position := first.
	(tree commentsFrom: first to: last) do: [ :comment |
			(aBlock value: (text copyFrom: position to: comment start - 1)) ifTrue: [ ^ true ].
			position := comment stop + 1 ].
	^ aBlock value: (text copyFrom: position to: last)
]

{ #category : 'indentation' }
JSONCLayout >> startOfLineAt: aPosition [
	"A byte order mark is before the first line."

	| count |
	count := self numberOfLineEndsBefore: aPosition.
	count > 0 ifTrue: [ ^ (self lineEnds at: count) + 1 ].
	^ (text isNotEmpty and: [ text first asInteger == 16rFEFF ])
		  ifTrue: [ 2 ]
		  ifFalse: [ 1 ]
]

{ #category : 'indentation' }
JSONCLayout >> startsLine: aPosition [
	"Answer whether only spaces and tabs are before this place on its line."

	^ (self indentationAt: aPosition) size = (aPosition - (self startOfLineAt: aPosition))
]

{ #category : 'styles' }
JSONCLayout >> style [

	^ style ifNil: [ style := JSONCStyleFinder styleOf: self ]
]

{ #category : 'styles' }
JSONCLayout >> styleNear: anEntry in: aContainer [
	"Answer a style for a new entry next to this one. Both can be nil."

	| near finder place |
	near := self style copy.
	place := anEntry ifNil: [ aContainer ].
	near lineEnd: (self lineEndNear: (place ifNil: [ text size + 1 ] ifNotNil: [ place start ])).
	aContainer ifNil: [ ^ near ].
	finder := JSONCStyleFinder on: self style: near.
	finder takeFromContainer: aContainer.
	self takeTrailingCommaFrom: aContainer to: near.
	anEntry ifNotNil: [ finder takeFrom: anEntry ].
	^ near
]

{ #category : 'styles' }
JSONCLayout >> styleOf: aDraftValue near: anEntry in: aContainer multiline: aBoolean [
	"A new array or object is written as the others of its kind next to it: an array on one line stays with arrays on one line. When there is none, the boolean says it."

	| result |
	result := self styleNear: anEntry in: aContainer.
	result multiline: aBoolean.
	(self neighbourLike: aDraftValue near: anEntry in: aContainer) ifNotNil: [ :node |
			result multiline: (self isMultiline: node).
			(JSONCStyleFinder on: self style: result) takeFromContainer: node ].
	^ result
]

{ #category : 'styles' }
JSONCLayout >> takeTrailingCommaFrom: aContainer to: aStyle [
	"An empty container does as the one around it."

	aContainer children isEmpty ifFalse: [ ^ aStyle trailingCommas: (self hasTrailingComma: aContainer) ].
	aContainer container ifNotNil: [ :outer | aStyle trailingCommas: (self hasTrailingComma: outer) ]
]

{ #category : 'line ends' }
JSONCLayout >> throughLastLineEndIn: aString [

	^ aString first: (self indexOfLastLineEndIn: aString)
]

{ #category : 'accessing' }
JSONCLayout >> tree [

	^ tree
]
