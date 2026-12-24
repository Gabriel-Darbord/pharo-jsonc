"
I write two values that are the same in JSON as the same text, to compare them. The order of the keys does not matter, and 1 is the same as 1.0.

	JSONCCanonicalWriter is: #( 1 ) sameAs: #( 1.0 ). ""true""

Zero and minus zero are not the same, as a reader answers two different numbers. But they are equal numbers, and this is what the `test` of a JSON Patch asks:

	JSONCCanonicalWriter is: 0 equalTo: Float negativeZero. ""true""
"
Class {
	#name : 'JSONCCanonicalWriter',
	#superclass : 'JSONCWriter',
	#instVars : [
		'ignoresSignOfZero'
	],
	#category : 'JSONC-Patching',
	#package : 'JSONC',
	#tag : 'Patching'
}

{ #category : 'comparing' }
JSONCCanonicalWriter class >> is: anObject equalTo: anotherObject [
	"Compare the numbers by their value, so 0 is equal to -0."

	| writers |
	writers := {
		           self new.
		           self new }.
	writers do: [ :each | each ignoreSignOfZero ].
	^ (writers first write: anObject) = (writers last write: anotherObject)
]

{ #category : 'comparing' }
JSONCCanonicalWriter class >> is: anObject sameAs: anotherObject [

	^ (self write: anObject) = (self write: anotherObject)
]

{ #category : 'instance creation' }
JSONCCanonicalWriter class >> new [
	"JSON5 has the most numbers."

	^ super new
		  style: ((JSONCStyle for: JSONCLanguage json5)
				   compact;
				   quotesKeys: true;
				   yourself);
		  yourself
]

{ #category : 'writing' }
JSONCCanonicalWriter class >> write: anObject [

	^ self new write: anObject
]

{ #category : 'initialization' }
JSONCCanonicalWriter >> ignoreSignOfZero [

	ignoresSignOfZero := true
]

{ #category : 'initialization' }
JSONCCanonicalWriter >> initialize [

	super initialize.
	ignoresSignOfZero := false
]

{ #category : 'testing' }
JSONCCanonicalWriter >> isInteger: aFloat [
	"Only the bit of the sign makes minus zero different: it is neither less than zero nor different from it."

	(aFloat isFinite and: [ aFloat fractionPart = 0 ]) ifFalse: [ ^ false ].
	^ aFloat ~= 0 or: [ ignoresSignOfZero or: [ aFloat signBit = 0 ] ]
]

{ #category : 'visiting' }
JSONCCanonicalWriter >> putFloat: aFloat [

	(self isInteger: aFloat) ifTrue: [ ^ self putInteger: aFloat truncated ].
	super putFloat: aFloat
]

{ #category : 'visiting' }
JSONCCanonicalWriter >> putObject: aDictionary [

	| sorted |
	sorted := OrderedDictionary new: aDictionary size.
	(aDictionary keys asArray sorted: [ :one :other | one asString <= other asString ]) do: [ :key |
		sorted at: key put: (aDictionary at: key) ].
	super putObject: sorted
]
