"
I read a text and answer its value, in plain Pharo objects: an OrderedDictionary, an Array, a String, a number, true, false or nil.

	JSONCReader read: '{""""tabSize"""": 4 /* spaces */}'. ""an OrderedDictionary('tabSize'->4 )""
	JSONCReader json read: '[1, 2]'. ""#(1 2)""
	JSONCReader json5 read: '{size: .5}'.

`json`, `jsonc` and `json5` answer a reader of this language. `read:` on my class is short for `jsonc read:`.

I have options, for text from people you do not know and for the cases that JSON does not define:

	JSONCReader json
		maximumSize: 1000000;
		maximumDepth: 50;
		refuseDuplicateKeys;
		read: aString

- `maximumDepth:` is 1000 when you do not set it. `maximumSize:` has no limit. It counts characters for a string and bytes for a file.
- `maximumNumberLength:` is 1000 characters. The time to read a number grows faster than its length.
- A key that is there twice has its last value. `refuseDuplicateKeys` makes it an error.
- A number too large for a float, such as 1e999, is an error. `readLargeNumbersAsInfinity` answers infinity, as JavaScript does.

All my errors are a JSONCParseError, with a line and a column. docs/reading.md says more.
"
Class {
	#name : 'JSONCReader',
	#superclass : 'Object',
	#instVars : [
		'language',
		'maximumDepth',
		'maximumSize',
		'maximumNumberLength',
		'duplicateKeys',
		'largeNumbers'
	],
	#category : 'JSONC-Reading',
	#package : 'JSONC',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
JSONCReader class >> json [

	^ self on: JSONCLanguage json
]

{ #category : 'instance creation' }
JSONCReader class >> json5 [

	^ self on: JSONCLanguage json5
]

{ #category : 'instance creation' }
JSONCReader class >> jsonc [

	^ self on: JSONCLanguage jsonc
]

{ #category : 'instance creation' }
JSONCReader class >> on: aLanguage [

	^ self new
		  language: aLanguage;
		  yourself
]

{ #category : 'reading' }
JSONCReader class >> read: aString [
	"Answer the value of JSON with comments."

	^ self jsonc read: aString
]

{ #category : 'reading' }
JSONCReader class >> read: aString language: aLanguage [

	^ (self on: aLanguage) read: aString
]

{ #category : 'trees' }
JSONCReader >> brokenTreeOf: aString [
	"Answer the places of what can be understood. The tree has all the problems, in the order of the text. A limit is still an error."

	^ self brokenTreeOf: aString problems: #(  )
]

{ #category : 'private' }
JSONCReader >> brokenTreeOf: aString problems: aCollection [
	"Add the problems of the text to the ones that are known."

	| problems places tree |
	problems := aCollection asOrderedCollection.
	places := problems collect: [ :each | each start ] as: Set.
	tree := self
		        treeOf: aString
		        onProblem: [ :problem |
		        (problem kind == #surrogate and: [ places includes: problem start ]) ifFalse: [ problems addLast: problem ] ].
	^ tree
		  root: tree root comments: tree comments problems: (problems asArray sorted: [ :one :other | one start <= other start ]);
		  yourself
]

{ #category : 'reading' }
JSONCReader >> brokenTreeOfUTF8: aByteArray [
	"As brokenTreeOf:. Bytes that are not UTF-8 are problems too, and each one is a character from U+DC80 to U+DCFF in the text."

	| problems text |
	self checkSizeOf: aByteArray in: ''.
	problems := OrderedCollection new.
	text := JSONCUTF8 decode: aByteArray onProblem: [ :problem | problems addLast: problem ].
	^ self brokenTreeOf: text problems: problems
]

{ #category : 'private' }
JSONCReader >> checkSizeOf: aCollection in: aString [

	(maximumSize isNil or: [ aCollection size <= maximumSize ]) ifTrue: [ ^ self ].
	(JSONCProblem
		 kind: #tooLarge
		 detail: maximumSize printString
		 in: aString
		 from: 1
		 to: aString size) signal
]

{ #category : 'reading' }
JSONCReader >> decode: aByteArray [

	self checkSizeOf: aByteArray in: ''.
	^ JSONCUTF8 decode: aByteArray
]

{ #category : 'initialization' }
JSONCReader >> initialize [

	super initialize.
	language := JSONCLanguage jsonc.
	maximumDepth := 1000.
	maximumNumberLength := 1000.
	duplicateKeys := #last.
	largeNumbers := #refuse
]

{ #category : 'accessing' }
JSONCReader >> language [

	^ language
]

{ #category : 'accessing' }
JSONCReader >> language: aLanguage [

	language := aLanguage
]

{ #category : 'options' }
JSONCReader >> maximumDepth [

	^ maximumDepth
]

{ #category : 'options' }
JSONCReader >> maximumDepth: anInteger [
	"How many arrays and objects can be inside each other."

	maximumDepth := anInteger
]

{ #category : 'options' }
JSONCReader >> maximumNumberLength [

	^ maximumNumberLength
]

{ #category : 'options' }
JSONCReader >> maximumNumberLength: anInteger [
	"How many characters a number can have. It is checked when its value is read."

	maximumNumberLength := anInteger
]

{ #category : 'options' }
JSONCReader >> maximumSize: anInteger [
	"How many characters a string can have, or how many bytes a file. Nil means no limit."

	maximumSize := anInteger
]

{ #category : 'reading' }
JSONCReader >> read: aString [
	"Answer the value of the text."

	^ (self treeOf: aString) value
]

{ #category : 'reading' }
JSONCReader >> readFile: aFileReference [

	^ self readUTF8: (aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ])
]

{ #category : 'options' }
JSONCReader >> readLargeNumbersAsInfinity [

	largeNumbers := #infinity
]

{ #category : 'reading' }
JSONCReader >> readUTF8: aByteArray [

	^ self read: (self decode: aByteArray)
]

{ #category : 'options' }
JSONCReader >> readsLargeNumbersAsInfinity [

	^ largeNumbers == #infinity
]

{ #category : 'options' }
JSONCReader >> refuseDuplicateKeys [

	duplicateKeys := #refuse
]

{ #category : 'options' }
JSONCReader >> refusesDuplicateKeys [

	^ duplicateKeys == #refuse
]

{ #category : 'trees' }
JSONCReader >> treeOf: aString [
	"Answer the places of what the text holds. Signal its first problem."

	^ self treeOf: aString onProblem: [ :problem | problem signal ]
]

{ #category : 'private' }
JSONCReader >> treeOf: aString onProblem: aBlock [

	| tree parser |
	self checkSizeOf: aString in: aString.
	tree := JSONCTree on: aString reader: self copy.
	parser := JSONCParser on: aString language: language.
	parser
		maximumDepth: maximumDepth;
		problemBlock: aBlock.
	^ tree
		  root: (parser parseIn: tree) comments: parser comments asArray problems: #(  );
		  yourself
]
