"
I write two values that are the same in JSON as the same text, to compare them. The order of the keys does not matter, and 1 is the same as 1.0. Zero and minus zero are not the same, as a reader answers two different numbers.

	JSONCCanonicalWriter is: #( 1 ) sameAs: #( 1.0 ). ""true""
"
Class {
	#name : 'JSONCCanonicalWriter',
	#superclass : 'JSONCWriter',
	#category : 'JSONC-Patching',
	#package : 'JSONC',
	#tag : 'Patching'
}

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

{ #category : 'visiting' }
JSONCCanonicalWriter >> putFloat: aFloat [

	(aFloat isFinite and: [ aFloat fractionPart = 0 and: [ aFloat ~= 0 or: [ aFloat sign >= 0 ] ] ]) ifTrue: [
		^ self putInteger: aFloat truncated ].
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
