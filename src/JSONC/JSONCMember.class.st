"
I am the place of a member of an object: a key, a colon and a value.

	member := (JSONCDocument fromString: '{""port"": 80}') root children first.
	member key. ""'port'""
	member valueNode text. ""'80'""

In a broken text I can have no value node. My variable `stop` holds the end of my key, and the message `stop` answers the end of my value.
"
Class {
	#name : 'JSONCMember',
	#superclass : 'JSONCNode',
	#instVars : [
		'valueNode'
	],
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'accessing' }
JSONCMember >> children [

	^ valueNode ifNil: [ #(  ) ] ifNotNil: [ :node | { node } ]
]

{ #category : 'private' }
JSONCMember >> containerOfValue [

	^ parent
]

{ #category : 'accessing' }
JSONCMember >> key [

	^ self tree valueReader keyOf: self
]

{ #category : 'accessing' }
JSONCMember >> keyStop [
	"The last character of my key, its quote included."

	^ stop
]

{ #category : 'accessing' }
JSONCMember >> path [

	^ parent path copyWith: self key
]

{ #category : 'private' }
JSONCMember >> pathOfValue: aNode [

	^ self path
]

{ #category : 'reading' }
JSONCMember >> readWith: aValueReader [

	^ valueNode ifNotNil: [ :node | node readWith: aValueReader ]
]

{ #category : 'accessing' }
JSONCMember >> stop [

	^ valueNode ifNil: [ stop ] ifNotNil: [ :node | node stop ]
]

{ #category : 'accessing' }
JSONCMember >> valueNode [
	"Answer nil when the value is missing in a broken text."

	^ valueNode
]

{ #category : 'initialization' }
JSONCMember >> valueNode: aNode [

	valueNode := aNode
]
