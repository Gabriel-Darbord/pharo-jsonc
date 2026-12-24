"
I am one piece of what is between the brackets of an array or an object: spaces, a comma, a comment or a whole entry. A JSONCPieceReader makes me from the text, and then I have places in it. A JSONCBody makes new ones, which have only a text.

A comment has an owner: the entry it goes away with, its container, or nil when it belongs to nobody.
"
Class {
	#name : 'JSONCPiece',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'start',
		'stop',
		'text',
		'owner',
		'entry',
		'item',
		'isRemoved',
		'spacesBefore'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCPiece class >> comma [

	^ self kind: #comma text: ','
]

{ #category : 'instance creation' }
JSONCPiece class >> comment: aString [

	^ self kind: #comment text: aString
]

{ #category : 'instance creation' }
JSONCPiece class >> entry: aString [

	^ self kind: #entry text: aString
]

{ #category : 'instance creation' }
JSONCPiece class >> kind: aSymbol from: first to: last text: aString [

	^ self new
		  initializeKind: aSymbol
		  from: first
		  to: last
		  text: aString
]

{ #category : 'instance creation' }
JSONCPiece class >> kind: aSymbol text: aString [
	"A piece that is not in the text yet."

	^ self
		  kind: aSymbol
		  from: nil
		  to: nil
		  text: aString
]

{ #category : 'instance creation' }
JSONCPiece class >> spaces: aString [

	^ self kind: #spaces text: aString
]

{ #category : 'accessing' }
JSONCPiece >> entry [
	"The node of the entry that I am in the text."

	^ entry
]

{ #category : 'accessing' }
JSONCPiece >> entry: aNode [

	entry := aNode
]

{ #category : 'initialization' }
JSONCPiece >> initializeKind: aSymbol from: first to: last text: aString [

	kind := aSymbol.
	start := first.
	stop := last.
	text := aString.
	isRemoved := false
]

{ #category : 'testing' }
JSONCPiece >> isComma [

	^ kind == #comma
]

{ #category : 'testing' }
JSONCPiece >> isComment [

	^ kind == #comment
]

{ #category : 'testing' }
JSONCPiece >> isEntry [

	^ kind == #entry
]

{ #category : 'testing' }
JSONCPiece >> isLineComment [

	^ self isComment and: [ text beginsWith: '//' ]
]

{ #category : 'testing' }
JSONCPiece >> isNew [

	^ start isNil
]

{ #category : 'testing' }
JSONCPiece >> isRemoved [

	^ isRemoved
]

{ #category : 'accessing' }
JSONCPiece >> item [

	^ item
]

{ #category : 'accessing' }
JSONCPiece >> item: anItem [

	item := anItem
]

{ #category : 'accessing' }
JSONCPiece >> owner [

	^ owner
]

{ #category : 'accessing' }
JSONCPiece >> owner: aNode [

	owner := aNode
]

{ #category : 'printing' }
JSONCPiece >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: kind;
		space;
		print: (text ifNil: [ entry ]);
		nextPut: $)
]

{ #category : 'accessing' }
JSONCPiece >> remove [

	isRemoved := true
]

{ #category : 'accessing' }
JSONCPiece >> spacesBefore [
	"Answer the line end and the indentation that a new comment must have before it, or nil when it can be anywhere."

	^ spacesBefore
]

{ #category : 'accessing' }
JSONCPiece >> spacesBefore: aString [

	spacesBefore := aString
]

{ #category : 'accessing' }
JSONCPiece >> start [

	^ start
]

{ #category : 'accessing' }
JSONCPiece >> stop [

	^ stop
]

{ #category : 'accessing' }
JSONCPiece >> text [
	"An entry that is in the text has none: only its places matter."

	^ text
]
