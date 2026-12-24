"
I am the place of a number. In JSON5, `NaN` and `Infinity` are numbers too.
"
Class {
	#name : 'JSONCNumberNode',
	#superclass : 'JSONCNode',
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'reading' }
JSONCNumberNode >> readWith: aValueReader [

	^ aValueReader numberFrom: start to: stop
]
