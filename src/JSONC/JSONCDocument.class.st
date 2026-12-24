"
I am a JSON, JSON with comments or JSON5 text that you can edit by path. Only the text at the place of the edit changes: the comments, the order and the spaces of the rest stay as they are.

	document := JSONCDocument fromString: '{
	  // How wide a tab is
	  ""tabSize"": 2,
	  ""rulers"": [80]
	}'.
	document at: 'tabSize' put: 4.
	document at: #( 'rulers' 2 ) put: 120.
	document contents.

A path is an array of keys and indexes. The first index is 1. One key or one index can stand for a path of one step.

Each edit makes a new text and reads it again. Many edits are faster together, and then either all of them happen or none:

	document change: [ :draft |
		draft remove: 'rulers'.
		draft rename: 'tabSize' to: 'indentSize' ]

Every edit answers the JSONCTextEdits it made. An edit that is not possible signals a JSONCEditError and changes nothing.

I read JSON with comments and trailing commas when nobody says another language.
"
Class {
	#name : 'JSONCDocument',
	#superclass : 'Object',
	#instVars : [
		'tree',
		'file',
		'savedText'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCDocument class >> fromBrokenString: aString [
	"Read what can be understood. See problems."

	^ self fromBrokenString: aString reader: JSONCReader jsonc
]

{ #category : 'instance creation' }
JSONCDocument class >> fromBrokenString: aString reader: aReader [

	^ self on: (aReader brokenTreeOf: aString)
]

{ #category : 'instance creation' }
JSONCDocument class >> fromBrokenUTF8: aByteArray reader: aReader [

	^ self on: (aReader brokenTreeOfUTF8: aByteArray)
]

{ #category : 'instance creation' }
JSONCDocument class >> fromFile: aFileReference [
	"A file whose name ends with .json5 is JSON5. Every other one is JSON with comments, as many programs accept comments in a .json file."

	^ self fromFile: aFileReference reader: (JSONCReader on: (aFileReference extension asLowercase = 'json5'
				    ifTrue: [ JSONCLanguage json5 ]
				    ifFalse: [ JSONCLanguage jsonc ]))
]

{ #category : 'instance creation' }
JSONCDocument class >> fromFile: aFileReference language: aLanguage [

	^ self fromFile: aFileReference reader: (JSONCReader on: aLanguage)
]

{ #category : 'instance creation' }
JSONCDocument class >> fromFile: aFileReference reader: aReader [

	| document |
	document := self fromUTF8: (aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]) reader: aReader.
	^ document
		  file: aFileReference text: document contents;
		  yourself
]

{ #category : 'instance creation' }
JSONCDocument class >> fromString: aString [
	"Read JSON with comments. Signal a JSONCParseError when it is broken."

	^ self fromString: aString reader: JSONCReader jsonc
]

{ #category : 'instance creation' }
JSONCDocument class >> fromString: aString language: aLanguage [

	^ self fromString: aString reader: (JSONCReader on: aLanguage)
]

{ #category : 'instance creation' }
JSONCDocument class >> fromString: aString reader: aReader [
	"The reader has the language and the limits."

	^ self on: (aReader treeOf: aString)
]

{ #category : 'instance creation' }
JSONCDocument class >> fromUTF8: aByteArray [

	^ self fromUTF8: aByteArray reader: JSONCReader jsonc
]

{ #category : 'instance creation' }
JSONCDocument class >> fromUTF8: aByteArray reader: aReader [

	^ self on: (aReader treeOf: (aReader decode: aByteArray))
]

{ #category : 'instance creation' }
JSONCDocument class >> on: aTree [

	^ self new initializeTree: aTree
]

{ #category : 'patching' }
JSONCDocument >> applyPatch: aPatch [
	"Apply a JSONCPatch, or the array of operations of a JSON Patch (RFC 6902)."

	^ self change: [ :draft | draft applyPatch: aPatch ]
]

{ #category : 'accessing' }
JSONCDocument >> at: aPath [

	^ (self nodeAt: aPath) value
]

{ #category : 'accessing' }
JSONCDocument >> at: aPath ifAbsent: aBlock [

	^ (self nodeAt: aPath ifAbsent: [ ^ aBlock value ]) value
]

{ #category : 'changing' }
JSONCDocument >> at: aPath insert: anObject [
	"Add an element to an array, at this index."

	^ self change: [ :draft | draft at: aPath insert: anObject ]
]

{ #category : 'changing' }
JSONCDocument >> at: aPath put: anObject [
	"Set a value, or add it at the end of its array or object. The objects and arrays that are missing on the way are made."

	^ self change: [ :draft | draft at: aPath put: anObject ]
]

{ #category : 'changing' }
JSONCDocument >> at: aPath put: anObject after: aKey [

	^ self change: [ :draft | draft at: aPath put: anObject after: aKey ]
]

{ #category : 'changing' }
JSONCDocument >> at: aPath put: anObject before: aKey [
	"Set a member and place it before another one of the same object."

	^ self change: [ :draft | draft at: aPath put: anObject before: aKey ]
]

{ #category : 'testing' }
JSONCDocument >> canChange [
	"A broken text cannot, as nobody can say what an edit of it means. But a text with no value at all can get one."

	^ tree problems isEmpty or: [ tree root isNil and: [ tree problems allSatisfy: [ :each | each kind == #valueExpected ] ] ]
]

{ #category : 'changing' }
JSONCDocument >> change: aBlock [
	"Give the block a JSONCDraft with my operations, then make all its changes at once. After an error I am as before."

	| draft |
	self checkCanChange.
	draft := JSONCDraft on: tree.
	aBlock value: draft.
	^ self make: draft edits
]

{ #category : 'private' }
JSONCDocument >> checkCanChange [

	self canChange ifFalse: [ JSONCEditError signal: 'Expected a text without errors, but ' , tree problems first messageText ]
]

{ #category : 'accessing' }
JSONCDocument >> comments [

	^ tree comments
]

{ #category : 'accessing' }
JSONCDocument >> contents [
	"Answer the text. Without an edit, it is the text I was read from."

	^ tree text
]

{ #category : 'changing' }
JSONCDocument >> copy: aPath to: anotherPath [
	"Write a value a second time, without its comments."

	^ self change: [ :draft | draft copy: aPath to: anotherPath ]
]

{ #category : 'accessing' }
JSONCDocument >> file [

	^ file
]

{ #category : 'initialization' }
JSONCDocument >> file: aFileReference text: aString [
	"The file holds this text."

	file := aFileReference.
	savedText := aString
]

{ #category : 'formatting' }
JSONCDocument >> format [
	"Give each entry its line, with the indentation that I have already. Only spaces and line ends change."

	^ self formatWith: (JSONCFormatter like: tree)
]

{ #category : 'formatting' }
JSONCDocument >> formatAt: aPath [
	"Format one value. Nothing outside it changes."

	^ self formatAt: aPath with: (JSONCFormatter like: tree)
]

{ #category : 'formatting' }
JSONCDocument >> formatAt: aPath with: aFormatter [

	self checkCanChange.
	^ self make: (aFormatter editsOf: tree at: (self nodeAt: aPath))
]

{ #category : 'formatting' }
JSONCDocument >> formatWith: aFormatter [

	self checkCanChange.
	^ self make: (aFormatter editsOf: tree)
]

{ #category : 'testing' }
JSONCDocument >> hasChanges [
	"Answer whether my text is not the one of my file."

	^ tree text ~= savedText
]

{ #category : 'testing' }
JSONCDocument >> includesPath: aPath [

	self nodeAt: aPath ifAbsent: [ ^ false ].
	^ true
]

{ #category : 'initialization' }
JSONCDocument >> initializeTree: aTree [

	tree := aTree
]

{ #category : 'accessing' }
JSONCDocument >> language [

	^ tree language
]

{ #category : 'private' }
JSONCDocument >> make: aCollection [
	"Make these JSONCTextEdits and read the new text. Answer them."

	| edits |
	edits := aCollection asArray.
	edits isEmpty ifFalse: [ tree := tree reader treeOf: (JSONCTextEdit apply: edits to: tree text) ].
	^ edits
]

{ #category : 'patching' }
JSONCDocument >> mergePatch: anObject [
	"Apply a JSON Merge Patch (RFC 7396)."

	^ self change: [ :draft | draft mergePatch: anObject ]
]

{ #category : 'changing' }
JSONCDocument >> move: aPath to: anotherPath [
	"Take an entry to another place, with its comments. The second path counts the entries without it."

	^ self change: [ :draft | draft move: aPath to: anotherPath ]
]

{ #category : 'changing' }
JSONCDocument >> move: aPath to: anotherPath after: aKey [

	^ self change: [ :draft | draft move: aPath to: anotherPath after: aKey ]
]

{ #category : 'changing' }
JSONCDocument >> move: aPath to: anotherPath before: aKey [

	^ self change: [ :draft | draft move: aPath to: anotherPath before: aKey ]
]

{ #category : 'accessing' }
JSONCDocument >> nodeAt: aPath [
	"Answer the place in the text of the value at this path."

	^ self nodeAt: aPath ifAbsent: [ JSONCEditError signal: 'Expected a value' at: (JSONCPointer pathFrom: aPath) ]
]

{ #category : 'accessing' }
JSONCDocument >> nodeAt: aPath ifAbsent: aBlock [

	^ tree nodeAt: (JSONCPointer pathFrom: aPath) ifAbsent: aBlock
]

{ #category : 'patching' }
JSONCDocument >> patchTo: anObject [
	"Answer the JSONCPatch that would make my value this one."

	^ JSONCPatch from: self value to: anObject
]

{ #category : 'printing' }
JSONCDocument >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	tree text size <= 60
		ifTrue: [ aStream nextPutAll: tree text ]
		ifFalse: [
				aStream
					next: 57 putAll: tree text startingAt: 1;
					nextPutAll: '...' ].
	aStream nextPut: $)
]

{ #category : 'accessing' }
JSONCDocument >> problems [
	"Answer the JSONCProblems of a broken text."

	^ tree problems
]

{ #category : 'changing' }
JSONCDocument >> remove: aPath [
	"Take an entry away, with the comments that belong to it."

	^ self change: [ :draft | draft remove: aPath ]
]

{ #category : 'changing' }
JSONCDocument >> rename: aPath to: aString [
	"Change the key of a member."

	^ self change: [ :draft | draft rename: aPath to: aString ]
]

{ #category : 'private' }
JSONCDocument >> replace: aFileReference holding: oldBytes [

	(JSONCFile on: aFileReference) replace: oldBytes with: self utf8Contents.
	self file: aFileReference text: tree text
]

{ #category : 'writing' }
JSONCDocument >> save [
	"Replace the file I was read from, in one step. When another program changed it meanwhile, signal a JSONCFileError and write nothing."

	file ifNil: [ JSONCFileError signal: 'Expected a document that has a file. Send saveTo: with one' ].
	self replace: file holding: (savedText ifNotNil: [ :text | JSONCUTF8 encode: text ])
]

{ #category : 'writing' }
JSONCDocument >> saveTo: aFileReference [
	"Write a file, over the one that is there. It is my file from now on. When it cannot be written, I keep the file I have."

	self replace: aFileReference holding: nil
]

{ #category : 'accessing' }
JSONCDocument >> tree [

	^ tree
]

{ #category : 'patching' }
JSONCDocument >> updateTo: anObject [
	"Make my value this one, with the smallest changes."

	^ self at: #(  ) put: anObject
]

{ #category : 'accessing' }
JSONCDocument >> utf8Contents [

	^ JSONCUTF8 encode: tree text
]

{ #category : 'accessing' }
JSONCDocument >> value [
	"Answer plain dictionaries and arrays. A change of them does not change me."

	^ tree value
]

{ #category : 'writing' }
JSONCDocument >> writeTo: aBinaryStream [

	aBinaryStream nextPutAll: self utf8Contents
]
