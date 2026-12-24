"
I am an array in a JSONCDraft.
"
Class {
	#name : 'JSONCDraftArray',
	#superclass : 'JSONCDraftContainer',
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'testing' }
JSONCDraftArray >> isArray [

	^ true
]

{ #category : 'accessing' }
JSONCDraftArray >> itemAt: anIndex ifAbsent: aBlock [

	^ (anIndex isInteger and: [ anIndex between: 1 and: items size ])
		  ifTrue: [ items at: anIndex ]
		  ifFalse: aBlock
]

{ #category : 'accessing' }
JSONCDraftArray >> value [

	^ items collect: [ :each | each value value ] as: Array
]
