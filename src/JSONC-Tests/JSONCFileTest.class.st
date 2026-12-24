Class {
	#name : 'JSONCFileTest',
	#superclass : 'TestCase',
	#instVars : [
		'directory'
	],
	#category : 'JSONC-Tests',
	#package : 'JSONC-Tests'
}

{ #category : 'helpers' }
JSONCFileTest >> contentsOf: aFileReference [

	^ (aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]) utf8Decoded
]

{ #category : 'helpers' }
JSONCFileTest >> fileWith: aString [

	| file |
	file := directory / 'settings.json'.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: aString utf8Encoded ].
	^ file
]

{ #category : 'running' }
JSONCFileTest >> setUp [

	super setUp.
	directory := (FileLocator temp / ('jsonc-' , UUID new asString)) asFileReference.
	directory ensureCreateDirectory
]

{ #category : 'running' }
JSONCFileTest >> tearDown [

	directory ensureDeleteAll.
	super tearDown
]

{ #category : 'tests' }
JSONCFileTest >> testAFileInMemory [

	| file document |
	file := FileSystem memory root / 'settings.json5'.
	file writeStreamDo: [ :stream | stream nextPutAll: '{a: 100}' ].
	document := JSONCDocument fromFile: file.
	self assert: document language isJSON5.
	document at: 'a' put: 2.
	document save.
	self assert: file contents equals: '{a: 2}'
]

{ #category : 'tests' }
JSONCFileTest >> testAFileThatCannotBeWrittenIsNotKept [

	| file document |
	file := self fileWith: '{"a": 1}'.
	document := JSONCDocument fromFile: file.
	document at: 'a' put: 2.
	self should: [ document saveTo: directory / 'missing' / 'new.json' ] raise: JSONCFileError.
	self assert: document file equals: file.
	self assert: document hasChanges.
	document save.
	self assert: (self contentsOf: file) equals: '{"a": 2}'
]

{ #category : 'tests' }
JSONCFileTest >> testKeepsThePermissions [

	| file document |
	OSPlatform current isWindows ifTrue: [ ^ self skip ].
	file := self fileWith: '[]'.
	file permissions: (FileSystemPermission posixPermissions: 8r600).
	document := JSONCDocument fromFile: file.
	document at: 1 put: 1.
	document save.
	self assert: file permissions posixPermission equals: 8r600
]

{ #category : 'tests' }
JSONCFileTest >> testNeedsAFile [

	| document |
	document := JSONCDocument fromString: '[]'.
	self should: [ document save ] raise: JSONCFileError.
	document saveTo: directory / 'new.json'.
	self assert: (self contentsOf: directory / 'new.json') equals: '[]'.
	self assert: document file equals: directory / 'new.json'
]

{ #category : 'tests' }
JSONCFileTest >> testRefusesAFileThatChanged [

	| file document |
	file := self fileWith: '{"a": 1}'.
	document := JSONCDocument fromFile: file.
	document at: 'a' put: 2.
	self fileWith: '{"a": 3}'.
	self should: [ document save ] raise: JSONCFileError whoseDescriptionIncludes: 'settings.json changed after it was read' description: 'Nothing is lost'.
	self assert: (self contentsOf: file) equals: '{"a": 3}'.
	file delete.
	self should: [ document save ] raise: JSONCFileError.
	document saveTo: file.
	self assert: (self contentsOf: file) equals: '{"a": 2}'
]

{ #category : 'tests' }
JSONCFileTest >> testRefusesALink [

	| file link document |
	OSPlatform current isWindows ifTrue: [ ^ self skip ].
	file := self fileWith: '[]'.
	link := directory / 'link.json'.
	(OSPlatform current runCommand: ('ln -s "{1}" "{2}"' format: {
			 file fullName.
			 link fullName })) ifNotNil: [  ].
	link isSymlink ifFalse: [ ^ self skip ].
	document := JSONCDocument fromFile: link.
	document at: 1 put: 1.
	self should: [ document save ] raise: JSONCFileError whoseDescriptionIncludes: 'symbolic link' description: 'The link stays one'.
	self assert: (self contentsOf: file) equals: '[]'
]

{ #category : 'tests' }
JSONCFileTest >> testSaves [

	| file document |
	file := self fileWith: '{"a": 1} // caf' , (Character value: 233) asString.
	document := JSONCDocument fromFile: file.
	self deny: document hasChanges.
	document at: 'a' put: 22.
	self assert: document hasChanges.
	document save.
	self deny: document hasChanges.
	self assert: (self contentsOf: file) equals: '{"a": 22} // caf' , (Character value: 233) asString.
	self assert: directory entries size equals: 1.
	document at: 'a' put: 3.
	document save.
	self assert: (JSONCDocument fromFile: file) value equals: document value
]
