"
I am a text with the places of what it holds. A JSONCReader makes me.

	tree := JSONCReader jsonc treeOf: '[1, 2] // two numbers'.
	tree root children size. ""2""
	tree comments size. ""1""

I do not keep the spaces, the commas and the colons: they are in the text, between two places. A tree that keeps them all takes several times more memory; docs/performance.md gives the numbers.

When the text is broken, `problems` says where, and `root` holds what can be understood. It is nil when there is no value at all.
"
Class {
	#name : 'JSONCTree',
	#superclass : 'Object',
	#instVars : [
		'text',
		'reader',
		'root',
		'comments',
		'problems'
	],
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'instance creation' }
JSONCTree class >> on: aString reader: aReader [

	^ self new initializeText: aString reader: aReader
]

{ #category : 'accessing' }
JSONCTree >> comments [
	"Answer the places of the comments, in the order of the text."

	^ comments
]

{ #category : 'accessing' }
JSONCTree >> commentsFrom: first to: last [
	"Answer the comments between these places of the text."

	| from to |
	from := self indexOfCommentAfter: first.
	to := from.
	[ to <= comments size and: [ (comments at: to) start <= last ] ] whileTrue: [ to := to + 1 ].
	^ comments copyFrom: from to: to - 1
]

{ #category : 'private' }
JSONCTree >> containerOfValue [

	^ nil
]

{ #category : 'private' }
JSONCTree >> indexOfCommentAfter: aPosition [

	| low high |
	low := 1.
	high := comments size.
	[ low <= high ] whileTrue: [
			| middle |
			middle := low + high // 2.
			(comments at: middle) start < aPosition
				ifTrue: [ low := middle + 1 ]
				ifFalse: [ high := middle - 1 ] ].
	^ low
]

{ #category : 'initialization' }
JSONCTree >> initializeText: aString reader: aReader [

	text := aString.
	reader := aReader
]

{ #category : 'accessing' }
JSONCTree >> language [

	^ reader language
]

{ #category : 'accessing' }
JSONCTree >> nodeAt: aPath ifAbsent: aBlock [
	"Answer the node of the value at the end of these keys and indexes."

	^ aPath inject: (root ifNil: [ ^ aBlock value ]) into: [ :node :key |
			  node isContainer ifFalse: [ ^ aBlock value ].
			  (node childAt: key ifAbsent: [ ^ aBlock value ]) valueNode ifNil: [ ^ aBlock value ] ]
]

{ #category : 'private' }
JSONCTree >> pathOfValue: aNode [

	^ #(  )
]

{ #category : 'accessing' }
JSONCTree >> problems [

	^ problems
]

{ #category : 'accessing' }
JSONCTree >> reader [

	^ reader
]

{ #category : 'accessing' }
JSONCTree >> root [
	"Answer the node of the whole value. It is nil when a broken text has none."

	^ root
]

{ #category : 'initialization' }
JSONCTree >> root: aNode comments: aCollection problems: anotherCollection [

	root := aNode.
	comments := aCollection.
	problems := anotherCollection
]

{ #category : 'accessing' }
JSONCTree >> text [

	^ text
]

{ #category : 'accessing' }
JSONCTree >> tree [

	^ self
]

{ #category : 'accessing' }
JSONCTree >> value [

	^ root ifNotNil: [ :node | node value ]
]

{ #category : 'accessing' }
JSONCTree >> valueReader [

	^ JSONCValueReader on: text reader: reader
]
