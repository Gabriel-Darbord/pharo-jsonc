"
I am an array or an object whose entries can change. My items are the entries as they will be. My node is the one I was in the text. It is nil when I am new.
"
Class {
	#name : 'JSONCDraftContainer',
	#superclass : 'JSONCDraftValue',
	#instVars : [
		'node',
		'items',
		'isTouched',
		'lastIndex'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCDraftContainer class >> on: aNode [

	^ self new initializeNode: aNode
]

{ #category : 'rendering' }
JSONCDraftContainer >> addEditsTo: aRenderer [
	"When no entry came or went, only the ones in place can have a change."

	isTouched ifTrue: [ ^ aRenderer addEditsOfBody: self ].
	items do: [ :each | aRenderer addEditsOfItem: each in: node ]
]

{ #category : 'changing' }
JSONCDraftContainer >> addLast: anItem [

	self insert: anItem at: items size + 1
]

{ #category : 'accessing' }
JSONCDraftContainer >> indexOf: anItem [
	"Many changes come in the order of the entries, so look around the last answer first."

	| below above |
	below := lastIndex min: items size.
	above := below + 1.
	[ below > 0 or: [ above <= items size ] ] whileTrue: [
			(below > 0 and: [ (items at: below) == anItem ]) ifTrue: [ ^ lastIndex := below ].
			(above <= items size and: [ (items at: above) == anItem ]) ifTrue: [ ^ lastIndex := above ].
			below := below - 1.
			above := above + 1 ].
	^ 0
]

{ #category : 'initialization' }
JSONCDraftContainer >> initialize [

	super initialize.
	items := OrderedCollection new.
	isTouched := false.
	lastIndex := 1
]

{ #category : 'initialization' }
JSONCDraftContainer >> initializeNode: aNode [

	node := aNode.
	items := aNode children collect: [ :each | JSONCDraftItem entry: each ] as: OrderedCollection
]

{ #category : 'changing' }
JSONCDraftContainer >> insert: anItem after: anotherItem [

	self insert: anItem at: (self indexOf: anotherItem) + 1.
	anItem isBeforeNext: false
]

{ #category : 'changing' }
JSONCDraftContainer >> insert: anItem at: anIndex [
	"An item that is not the last one goes just before the next one."

	isTouched := true.
	anItem isBeforeNext: anIndex <= items size.
	items add: anItem beforeIndex: anIndex
]

{ #category : 'changing' }
JSONCDraftContainer >> insert: anItem before: anotherItem [

	self insert: anItem at: (self indexOf: anotherItem)
]

{ #category : 'accessing' }
JSONCDraftContainer >> itemAt: aKeyOrIndex ifAbsent: aBlock [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
JSONCDraftContainer >> items [

	^ items
]

{ #category : 'accessing' }
JSONCDraftContainer >> node [

	^ node
]

{ #category : 'converting' }
JSONCDraftContainer >> opened [

	^ self
]

{ #category : 'changing' }
JSONCDraftContainer >> remove: anItem [

	self removeAt: (self indexOf: anItem)
]

{ #category : 'changing' }
JSONCDraftContainer >> removeAt: anIndex [

	isTouched := true.
	items removeAt: anIndex
]

{ #category : 'accessing' }
JSONCDraftContainer >> size [

	^ items size
]

{ #category : 'rendering' }
JSONCDraftContainer >> textBy: aRenderer style: aStyle indentation: aString [

	node ifNotNil: [ ^ aRenderer textOf: self movedTo: aString ].
	items isEmpty ifTrue: [
			^ self isObject
				  ifTrue: [ '{}' ]
				  ifFalse: [ '[]' ] ].
	^ (JSONCBody
		   new: self
		   style: aStyle
		   indentation: aString
		   renderer: aRenderer) text
]
