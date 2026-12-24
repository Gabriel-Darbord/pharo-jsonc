"
I cut what is between the brackets of an array or an object into pieces, and say which entry each comment belongs to.

Between two other pieces there are always spaces, even if there are none of them. So a piece at an odd index is spaces, and one at an even index is an entry, a comma or a comment.

This is the rule for the comments. Two things are on the same line when no line ends in the spaces between them.

1. A comment on the line where an entry ends belongs to this entry. But when it comes after the comma, and the next entry is on the same line too, it belongs to the next entry.
2. The comments above an entry, with no empty line between them and the entry, belong to this entry.
3. A comment on the line of the opening bracket belongs to the array or the object, except when the first entry is on the same line: it belongs to this entry.
4. Every other comment belongs to nobody: the ones before the closing bracket on their own lines, and the ones that an empty line separates from the next entry.

A comment inside an entry, such as one between a key and its value, is a part of this entry. docs/editing.md has examples.
"
Class {
	#name : 'JSONCPieceReader',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'text',
		'container',
		'pieces'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'reading' }
JSONCPieceReader class >> read: aContainer layout: aLayout [

	^ (self new initializeContainer: aContainer layout: aLayout) read
]

{ #category : 'reading' }
JSONCPieceReader >> add: aSymbol from: first to: last [

	pieces addLast: (JSONCPiece
			 kind: aSymbol
			 from: first
			 to: last
			 text: (text copyFrom: first to: last))
]

{ #category : 'private' }
JSONCPieceReader >> hasLineEndAt: anIndex [

	^ layout hasLineEnd: (pieces at: anIndex) text
]

{ #category : 'comments' }
JSONCPieceReader >> indexOfLastLineEndFrom: first to: last [

	last to: first by: -2 do: [ :index | (self hasLineEndAt: index) ifTrue: [ ^ index ] ].
	^ 0
]

{ #category : 'initialization' }
JSONCPieceReader >> initializeContainer: aContainer layout: aLayout [

	container := aContainer.
	layout := aLayout.
	text := aLayout tree text.
	pieces := OrderedCollection new
]

{ #category : 'comments' }
JSONCPieceReader >> ownCommentsAbove: anIndex downTo: before [
	"Go up from the entry, until an empty line or a comment that has an owner."

	anIndex - 2 to: before + 2 by: -2 do: [ :index |
			| piece |
			piece := pieces at: index.
			(piece owner isNotNil or: [ (layout lineEndsIn: (pieces at: index + 1) text) > 1 ]) ifTrue: [ ^ self ].
			piece isComment ifTrue: [ piece owner: (pieces at: anIndex) entry ] ]
]

{ #category : 'comments' }
JSONCPieceReader >> ownCommentsFrom: before to: after [
	"The entries, or the brackets, are at these indexes, and there are only spaces, commas and comments between them."

	after - before <= 2 ifTrue: [ ^ self ].
	self ownCommentsOnTheLineFrom: before to: after.
	after <= pieces size ifTrue: [ self ownCommentsAbove: after downTo: before ]
]

{ #category : 'comments' }
JSONCPieceReader >> ownCommentsOnTheLineFrom: before to: after [

	| lastLineEnd afterComma next |
	lastLineEnd := self indexOfLastLineEndFrom: before + 1 to: after - 1.
	afterComma := before = 0.
	next := after <= pieces size ifTrue: [ (pieces at: after) entry ].
	before + 2 to: after - 2 by: 2 do: [ :index |
			| piece |
			(self hasLineEndAt: index - 1) ifTrue: [ ^ self ].
			piece := pieces at: index.
			piece isComma
				ifTrue: [ afterComma := true ]
				ifFalse: [
						piece owner: ((afterComma and: [ next isNotNil and: [ lastLineEnd < index ] ])
								 ifTrue: [ next ]
								 ifFalse: [
										 before = 0
											 ifTrue: [ container ]
											 ifFalse: [ (pieces at: before) entry ] ]) ] ]
]

{ #category : 'reading' }
JSONCPieceReader >> read [

	| position before |
	position := container start + 1.
	before := 0.
	container children do: [ :entry |
			self readGapFrom: position to: entry start - 1.
			pieces addLast: ((JSONCPiece
					  kind: #entry
					  from: entry start
					  to: entry stop
					  text: nil)
					 entry: entry;
					 yourself).
			self ownCommentsFrom: before to: pieces size.
			before := pieces size.
			position := entry stop + 1 ].
	self readGapFrom: position to: container stop - 1.
	self ownCommentsFrom: before to: pieces size + 1.
	^ pieces
]

{ #category : 'reading' }
JSONCPieceReader >> readGapFrom: first to: last [

	| position |
	position := first.
	(layout tree commentsFrom: first to: last) do: [ :comment |
			self readSpacesFrom: position to: comment start - 1.
			self add: #comment from: comment start to: comment stop.
			position := comment stop + 1 ].
	self readSpacesFrom: position to: last
]

{ #category : 'reading' }
JSONCPieceReader >> readSpacesFrom: first to: last [
	"There can be a comma in them."

	first to: last do: [ :index |
			(text at: index) == $, ifTrue: [
					self add: #spaces from: first to: index - 1.
					self add: #comma from: index to: index.
					^ self add: #spaces from: index + 1 to: last ] ].
	self add: #spaces from: first to: last
]
