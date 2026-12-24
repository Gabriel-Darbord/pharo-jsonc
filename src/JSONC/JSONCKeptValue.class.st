"
I am a value of the text that nothing changed. When my entry moves, my text goes with it.
"
Class {
	#name : 'JSONCKeptValue',
	#superclass : 'JSONCDraftValue',
	#instVars : [
		'node'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCKeptValue class >> on: aNode [

	^ self new initializeNode: aNode
]

{ #category : 'initialization' }
JSONCKeptValue >> initializeNode: aNode [

	node := aNode
]

{ #category : 'testing' }
JSONCKeptValue >> isArray [

	^ node isArray
]

{ #category : 'testing' }
JSONCKeptValue >> isObject [

	^ node isObject
]

{ #category : 'accessing' }
JSONCKeptValue >> node [

	^ node
]

{ #category : 'converting' }
JSONCKeptValue >> opened [

	^ (node isObject
		   ifTrue: [ JSONCDraftObject ]
		   ifFalse: [ JSONCDraftArray ]) on: node
]

{ #category : 'rendering' }
JSONCKeptValue >> textBy: aRenderer style: aStyle indentation: aString [

	^ aRenderer textOf: self movedTo: aString
]

{ #category : 'accessing' }
JSONCKeptValue >> value [

	^ node value
]
