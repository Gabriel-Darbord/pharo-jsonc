"
I am a JSON Patch (RFC 6902): a list of operations that change one document into another.

	patch := JSONCPatch from: #( 1 2 ) to: #( 1 3 4 ).
	patch operations.
	JSONCWriter write: patch operations. ""the patch, as JSON""

	document applyPatch: patch.
	document applyPatch: (JSONCReader json read: '[{""""op"""": """"remove"""", """"path"""": """"/a""""}]')

`from:to:` compares the entries of objects by key and those of arrays with a JSONCArrayDiff, and only names what is different. It writes `add`, `remove` and `replace`. I apply `move`, `copy` and `test` too.
"
Class {
	#name : 'JSONCPatch',
	#superclass : 'Object',
	#instVars : [
		'operations'
	],
	#category : 'JSONC-Patching',
	#package : 'JSONC',
	#tag : 'Patching'
}

{ #category : 'instance creation' }
JSONCPatch class >> from: anObject to: anotherObject [

	^ self new
		  from: anObject to: anotherObject at: #(  );
		  yourself
]

{ #category : 'instance creation' }
JSONCPatch class >> on: aCollection [
	"The operations are dictionaries, as a reader answers them."

	^ self new initializeOperations: aCollection
]

{ #category : 'private' }
JSONCPatch >> add: aString at: aPath [

	^ operations addLast: (OrderedDictionary new
			   at: 'op' put: aString;
			   at: 'path' put: (JSONCPointer from: aPath);
			   yourself)
]

{ #category : 'private' }
JSONCPatch >> add: aString at: aPath value: anObject [

	(self add: aString at: aPath) at: 'value' put: anObject
]

{ #category : 'applying' }
JSONCPatch >> apply: anOperation to: aDraft [

	| name pointer |
	name := self member: 'op' of: anOperation.
	pointer := self member: 'path' of: anOperation.
	name = 'add' ifTrue: [ ^ aDraft addAtPointer: pointer value: (self member: 'value' of: anOperation) ].
	name = 'remove' ifTrue: [ ^ aDraft remove: (aDraft pathAt: pointer) ].
	name = 'replace' ifTrue: [ ^ aDraft replace: (aDraft pathAt: pointer) with: (self member: 'value' of: anOperation) ].
	name = 'move' ifTrue: [ ^ aDraft moveFromPointer: (self member: 'from' of: anOperation) to: pointer ].
	name = 'copy' ifTrue: [
		^ aDraft addAtPointer: pointer value: (aDraft at: (aDraft pathAt: (self member: 'from' of: anOperation))) ].
	name = 'test' ifTrue: [ ^ aDraft test: (aDraft pathAt: pointer) is: (self member: 'value' of: anOperation) ].
	JSONCEditError signal: 'Expected add, remove, replace, move, copy or test, not ' , name printString
]

{ #category : 'applying' }
JSONCPatch >> applyTo: aDraft [

	operations doWithIndex: [ :operation :index |
			[ self apply: operation to: aDraft ]
				on: JSONCEditError
				do: [ :error |
						JSONCEditError new
							path: error path message: ('Operation {1} of the patch: {2}' format: {
											 index.
											 error messageText });
							signal ] ]
]

{ #category : 'comparing values' }
JSONCPatch >> from: old to: new at: aPath [

	(old isDictionary and: [ new isDictionary ]) ifTrue: [ ^ self fromObject: old to: new at: aPath ].
	((self isArray: old) and: [ self isArray: new ]) ifTrue: [ ^ self fromArray: old to: new at: aPath ].
	(JSONCCanonicalWriter is: old sameAs: new) ifFalse: [ self add: 'replace' at: aPath value: new ]
]

{ #category : 'comparing values' }
JSONCPatch >> fromArray: old to: new at: aPath [
	"The index is the one in the array as it is after the operations before."

	| oldElements newElements index |
	oldElements := old asArray readStream.
	newElements := new asArray readStream.
	index := 1.
	(JSONCArrayDiff from: old to: new) steps do: [ :step |
			| path before after |
			path := aPath copyWith: index.
			step == #add ifFalse: [ before := oldElements next ].
			step == #remove ifFalse: [
					after := newElements next.
					index := index + 1 ].
			step == #add ifTrue: [ self add: 'add' at: path value: after ].
			step == #remove ifTrue: [ self add: 'remove' at: path ].
			step == #change ifTrue: [ self from: before to: after at: path ] ]
]

{ #category : 'comparing values' }
JSONCPatch >> fromObject: old to: new at: aPath [

	old keysDo: [ :key | (new includesKey: key) ifFalse: [ self add: 'remove' at: (aPath copyWith: key) ] ].
	new keysAndValuesDo: [ :key :value |
			(old includesKey: key)
				ifTrue: [ self from: (old at: key) to: value at: (aPath copyWith: key) ]
				ifFalse: [ self add: 'add' at: (aPath copyWith: key) value: value ] ]
]

{ #category : 'initialization' }
JSONCPatch >> initialize [

	super initialize.
	operations := OrderedCollection new
]

{ #category : 'initialization' }
JSONCPatch >> initializeOperations: aCollection [

	operations := aCollection
]

{ #category : 'comparing values' }
JSONCPatch >> isArray: anObject [

	^ anObject isCollection and: [ (anObject isString or: [ anObject isDictionary ]) not ]
]

{ #category : 'private' }
JSONCPatch >> member: aKey of: anOperation [

	| value |
	anOperation isDictionary ifFalse: [ JSONCEditError signal: 'Expected an object with the member op' ].
	value := anOperation at: aKey ifAbsent: [ ^ JSONCEditError signal: 'Expected the member ' , aKey ].
	(aKey = 'value' or: [ value isString ]) ifFalse: [ JSONCEditError signal: 'Expected a string in the member ' , aKey ].
	^ value
]

{ #category : 'accessing' }
JSONCPatch >> operations [

	^ operations asArray
]
