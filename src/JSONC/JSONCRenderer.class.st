"
I turn a JSONCDraft into the text edits that make it from its document. I collect the edits, and I write the text of a value that is new or that moved.
"
Class {
	#name : 'JSONCRenderer',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'edits',
		'comments'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'rendering' }
JSONCRenderer class >> editsOf: anItem in: aTree [
	"Answer the edits for the value of the whole document, in the order of the text."

	| renderer |
	renderer := self on: (JSONCLayout on: aTree).
	aTree root ifNil: [ renderer addFirstValue: anItem value ] ifNotNil: [ renderer addEditsOfItem: anItem in: nil ].
	^ renderer edits
]

{ #category : 'rendering' }
JSONCRenderer class >> on: aLayout [

	^ self new initializeLayout: aLayout
]

{ #category : 'edits' }
JSONCRenderer >> addEditsOfBody: aDraftContainer [

	(JSONCBody on: aDraftContainer renderer: self) addEdits
]

{ #category : 'edits' }
JSONCRenderer >> addEditsOfItem: anItem in: aContainer [
	"The item is an entry that is in its place."

	| entry node |
	entry := anItem entry.
	node := entry valueNode.
	(anItem comesFromMember and: [ anItem hasKeyOfEntry not ]) ifTrue: [
		self replaceFrom: entry start to: entry keyStop with: (self keyTextOf: anItem style: (layout styleNear: entry in: aContainer)) ].
	anItem value node == node ifTrue: [ ^ anItem value addEditsTo: self ].
	self replaceFrom: node start to: node stop with: (self textOf: anItem value near: entry in: aContainer)
]

{ #category : 'edits' }
JSONCRenderer >> addFirstValue: aDraftValue [
	"The text has no value yet. Write it after the comments."

	| position text style |
	aDraftValue ifNil: [ ^ self ].
	style := layout styleNear: nil in: nil.
	text := aDraftValue textBy: self style: style indentation: ''.
	position := (layout startOfLineAt: 1) - 1.
	layout tree comments ifNotEmpty: [ :all |
			text := style lineEnd , text.
			position := all last stop ].
	self replaceFrom: position + 1 to: position with: text
]

{ #category : 'comments' }
JSONCRenderer >> commentsInsideMember: aMember [
	"Answer the pieces of the comments between a key and its value."

	^ (layout tree commentsFrom: aMember keyStop + 1 to: aMember valueNode start - 1) collect: [ :each |
		  JSONCPiece comment: (each textIn: self text) ]
]

{ #category : 'comments' }
JSONCRenderer >> commentsOf: anEntry [
	"Answer the pieces of the comments that belong to an entry: the ones before it, and the ones after it."

	^ (comments at: anEntry container ifAbsentPut: [ self readCommentsOf: anEntry container ]) at: anEntry ifAbsent: [
			  {
				  #(  ).
				  #(  ) } ]
]

{ #category : 'accessing' }
JSONCRenderer >> edits [

	^ edits
]

{ #category : 'private' }
JSONCRenderer >> indent: aString from: old to: new [
	"Change the spaces at the start of the lines, but never inside a string or a comment."

	| scanner position |
	old = new ifTrue: [ ^ aString ].
	(layout hasLineEnd: aString) ifFalse: [ ^ aString ].
	scanner := JSONCScanner on: aString language: layout tree language.
	position := 1.
	^ String new: aString size streamContents: [ :stream |
			  [ scanner scan == #end ] whileFalse: [
					  stream nextPutAll: (self indentSpaces: (aString copyFrom: position to: scanner start - 1) from: old to: new).
					  stream next: scanner stop - scanner start + 1 putAll: aString startingAt: scanner start.
					  position := scanner stop + 1 ] ]
]

{ #category : 'private' }
JSONCRenderer >> indentSpaces: aString from: old to: new [
	"Only the last line has something after it."

	| indentation |
	(layout hasLineEnd: aString) ifFalse: [ ^ aString ].
	indentation := layout afterLastLineEndIn: aString.
	(indentation beginsWith: old) ifFalse: [ ^ aString ].
	^ (layout throughLastLineEndIn: aString) , new , (indentation allButFirst: old size)
]

{ #category : 'initialization' }
JSONCRenderer >> initializeLayout: aLayout [

	layout := aLayout.
	edits := OrderedCollection new.
	comments := IdentityDictionary new
]

{ #category : 'testing' }
JSONCRenderer >> isMultiline: aContainerOrNil orRoot: aNode [
	"A new value in place of the whole document has its shape."

	aContainerOrNil ifNotNil: [ :container | ^ layout isMultiline: container ].
	^ (aNode isContainer and: [ aNode children isNotEmpty ]) not or: [ layout isMultiline: aNode ]
]

{ #category : 'texts' }
JSONCRenderer >> keyTextOf: anItem style: aStyle [
	"A new name keeps the quotes of the old one, or their absence."

	anItem comesFromMember ifTrue: [
			| first |
			first := self text at: anItem entry start.
			aStyle quotesKeys: (first == $" or: [ first == $' ]).
			aStyle quotesKeys ifTrue: [ aStyle keyQuote: first ] ].
	^ (JSONCWriter on: aStyle) writeKey: anItem key
]

{ #category : 'accessing' }
JSONCRenderer >> layout [

	^ layout
]

{ #category : 'comments' }
JSONCRenderer >> readCommentsOf: aContainer [

	| owned seen |
	owned := IdentityDictionary new.
	seen := IdentitySet new.
	(JSONCPieceReader read: aContainer layout: layout) do: [ :piece |
			piece isEntry ifTrue: [ seen add: piece entry ].
			(piece isComment and: [ piece owner isNotNil ]) ifTrue: [
					| both |
					both := owned at: piece owner ifAbsentPut: [
							        {
								        OrderedCollection new.
								        OrderedCollection new } ].
					((seen includes: piece owner)
						 ifTrue: [ both second ]
						 ifFalse: [ both first ]) addLast: piece ] ].
	^ owned
]

{ #category : 'edits' }
JSONCRenderer >> replaceFrom: first to: last with: aString [
	"The same text is no edit."

	aString = (self text copyFrom: first to: last) ifTrue: [ ^ self ].
	edits addLast: (JSONCTextEdit from: first to: last with: aString)
]

{ #category : 'accessing' }
JSONCRenderer >> text [

	^ layout tree text
]

{ #category : 'texts' }
JSONCRenderer >> textOf: aDraftValue movedTo: aString [
	"Answer the text of a value of the document, with its own changes, for a line with this indentation."

	| node renderer text |
	node := aDraftValue node.
	renderer := self class on: layout.
	aDraftValue addEditsTo: renderer.
	text := JSONCTextEdit
		        apply: renderer edits
		        to: self text
		        from: node start
		        to: node stop.
	^ self indent: text from: (layout indentationAt: node start) to: aString
]

{ #category : 'private' }
JSONCRenderer >> textOf: aDraftValue near: anEntry in: aContainer [

	| style |
	style := layout
		         styleOf: aDraftValue
		         near: anEntry
		         in: aContainer
		         multiline: (self isMultiline: aContainer orRoot: anEntry valueNode).
	^ aDraftValue textBy: self style: style indentation: (layout indentationAt: anEntry start)
]
