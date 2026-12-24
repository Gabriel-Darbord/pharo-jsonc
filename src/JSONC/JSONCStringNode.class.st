"
I am the place of a string that is a value, with its quotes. A key is part of a JSONCMember.
"
Class {
	#name : 'JSONCStringNode',
	#superclass : 'JSONCNode',
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'reading' }
JSONCStringNode >> readWith: aValueReader [

	^ aValueReader stringFrom: start to: stop
]
