"
I am the place of an array or of an object, from its opening bracket to its closing one. My children are in the order of the text.
"
Class {
	#name : 'JSONCContainerNode',
	#superclass : 'JSONCNode',
	#instVars : [
		'children'
	],
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'accessing' }
JSONCContainerNode >> childAt: aKeyOrIndex ifAbsent: aBlock [
	"Answer my entry with this key or this index, counted from 1."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
JSONCContainerNode >> children [

	^ children
]

{ #category : 'private' }
JSONCContainerNode >> closeAt: aPosition children: anArray [

	stop := aPosition.
	children := anArray
]

{ #category : 'accessing' }
JSONCContainerNode >> closingBracket [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
JSONCContainerNode >> closingKind [

	^ self subclassResponsibility
]

{ #category : 'private' }
JSONCContainerNode >> containerOfValue [

	^ self
]

{ #category : 'private' }
JSONCContainerNode >> entriesBefore [

	^ children
]

{ #category : 'testing' }
JSONCContainerNode >> isContainer [

	^ true
]

{ #category : 'private' }
JSONCContainerNode >> openAfter: aCount [
	"Until I am closed, keep in the place of my children how many entries were read before them."

	children := aCount
]
