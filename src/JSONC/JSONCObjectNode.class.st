"
I am the place of an object. My children are its members. A key that is there twice has two members.
"
Class {
	#name : 'JSONCObjectNode',
	#superclass : 'JSONCContainerNode',
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'accessing' }
JSONCObjectNode >> childAt: aKey ifAbsent: aBlock [
	"When a key is there twice, the last one counts."

	| valueReader |
	valueReader := self tree valueReader.
	children reverseDo: [ :member | (member valueNode isNotNil and: [ (valueReader keyOf: member) = aKey ]) ifTrue: [ ^ member ] ].
	^ aBlock value
]

{ #category : 'accessing' }
JSONCObjectNode >> closingBracket [

	^ '}'
]

{ #category : 'accessing' }
JSONCObjectNode >> closingKind [

	^ #closeBrace
]

{ #category : 'testing' }
JSONCObjectNode >> isObject [

	^ true
]

{ #category : 'private' }
JSONCObjectNode >> readEntryWith: aParser [

	aParser readMember
]

{ #category : 'reading' }
JSONCObjectNode >> readWith: aValueReader [

	^ aValueReader objectFrom: children
]
