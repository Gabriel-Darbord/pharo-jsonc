"
I am an object in a JSONCDraft. I find an item by its key without a look at all of them. When a key is there twice, its last item counts, and the two go away together.
"
Class {
	#name : 'JSONCDraftObject',
	#superclass : 'JSONCDraftContainer',
	#instVars : [
		'keys'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'changing' }
JSONCDraftObject >> insert: anItem at: anIndex [

	keys ifNotNil: [ keys at: anItem key put: anItem ].
	super insert: anItem at: anIndex
]

{ #category : 'testing' }
JSONCDraftObject >> isObject [

	^ true
]

{ #category : 'accessing' }
JSONCDraftObject >> itemAt: aKey ifAbsent: aBlock [

	aKey isString ifFalse: [ ^ aBlock value ].
	^ self keys at: aKey asString ifAbsent: aBlock
]

{ #category : 'accessing' }
JSONCDraftObject >> keys [
	"Answer the item of each key. The last one of a key counts."

	keys ifNil: [
			keys := Dictionary new: items size.
			items do: [ :each | keys at: each key put: each ] ].
	^ keys
]

{ #category : 'changing' }
JSONCDraftObject >> remove: anItem [
	"Another item with the same key would count again, so it goes away too."

	self keys size = items size ifFalse: [ self removeOthersLike: anItem ].
	self keys removeKey: anItem key.
	super remove: anItem
]

{ #category : 'private' }
JSONCDraftObject >> removeOthersLike: anItem [

	items copy select: [ :each | each ~~ anItem and: [ each key = anItem key ] ] thenDo: [ :each | super remove: each ]
]

{ #category : 'changing' }
JSONCDraftObject >> rename: anItem to: aString [

	self keys size = items size ifFalse: [ self removeOthersLike: anItem ].
	self keys
		removeKey: anItem key;
		at: aString put: anItem.
	anItem key: aString
]

{ #category : 'accessing' }
JSONCDraftObject >> value [

	| object |
	object := OrderedDictionary new: items size.
	items do: [ :each | object at: each key put: each value value ].
	^ object
]
