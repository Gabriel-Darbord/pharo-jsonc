"
I am a value that is not in the text yet: plain Pharo objects, which a JSONCWriter writes.
"
Class {
	#name : 'JSONCNewValue',
	#superclass : 'JSONCDraftValue',
	#instVars : [
		'value'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCNewValue class >> on: anObject [

	^ self new initializeValue: anObject
]

{ #category : 'initialization' }
JSONCNewValue >> initializeValue: anObject [

	value := anObject
]

{ #category : 'testing' }
JSONCNewValue >> isArray [

	^ value isCollection and: [ (value isString or: [ value isDictionary ]) not ]
]

{ #category : 'testing' }
JSONCNewValue >> isObject [

	^ value isDictionary
]

{ #category : 'converting' }
JSONCNewValue >> opened [

	| container |
	self isArray ifTrue: [
			container := JSONCDraftArray new.
			value do: [ :each | container addLast: (JSONCDraftItem value: (self class on: each)) ].
			^ container ].
	container := JSONCDraftObject new.
	value keysAndValuesDo: [ :key :each | container addLast: (JSONCDraftItem key: key asString value: (self class on: each)) ].
	^ container
]

{ #category : 'rendering' }
JSONCNewValue >> textBy: aRenderer style: aStyle indentation: aString [

	^ (JSONCWriter on: aStyle)
		  indentation: aString;
		  write: value
]

{ #category : 'accessing' }
JSONCNewValue >> value [

	^ value
]
