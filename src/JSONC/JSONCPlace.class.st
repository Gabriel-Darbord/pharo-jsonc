"
I am a part of a text, from the character `start` to the character `stop`, both counted from 1. I do not hold the text.

My subclasses say what the part is: a comment, a key with its value, or a value.
"
Class {
	#name : 'JSONCPlace',
	#superclass : 'Object',
	#instVars : [
		'start',
		'stop'
	],
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'instance creation' }
JSONCPlace class >> from: first to: last [

	^ self basicNew initializeFrom: first to: last
]

{ #category : 'initialization' }
JSONCPlace >> initializeFrom: first to: last [

	start := first.
	stop := last
]

{ #category : 'printing' }
JSONCPlace >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: self start;
		nextPutAll: ' to ';
		print: self stop;
		nextPut: $)
]

{ #category : 'accessing' }
JSONCPlace >> start [

	^ start
]

{ #category : 'accessing' }
JSONCPlace >> stop [

	^ stop
]

{ #category : 'accessing' }
JSONCPlace >> textIn: aString [

	^ aString copyFrom: self start to: self stop
]
