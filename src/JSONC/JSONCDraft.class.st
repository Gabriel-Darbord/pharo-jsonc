"
I am a document while it changes. `JSONCDocument>>#change:` gives me to its block. I understand every change that a document does, and I answer the values as they are after the changes before.

	document change: [ :draft |
		draft at: #( 'editor' 'tabSize' ) put: 4.
		draft remove: #( 'window' ) ]

The text changes once, at the end, and only if nothing failed.
"
Class {
	#name : 'JSONCDraft',
	#superclass : 'Object',
	#instVars : [
		'tree',
		'root'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCDraft class >> on: aTree [

	^ self new initializeTree: aTree
]

{ #category : 'private' }
JSONCDraft >> add: aDraftValue at: aPath [
	"There is no value here yet."

	aPath isEmpty ifTrue: [ ^ root value: aDraftValue ].
	self insert: (JSONCDraftItem key: aPath last value: aDraftValue) at: aPath
]

{ #category : 'patching' }
JSONCDraft >> addAtPointer: aPointer value: anObject [
	"Insert an element in an array. In an object, set the member or add it."

	| path item |
	path := self pathAt: aPointer.
	item := (path isNotEmpty and: [ path last isInteger ]) ifFalse: [ self itemAt: path ifAbsent: [ nil ] ].
	item ifNil: [ self add: (JSONCNewValue on: anObject) at: path ] ifNotNil: [ self update: item with: anObject ]
]

{ #category : 'patching' }
JSONCDraft >> applyPatch: aPatch [
	"Take a JSONCPatch or its operations."

	(aPatch isCollection
		 ifTrue: [ JSONCPatch on: aPatch ]
		 ifFalse: [ aPatch ]) applyTo: self
]

{ #category : 'accessing' }
JSONCDraft >> at: aPath [

	^ (self itemAt: (self pathFrom: aPath)) value value
]

{ #category : 'accessing' }
JSONCDraft >> at: aPath ifAbsent: aBlock [

	^ (self itemAt: (self pathFrom: aPath) ifAbsent: [ ^ aBlock value ]) value value
]

{ #category : 'changing' }
JSONCDraft >> at: aPath insert: anObject [
	"Put a new element in an array, before the one that has this index now. The index after the last one adds it at the end."

	| path |
	path := self pathFrom: aPath.
	self insert: (JSONCDraftItem value: (JSONCNewValue on: anObject)) at: path.
	^ anObject
]

{ #category : 'changing' }
JSONCDraft >> at: aPath put: anObject [
	"Set the value of an entry, or add it at the end of its array or object. Make the objects and arrays that are missing on the way. When the old and the new value are both objects, or both arrays, only the entries that are different change."

	| path item |
	path := self pathFrom: aPath.
	item := self itemAt: path ifAbsent: [ nil ].
	item ifNotNil: [ self update: item with: anObject ] ifNil: [ self add: (JSONCNewValue on: anObject) at: path ].
	^ anObject
]

{ #category : 'changing' }
JSONCDraft >> at: aPath put: anObject after: aKey [

	self at: aPath put: anObject.
	self place: (self pathFrom: aPath) after: aKey.
	^ anObject
]

{ #category : 'changing' }
JSONCDraft >> at: aPath put: anObject before: aKey [
	"Put a member before another one of the same object."

	self at: aPath put: anObject.
	self place: (self pathFrom: aPath) before: aKey.
	^ anObject
]

{ #category : 'private' }
JSONCDraft >> checkAbsent: aPath [

	(self includesPath: aPath) ifTrue: [ JSONCEditError signal: 'Expected no value yet' at: aPath ]
]

{ #category : 'private' }
JSONCDraft >> containerAt: aPath [

	| value |
	value := (self itemAt: aPath) value.
	(value isObject or: [ value isArray ]) ifFalse: [ JSONCEditError signal: 'Expected an array or an object' at: aPath ].
	^ (self itemAt: aPath) open
]

{ #category : 'private' }
JSONCDraft >> containerAt: aPath forKey: aKey [
	"Answer an object for a string and an array for an index. Make it when it is not there."

	| container |
	(self itemAt: aPath ifAbsent: [ nil ]) ifNil: [
			self
				add: (aKey isString
						 ifTrue: [ JSONCDraftObject new ]
						 ifFalse: [ JSONCDraftArray new ])
				at: aPath ].
	container := (self itemAt: aPath) value.
	(aKey isString
		 ifTrue: [ container isObject ]
		 ifFalse: [ container isArray ]) ifFalse: [
			JSONCEditError
				signal: (aKey isString
						 ifTrue: [ 'Expected an object' ]
						 ifFalse: [ 'Expected an array' ])
				at: aPath ].
	^ (self itemAt: aPath) open
]

{ #category : 'changing' }
JSONCDraft >> copy: aPath to: anotherPath [
	"Write the value a second time, without its comments."

	self at: anotherPath put: (self at: aPath)
]

{ #category : 'accessing' }
JSONCDraft >> edits [
	"Answer the changes of the text that make the document what I am."

	^ JSONCRenderer editsOf: root in: tree
]

{ #category : 'testing' }
JSONCDraft >> includesPath: aPath [

	self itemAt: (self pathFrom: aPath) ifAbsent: [ ^ false ].
	^ true
]

{ #category : 'initialization' }
JSONCDraft >> initializeTree: aTree [

	tree := aTree.
	root := aTree root ifNil: [ JSONCDraftItem value: nil ] ifNotNil: [ :node | JSONCDraftItem entry: node ]
]

{ #category : 'private' }
JSONCDraft >> insert: anItem at: aPath [

	| container |
	container := self containerAt: aPath allButLast forKey: aPath last.
	container isObject ifTrue: [
			anItem key: aPath last asString.
			^ container addLast: anItem ].
	(aPath last isInteger and: [ aPath last between: 1 and: container size + 1 ]) ifFalse: [
		JSONCEditError signal: 'Expected an index of the array, or the one after the last' at: aPath ].
	anItem key: nil.
	container insert: anItem at: aPath last
]

{ #category : 'private' }
JSONCDraft >> itemAt: aPath [

	^ self itemAt: aPath ifAbsent: [ JSONCEditError signal: 'Expected a value' at: aPath ]
]

{ #category : 'private' }
JSONCDraft >> itemAt: aPath ifAbsent: aBlock [

	root value ifNil: [ ^ aBlock value ].
	^ aPath inject: root into: [ :item :key |
			  (item value isObject or: [ item value isArray ]) ifFalse: [ ^ aBlock value ].
			  item open itemAt: key ifAbsent: [ ^ aBlock value ] ]
]

{ #category : 'private' }
JSONCDraft >> keyFor: aToken in: aContainer at: aPath [

	aContainer isObject ifTrue: [ ^ aToken ].
	aToken = '-' ifTrue: [ ^ aContainer size + 1 ].
	^ (JSONCPointer indexFrom: aToken) ifNil: [
		  JSONCEditError signal: ('Expected an index, not {1},' format: { aToken printString }) at: aPath ]
]

{ #category : 'updating' }
JSONCDraft >> make: aStep at: anIndex of: aContainer with: anObject [

	aStep == #change ifTrue: [ self update: (aContainer items at: anIndex) with: anObject ].
	aStep == #add ifTrue: [ aContainer insert: (JSONCDraftItem value: (JSONCNewValue on: anObject)) at: anIndex ]
]

{ #category : 'patching' }
JSONCDraft >> merge: anObject at: aKey into: aContainer [

	| item |
	item := aContainer itemAt: aKey ifAbsent: [ nil ].
	anObject ifNil: [ ^ item ifNotNil: [ aContainer remove: item ] ].
	item ifNotNil: [ ^ self merge: anObject into: item ].
	aContainer addLast: (JSONCDraftItem key: aKey value: (JSONCNewValue on: (self withoutNulls: anObject)))
]

{ #category : 'patching' }
JSONCDraft >> merge: aPatch into: anItem [

	aPatch isDictionary ifFalse: [
			anItem value ifNil: [ ^ anItem value: (JSONCNewValue on: aPatch) ].
			^ self update: anItem with: aPatch ].
	(anItem value isNotNil and: [ anItem value isObject ]) ifFalse: [
		^ anItem value: (JSONCNewValue on: (self withoutNulls: aPatch)) ].
	aPatch keysAndValuesDo: [ :key :value | self merge: value at: key asString into: anItem open ]
]

{ #category : 'patching' }
JSONCDraft >> mergePatch: anObject [
	"Apply a JSON Merge Patch (RFC 7396): each member sets the one with the same key, and null removes it."

	self merge: anObject into: root
]

{ #category : 'changing' }
JSONCDraft >> move: aPath to: anotherPath [
	"Take an entry away and put it at another place, with its comments. The second path is read when the entry is away: this changes the indexes in the same array."

	| from to |
	from := self pathFrom: aPath.
	to := self pathFrom: anotherPath.
	from = to ifTrue: [ ^ self itemAt: from ].
	self move: from to: [ to ] checking: (to size > from size and: [ (to first: from size) = from ])
]

{ #category : 'changing' }
JSONCDraft >> move: aPath to: anotherPath after: aKey [

	self move: aPath to: anotherPath.
	self place: (self pathFrom: anotherPath) after: aKey
]

{ #category : 'changing' }
JSONCDraft >> move: aPath to: anotherPath before: aKey [

	self move: aPath to: anotherPath.
	self place: (self pathFrom: anotherPath) before: aKey
]

{ #category : 'private' }
JSONCDraft >> move: aPath to: aBlock checking: isInside [
	"The block answers the new path when the entry is away."

	| item to existing |
	item := self itemAt: aPath.
	isInside ifTrue: [ JSONCEditError signal: 'Expected a place that is not inside the entry that moves' at: aPath ].
	self remove: aPath.
	to := aBlock value.
	to isEmpty ifTrue: [ ^ root value: item value ].
	existing := to last isString ifTrue: [ self itemAt: to ifAbsent: [ nil ] ].
	existing ifNotNil: [ ^ existing value: item value ].
	self insert: (item asMovedTo: to last) at: to
]

{ #category : 'patching' }
JSONCDraft >> moveFromPointer: aPointer to: anotherPointer [

	aPointer = anotherPointer ifTrue: [ ^ self itemAt: (self pathAt: aPointer) ].
	self move: (self pathAt: aPointer) to: [ self pathAt: anotherPointer ] checking: (anotherPointer beginsWith: aPointer , '/')
]

{ #category : 'patching' }
JSONCDraft >> pathAt: aPointer [
	"Answer the path of a JSON Pointer. Everything before its last token must be there."

	| path |
	path := #(  ).
	(JSONCPointer tokensOf: aPointer) do: [ :token |
		path := path copyWith: (self keyFor: token in: (self containerAt: path) at: path) ].
	^ path
]

{ #category : 'private' }
JSONCDraft >> pathFrom: anObject [

	^ JSONCPointer pathFrom: anObject
]

{ #category : 'private' }
JSONCDraft >> place: aPath after: aKey [

	self place: aPath near: aKey with: [ :container :item :other | container insert: item after: other ]
]

{ #category : 'private' }
JSONCDraft >> place: aPath before: aKey [

	self place: aPath near: aKey with: [ :container :item :other | container insert: item before: other ]
]

{ #category : 'private' }
JSONCDraft >> place: aPath near: aKey with: aBlock [

	| container item other |
	container := self containerAt: aPath allButLast forKey: ''.
	other := self itemAt: (aPath allButLast copyWith: aKey).
	item := self itemAt: aPath.
	item == other ifTrue: [ ^ self ].
	container remove: item.
	item isInPlace ifTrue: [ item := item asMovedTo: item key ].
	aBlock value: container value: item value: other
]

{ #category : 'changing' }
JSONCDraft >> remove: aPath [

	| path item |
	path := self pathFrom: aPath.
	item := self itemAt: path.
	path isEmpty ifTrue: [ JSONCEditError signal: 'Expected an entry to remove, not the whole value' at: path ].
	(self containerAt: path allButLast) remove: item
]

{ #category : 'changing' }
JSONCDraft >> rename: aPath to: aString [
	"Change the key of a member. It stays where it is."

	| path item container |
	path := self pathFrom: aPath.
	item := self itemAt: path.
	container := path isEmpty ifFalse: [ self containerAt: path allButLast ].
	(container isNotNil and: [ container isObject ]) ifFalse: [ JSONCEditError signal: 'Expected a member of an object' at: path ].
	item key = aString asString ifTrue: [ ^ self ].
	self checkAbsent: (path allButLast copyWith: aString asString).
	container rename: item to: aString asString
]

{ #category : 'changing' }
JSONCDraft >> replace: aPath with: anObject [
	"There must be a value already."

	self update: (self itemAt: (self pathFrom: aPath)) with: anObject
]

{ #category : 'patching' }
JSONCDraft >> test: aPath is: anObject [

	(JSONCCanonicalWriter is: (self at: aPath) equalTo: anObject) ifFalse: [
		JSONCEditError signal: 'Expected another value' at: (self pathFrom: aPath) ]
]

{ #category : 'updating' }
JSONCDraft >> update: anItem with: anObject [
	"Change only what is different, so that the rest keeps its text and its comments."

	| old new |
	old := anItem value.
	new := JSONCNewValue on: anObject.
	(old isObject and: [ new isObject ]) ifTrue: [ ^ self updateObject: anItem open with: anObject ].
	(old isArray and: [ new isArray ]) ifTrue: [ ^ self updateArray: anItem open with: anObject asArray ].
	(JSONCCanonicalWriter is: old value sameAs: anObject) ifFalse: [ anItem value: new ]
]

{ #category : 'updating' }
JSONCDraft >> updateArray: aContainer with: anArray [

	| index elements |
	index := 1.
	elements := anArray readStream.
	(JSONCArrayDiff from: aContainer value to: anArray) steps do: [ :step |
			step == #remove
				ifTrue: [ aContainer removeAt: index ]
				ifFalse: [
						self
							make: step
							at: index
							of: aContainer
							with: elements next.
						index := index + 1 ] ]
]

{ #category : 'updating' }
JSONCDraft >> updateObject: aContainer with: aDictionary [

	| keys |
	keys := aDictionary keys collect: [ :each | each asString ] as: Set.
	aContainer items copy reject: [ :item | keys includes: item key ] thenDo: [ :item | aContainer remove: item ].
	aDictionary keysAndValuesDo: [ :key :value |
			(aContainer itemAt: key asString ifAbsent: [ nil ])
				ifNil: [ aContainer addLast: (JSONCDraftItem key: key asString value: (JSONCNewValue on: value)) ]
				ifNotNil: [ :item | self update: item with: value ] ]
]

{ #category : 'accessing' }
JSONCDraft >> value [

	^ self at: #(  )
]

{ #category : 'patching' }
JSONCDraft >> withoutNulls: anObject [
	"In a merge patch, null in a new object says that there is no such member. Null in an array stays."

	| result |
	anObject isDictionary ifFalse: [ ^ anObject ].
	result := OrderedDictionary new.
	anObject keysAndValuesDo: [ :key :value | value ifNotNil: [ result at: key put: (self withoutNulls: value) ] ].
	^ result
]
