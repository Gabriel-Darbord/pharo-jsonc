"
I am the place of a value in a text, or of a key with its value.

	document := JSONCDocument fromString: '{""ports"": [80, 443]}'.
	node := document nodeAt: #( 'ports' 2 ).
	node text. ""'443'""
	node value. ""443""
	node path. ""#('ports' 2)""
	node start. ""16""

My parent is the array, the member or the tree that holds me. I find the text through it.
"
Class {
	#name : 'JSONCNode',
	#superclass : 'JSONCPlace',
	#instVars : [
		'parent'
	],
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'instance creation' }
JSONCNode class >> from: first to: last in: aParent [

	^ self basicNew initializeFrom: first to: last in: aParent
]

{ #category : 'testing' }
JSONCNode class >> isAbstract [

	^ self == JSONCNode
]

{ #category : 'accessing' }
JSONCNode >> children [

	^ #(  )
]

{ #category : 'accessing' }
JSONCNode >> container [
	"Answer the array or the object I am an entry of, or whose member has me as its value. The root has none."

	^ parent containerOfValue
]

{ #category : 'initialization' }
JSONCNode >> initializeFrom: first to: last in: aParent [

	start := first.
	stop := last.
	parent := aParent
]

{ #category : 'testing' }
JSONCNode >> isArray [

	^ false
]

{ #category : 'testing' }
JSONCNode >> isContainer [

	^ self isArray or: [ self isObject ]
]

{ #category : 'testing' }
JSONCNode >> isObject [

	^ false
]

{ #category : 'accessing' }
JSONCNode >> parent [
	"The array or the member that holds me, or the tree when I am the root."

	^ parent
]

{ #category : 'accessing' }
JSONCNode >> path [
	"Answer the keys and the indexes, counted from 1, that lead to me from the root."

	^ parent pathOfValue: self
]

{ #category : 'reading' }
JSONCNode >> readWith: aValueReader [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
JSONCNode >> text [

	^ self textIn: self tree text
]

{ #category : 'accessing' }
JSONCNode >> tree [

	^ parent tree
]

{ #category : 'accessing' }
JSONCNode >> value [
	"Answer what I hold as plain Pharo objects."

	^ self readWith: self tree valueReader
]

{ #category : 'accessing' }
JSONCNode >> valueNode [
	"Answer the node of the value: an entry of an array is its own value, and one of an object has it."

	^ self
]
