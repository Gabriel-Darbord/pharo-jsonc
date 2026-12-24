"
I am the place of an array. My children are the nodes of its elements.
"
Class {
	#name : 'JSONCArrayNode',
	#superclass : 'JSONCContainerNode',
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'accessing' }
JSONCArrayNode >> childAt: anIndex ifAbsent: aBlock [

	^ (anIndex isInteger and: [ anIndex between: 1 and: children size ])
		  ifTrue: [ children at: anIndex ]
		  ifFalse: aBlock
]

{ #category : 'accessing' }
JSONCArrayNode >> closingBracket [

	^ ']'
]

{ #category : 'accessing' }
JSONCArrayNode >> closingKind [

	^ #closeBracket
]

{ #category : 'testing' }
JSONCArrayNode >> isArray [

	^ true
]

{ #category : 'private' }
JSONCArrayNode >> pathOfValue: aNode [

	^ self path copyWith: (children identityIndexOf: aNode)
]

{ #category : 'private' }
JSONCArrayNode >> readEntryWith: aParser [

	aParser readElement
]

{ #category : 'reading' }
JSONCArrayNode >> readWith: aValueReader [

	^ children collect: [ :each | each readWith: aValueReader ]
]
