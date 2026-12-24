"
I am an error at a place in a value. My path has the keys, and the indexes counted from 1, that lead to it. My message ends with the same path as a JSON Pointer, which counts from 0.
"
Class {
	#name : 'JSONCPathError',
	#superclass : 'JSONCError',
	#instVars : [
		'path'
	],
	#category : 'JSONC-Errors',
	#package : 'JSONC',
	#tag : 'Errors'
}

{ #category : 'signaling' }
JSONCPathError class >> signal: aString at: aPath [

	^ self new
		  path: aPath message: (aPath isEmpty
				   ifTrue: [ aString , ' at the root' ]
				   ifFalse: [ aString , ' at ' , (JSONCPointer from: aPath) ]);
		  signal
]

{ #category : 'initialization' }
JSONCPathError >> initialize [

	super initialize.
	path := #(  )
]

{ #category : 'accessing' }
JSONCPathError >> path [

	^ path
]

{ #category : 'initialization' }
JSONCPathError >> path: aPath message: aString [

	path := aPath asArray.
	self messageText: aString
]
