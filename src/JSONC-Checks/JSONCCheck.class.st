"
I let the programs in checks/ ask this library what it does, so that they can compare it with other libraries. A file has one request on each line, as JSON, and I write one answer on each line.

	JSONCCheck answer: 'requests.jsonl' to: 'answers.jsonl'.

	(JSONCCheck new answerTo: (JSONCReader json read: '{
		""""do"""": """"edit"""", """"text"""": """"[1]"""", """"steps"""": [ { """"op"""": """"put"""", """"path"""": [0], """"value"""": 2 } ] }')) at: 'texts'. """"#('[2]')""""

In a request, a path counts the elements of an array from 0, as those programs do.
"
Class {
	#name : 'JSONCCheck',
	#superclass : 'Object',
	#instVars : [
		'reader'
	],
	#category : 'JSONC-Checks',
	#package : 'JSONC-Checks'
}

{ #category : 'answering' }
JSONCCheck class >> answer: requestsPath to: answersPath [
	"The two are names of files. An error that is not one of this library stops the check."

	requestsPath asFileReference binaryReadStreamDo: [ :requests |
			answersPath asFileReference
				ensureDelete;
				binaryWriteStreamDo: [ :answers |
						[ requests atEnd ] whileFalse: [
									answers
										nextPutAll: (self answerLine: (requests upTo: 10));
										nextPut: 10 ] ] ]
]

{ #category : 'answering' }
JSONCCheck class >> answerLine: aByteArray [

	| style |
	style := (JSONCStyle for: JSONCLanguage json)
		         compact;
		         yourself.
	^ JSONCUTF8 encode: ((JSONCWriter on: style) write: (self new answerTo: (JSONCReader json readUTF8: aByteArray)))
]

{ #category : 'answering' }
JSONCCheck >> answer: aName to: aRequest in: answer [

	aName = 'read' ifTrue: [ ^ self read: aRequest in: answer ].
	aName = 'broken' ifTrue: [ ^ self readBroken: aRequest in: answer ].
	aName = 'edit' ifTrue: [ ^ self edit: aRequest in: answer ].
	aName = 'format' ifTrue: [ ^ self format: aRequest in: answer ].
	aName = 'bytes' ifTrue: [ ^ self copyBytes: aRequest in: answer ].
	aName = 'patch' ifTrue: [ ^ self patch: aRequest in: answer ].
	aName = 'write' ifTrue: [ ^ self write: aRequest in: answer ].
	self error: 'Unknown request ' , aName
]

{ #category : 'answering' }
JSONCCheck >> answer: aRequest withFault: aName in: answer [
	"A fault can lead to any error."

	| fault |
	fault := JSONCPlantedFault named: aName.
	[ fault during: [ self answer: (aRequest at: 'do') to: aRequest in: answer ] ]
		on: Error
		do: [ :error | answer at: 'error' put: (self describe: error) ]
]

{ #category : 'answering' }
JSONCCheck >> answerTo: aRequest [

	| answer |
	answer := OrderedDictionary new.
	reader := JSONCReader on: (self languageNamed: (aRequest at: 'language' ifAbsent: [ 'jsonc' ])).
	aRequest at: 'depth' ifPresent: [ :depth | reader maximumDepth: depth ].
	aRequest at: 'id' ifPresent: [ :id | answer at: 'id' put: id ].
	[
		aRequest
			at: 'fault'
			ifPresent: [ :name | self answer: aRequest withFault: name in: answer ]
			ifAbsent: [ self answer: (aRequest at: 'do') to: aRequest in: answer ] ]
		on: JSONCError
		do: [ :error | answer at: 'error' put: (self describe: error) ].
	^ answer
]

{ #category : 'private' }
JSONCCheck >> asText: anObject [
	"JSON5 has NaN and the infinities."

	^ JSONCWriter write: anObject language: JSONCLanguage json5
]

{ #category : 'private' }
JSONCCheck >> bytesOf: aRequest [

	^ aRequest
		  at: 'file'
		  ifPresent: [ :name | name asFileReference binaryReadStreamDo: [ :stream | stream upToEnd ] ]
		  ifAbsent: [ JSONCUTF8 encode: (aRequest at: 'text') ]
]

{ #category : 'requests' }
JSONCCheck >> copyBytes: aRequest in: answer [
	"Read a file and write it to another one."

	| document |
	document := JSONCDocument fromUTF8: (self bytesOf: aRequest) reader: reader.
	(aRequest at: 'to') asFileReference binaryWriteStreamDo: [ :stream | document writeTo: stream ].
	answer at: 'size' put: document utf8Contents size
]

{ #category : 'private' }
JSONCCheck >> describe: anError [

	^ OrderedDictionary new
		  at: 'class' put: anError class name asString;
		  at: 'message' put: anError messageText;
		  yourself
]

{ #category : 'private' }
JSONCCheck >> describeNode: aNode [
	"Answer its place, then its children."

	| children |
	children := aNode isContainer
		            ifTrue: [ aNode children ]
		            ifFalse: [
				            aNode valueNode == aNode
					            ifTrue: [ #(  ) ]
					            ifFalse: [ aNode valueNode ifNil: [ #(  ) ] ifNotNil: [ :value | { value } ] ] ].
	^ (self describePlace: aNode) , (children collect: [ :each | self describeNode: each ] as: Array)
]

{ #category : 'private' }
JSONCCheck >> describePlace: aPlace [
	"Answer the offset and the length."

	^ {
		  (aPlace start - 1).
		  (aPlace stop - aPlace start + 1) }
]

{ #category : 'private' }
JSONCCheck >> describeProblem: aProblem [

	^ OrderedDictionary new
		  at: 'kind' put: aProblem kind asString;
		  at: 'offset' put: aProblem start - 1;
		  at: 'length' put: aProblem stop - aProblem start + 1;
		  at: 'message' put: aProblem messageText;
		  yourself
]

{ #category : 'requests' }
JSONCCheck >> edit: aRequest in: answer [
	"Answer the text after each step. A step that is an error has its message there, and changes nothing."

	| document bytes |
	bytes := self bytesOf: aRequest.
	document := (aRequest at: 'broken' ifAbsent: [ false ])
		            ifTrue: [ JSONCDocument fromBrokenUTF8: bytes reader: reader ]
		            ifFalse: [ JSONCDocument fromUTF8: bytes reader: reader ].
	answer at: 'texts' put: ((aRequest at: 'steps') collect: [ :step |
				 [
					 self make: step in: document.
					 document contents ]
					 on: JSONCEditError
					 do: [ :error | self describe: error ] ])
]

{ #category : 'private' }
JSONCCheck >> format: aTree as: aRequest with: aFormatter [

	| edits |
	edits := aRequest
		         at: 'path'
		         ifPresent: [ aFormatter editsOf: aTree at: (aTree nodeAt: (self pathOf: aRequest at: 'path') ifAbsent: [ nil ]) ]
		         ifAbsent: [
				         aRequest
					         at: 'range'
					         ifPresent: [ :range | aFormatter editsOf: aTree from: range first + 1 to: range sum ]
					         ifAbsent: [ aFormatter editsOf: aTree ] ].
	^ JSONCTextEdit apply: edits to: aTree text
]

{ #category : 'requests' }
JSONCCheck >> format: aRequest in: answer [
	"Without options, format as the document does. With `path`, format one value, and with `range`, the lines of a place: its offset and its length. `again` is the text formatted twice, and `againWithSameFormatter` too, when `again` is another text."

	| tree formatter text newTree again |
	tree := reader brokenTreeOfUTF8: (self bytesOf: aRequest).
	formatter := self formatterFor: aRequest tree: tree.
	text := self format: tree as: aRequest with: formatter.
	newTree := reader brokenTreeOf: text.
	again := self format: newTree as: aRequest with: (self formatterFor: aRequest tree: newTree).
	answer at: 'text' put: text.
	answer at: 'again' put: again.
	again = text ifFalse: [ answer at: 'againWithSameFormatter' put: (self format: newTree as: aRequest with: formatter) ]
]

{ #category : 'private' }
JSONCCheck >> formatterFor: aRequest tree: aTree [

	^ aRequest
		  at: 'options'
		  ifPresent: [ :options | self formatterFrom: options tree: aTree ]
		  ifAbsent: [ JSONCFormatter like: aTree ]
]

{ #category : 'private' }
JSONCCheck >> formatterFrom: options tree: aTree [
	"The options of jsonc-parser. There, `keepLines` keeps the last line end too."

	| indentation keepsLines addsLineEnd |
	indentation := (options at: 'insertSpaces')
		               ifTrue: [ String new: (options at: 'tabSize') withAll: Character space ]
		               ifFalse: [ String tab ].
	keepsLines := options at: 'keepLines'.
	addsLineEnd := options at: 'insertFinalNewline'.
	^ (JSONCFormatter like: aTree)
		  indentation: indentation;
		  tabWidth: (options at: 'tabSize');
		  objectPadding: ' ';
		  arrayPadding: ' ';
		  keepsBlankLines: false;
		  keepsLines: keepsLines;
		  endsWithLineEnd: ((keepsLines and: [ addsLineEnd not ]) ifFalse: [ addsLineEnd ]);
		  yourself
]

{ #category : 'private' }
JSONCCheck >> languageNamed: aString [

	aString = 'json' ifTrue: [ ^ JSONCLanguage json ].
	aString = 'json5' ifTrue: [ ^ JSONCLanguage json5 ].
	aString = 'jsonc-strict' ifTrue: [ ^ JSONCLanguage jsoncWithoutTrailingCommas ].
	^ JSONCLanguage jsonc
]

{ #category : 'requests' }
JSONCCheck >> make: aStep in: aDocument [

	| operation path value |
	operation := aStep at: 'op'.
	path := self pathOf: aStep at: 'path'.
	value := aStep at: 'json5' ifPresent: [ :text | JSONCReader json5 read: text ] ifAbsent: [ aStep at: 'value' ifAbsent: [ nil ] ].
	operation = 'put' ifTrue: [
			aStep at: 'before' ifPresent: [ :key | ^ aDocument at: path put: value before: key ].
			aStep at: 'after' ifPresent: [ :key | ^ aDocument at: path put: value after: key ].
			^ aDocument at: path put: value ].
	operation = 'insert' ifTrue: [ ^ aDocument at: path insert: value ].
	operation = 'remove' ifTrue: [ ^ aDocument remove: path ].
	operation = 'rename' ifTrue: [ ^ aDocument rename: path to: (aStep at: 'key') ].
	operation = 'copy' ifTrue: [ ^ aDocument copy: path to: (self pathOf: aStep at: 'to') ].
	operation = 'move' ifTrue: [
			aStep at: 'before' ifPresent: [ :key | ^ aDocument move: path to: (self pathOf: aStep at: 'to') before: key ].
			aStep at: 'after' ifPresent: [ :key | ^ aDocument move: path to: (self pathOf: aStep at: 'to') after: key ].
			^ aDocument move: path to: (self pathOf: aStep at: 'to') ].
	operation = 'patch' ifTrue: [ ^ aDocument applyPatch: value ].
	operation = 'merge' ifTrue: [ ^ aDocument mergePatch: value ].
	self error: 'Unknown operation ' , operation
]

{ #category : 'requests' }
JSONCCheck >> patch: aRequest in: answer [

	answer at: 'patch' put: (JSONCPatch from: (aRequest at: 'from') to: (aRequest at: 'to')) operations
]

{ #category : 'private' }
JSONCCheck >> pathOf: aStep at: aKey [

	^ (aStep at: aKey ifAbsent: [ #(  ) ]) collect: [ :each |
			  each isInteger
				  ifTrue: [ each + 1 ]
				  ifFalse: [ each ] ]
]

{ #category : 'requests' }
JSONCCheck >> read: aRequest in: answer [

	answer at: 'value' put: (self asText: (reader readUTF8: (self bytesOf: aRequest)))
]

{ #category : 'requests' }
JSONCCheck >> readBroken: aRequest in: answer [

	| tree |
	tree := reader brokenTreeOfUTF8: (self bytesOf: aRequest).
	tree root ifNotNil: [ :root |
			answer at: 'value' put: (self asText: tree value).
			answer at: 'tree' put: (self describeNode: root) ].
	answer at: 'comments' put: (tree comments collect: [ :each | self describePlace: each ]).
	answer at: 'problems' put: (tree problems collect: [ :each | self describeProblem: each ])
]

{ #category : 'requests' }
JSONCCheck >> write: aRequest in: answer [

	answer at: 'text' put: (JSONCWriter write: (aRequest at: 'value') language: reader language)
]
