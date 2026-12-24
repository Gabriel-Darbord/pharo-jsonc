"
I turn a path into a JSON Pointer (RFC 6901) and split a JSON Pointer.

	JSONCPointer from: #( 'a/b' 1 ). ""'/a~1b/0'""
	JSONCPointer tokensOf: '/a~1b/0'. ""#('a/b' '0')""

A path counts the entries of an array from 1, as Pharo does. A JSON Pointer counts them from 0, and only the document says if `0` is an index or a key. `JSONCDocument>>#pathAt:` finds the path of a pointer.
"
Class {
	#name : 'JSONCPointer',
	#superclass : 'Object',
	#category : 'JSONC-Patching',
	#package : 'JSONC',
	#tag : 'Patching'
}

{ #category : 'converting' }
JSONCPointer class >> from: aPath [

	^ String streamContents: [ :stream |
			  aPath do: [ :key |
					  stream nextPut: $/.
					  key isString
						  ifTrue: [ stream nextPutAll: ((key copyReplaceAll: '~' with: '~0') copyReplaceAll: '/' with: '~1') ]
						  ifFalse: [ stream print: key - 1 ] ] ]
]

{ #category : 'converting' }
JSONCPointer class >> indexFrom: aString [
	"Answer the index counted from 1, or nil when the token is no index. 01 is none."

	(aString isNotEmpty and: [ aString allSatisfy: [ :each | each between: $0 and: $9 ] ]) ifFalse: [ ^ nil ].
	(aString size > 1 and: [ aString first == $0 ]) ifTrue: [ ^ nil ].
	^ aString asInteger + 1
]

{ #category : 'converting' }
JSONCPointer class >> pathFrom: anObject [
	"Answer an array of keys and indexes. One key or one index is a path of one step."

	(anObject isString or: [ anObject isNumber ]) ifTrue: [ ^ { anObject } ].
	^ anObject asArray
]

{ #category : 'converting' }
JSONCPointer class >> tokensOf: aString [

	| tokens |
	aString isEmpty ifTrue: [ ^ #(  ) ].
	aString first == $/ ifFalse: [ JSONCEditError signal: 'Expected a JSON Pointer that starts with /, not ' , aString ].
	tokens := aString allButFirst splitOn: $/.
	^ tokens collect: [ :token | self unescape: token ] as: Array
]

{ #category : 'converting' }
JSONCPointer class >> unescape: aString [
	"Read ~1 before ~0, as RFC 6901 says: ~01 is the text ~1."

	aString doWithIndex: [ :character :index |
			(character == $~ and: [ ('01' includes: (aString at: index + 1 ifAbsent: [ $~ ])) not ]) ifTrue: [
				JSONCEditError signal: 'Expected ~0 or ~1 in the JSON Pointer token ' , aString ] ].
	^ (aString copyReplaceAll: '~1' with: '/') copyReplaceAll: '~0' with: '~'
]
