"
I am an entry in a JSONCDraft: a value, and a key when I am in an object.

- An entry of the text is in place, and its node is my entry. My value and my key can change.
- An entry that moves is not in place. My entry is then the node it comes from, with the comments that go with it.
- A new entry has no node.

`isBeforeNext` says that I was put before the next entry, and not after the one before me. It matters when there are comments or empty lines between the two.
"
Class {
	#name : 'JSONCDraftItem',
	#superclass : 'Object',
	#instVars : [
		'key',
		'value',
		'entry',
		'isInPlace',
		'isBeforeNext'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCDraftItem class >> entry: aNode [
	"Answer the item of an entry that is in the text."

	^ self new initializeEntry: aNode
]

{ #category : 'instance creation' }
JSONCDraftItem class >> key: aString value: aDraftValue [

	^ self new initializeKey: aString value: aDraftValue
]

{ #category : 'instance creation' }
JSONCDraftItem class >> value: aDraftValue [

	^ self key: nil value: aDraftValue
]

{ #category : 'converting' }
JSONCDraftItem >> asMovedTo: aKey [
	"Answer an item for another place. It keeps my text and my comments."

	^ self copy
		  setMoved;
		  key: aKey;
		  yourself
]

{ #category : 'testing' }
JSONCDraftItem >> comesFromMember [
	"Answer whether I was a key with a value in the text."

	^ entry isNotNil and: [ entry valueNode ~~ entry ]
]

{ #category : 'accessing' }
JSONCDraftItem >> entry [

	^ entry
]

{ #category : 'testing' }
JSONCDraftItem >> hasKeyOfEntry [

	^ self comesFromMember and: [ key = entry key ]
]

{ #category : 'initialization' }
JSONCDraftItem >> initialize [

	super initialize.
	isInPlace := false.
	isBeforeNext := false
]

{ #category : 'initialization' }
JSONCDraftItem >> initializeEntry: aNode [

	entry := aNode.
	isInPlace := true.
	value := JSONCKeptValue on: aNode valueNode.
	self comesFromMember ifTrue: [ key := aNode key ]
]

{ #category : 'initialization' }
JSONCDraftItem >> initializeKey: aString value: aDraftValue [

	key := aString.
	value := aDraftValue
]

{ #category : 'accessing' }
JSONCDraftItem >> isBeforeNext [

	^ isBeforeNext
]

{ #category : 'accessing' }
JSONCDraftItem >> isBeforeNext: aBoolean [

	isBeforeNext := aBoolean
]

{ #category : 'testing' }
JSONCDraftItem >> isInPlace [

	^ isInPlace
]

{ #category : 'accessing' }
JSONCDraftItem >> key [

	^ key
]

{ #category : 'accessing' }
JSONCDraftItem >> key: aString [

	key := aString
]

{ #category : 'accessing' }
JSONCDraftItem >> open [
	"Answer my array or object, ready to change."

	^ value := value opened
]

{ #category : 'private' }
JSONCDraftItem >> setMoved [

	isInPlace := false.
	isBeforeNext := false
]

{ #category : 'accessing' }
JSONCDraftItem >> value [

	^ value
]

{ #category : 'accessing' }
JSONCDraftItem >> value: aDraftValue [

	value := aDraftValue
]
