"
I replace a file in one step, so that it always holds the old text or the new one, never a part of one.

	(JSONCFile on: 'settings.json' asFileReference) replace: oldBytes with: newBytes

1. I write the new bytes to a temporary file in the same directory, with the permissions of the file. Its name is that of the file with a point before it, and a unique end.
2. I read the temporary file again: a full disk can cut a file without an error.
3. I check that the file still holds the old bytes. Another program could have changed it.
4. I rename the temporary file over the file. The operating system does this in one step.

When the image dies before the last step, the old file is complete, and the temporary file stays there.

I refuse a symbolic link and a file with several hard links, as the other names would keep the old text. In a file system in memory I write directly.
"
Class {
	#name : 'JSONCFile',
	#superclass : 'Object',
	#instVars : [
		'reference',
		'temporary',
		'permissions'
	],
	#category : 'JSONC-Files',
	#package : 'JSONC',
	#tag : 'Files'
}

{ #category : 'instance creation' }
JSONCFile class >> on: aFileReference [

	^ self new initializeReference: aFileReference
]

{ #category : 'checking' }
JSONCFile >> checkCanBeReplaced [

	reference isSymlink ifTrue: [ self refuse: 'is a symbolic link: name the file it points to' ].
	reference isRegular ifFalse: [ self refuse: 'is not a regular file' ].
	reference numberOfHardLinks > 1 ifTrue: [ self refuse: 'has other hard links, which would keep the old text' ].
	reference isWritable ifFalse: [ self refuse: 'cannot be written' ].
	permissions := reference permissions
]

{ #category : 'checking' }
JSONCFile >> checkHolds: oldBytes [

	oldBytes ifNil: [ ^ self ].
	reference exists ifFalse: [ self refuse: 'is no longer there' ].
	(reference binaryReadStreamDo: [ :stream | stream upToEnd ]) = oldBytes ifFalse: [ self refuse: 'changed after it was read' ]
]

{ #category : 'writing' }
JSONCFile >> discard [
	"Remove the temporary file, if it is still there."

	temporary ifNotNil: [ :file | file deleteIfAbsent: [ ] ].
	temporary := nil
]

{ #category : 'initialization' }
JSONCFile >> initializeReference: aFileReference [

	reference := aFileReference asAbsolute
]

{ #category : 'private' }
JSONCFile >> refuse: aString [

	JSONCFileError signal: ('{1} {2}' format: {
				 reference basename.
				 aString })
]

{ #category : 'writing' }
JSONCFile >> renameTemporary [
	"The primitive answers nil when it fails."

	(File rename: (File encodePathString: temporary fullName) to: (File encodePathString: reference fullName)) ifNil: [
		self refuse: 'could not be replaced' ].
	temporary := nil
]

{ #category : 'writing' }
JSONCFile >> replace: oldBytes with: newBytes [
	"Write the file, only if it still holds the old bytes. Nil as the old bytes means that anything can be there, or nothing."

	self checkHolds: oldBytes.
	(oldBytes isNotNil and: [ oldBytes = newBytes ]) ifTrue: [ ^ self ].
	reference fileSystem isDiskFileSystem ifFalse: [ ^ self replaceInMemoryWith: newBytes ].
	reference exists ifTrue: [ self checkCanBeReplaced ].
	[
		self stage: newBytes.
		self checkHolds: oldBytes.
		self renameTemporary ] ensure: [ self discard ]
]

{ #category : 'writing' }
JSONCFile >> replaceInMemoryWith: newBytes [
	"Such a file goes away with the image. A stream does not cut what was there, so remove it first."

	reference ensureDelete.
	self write: newBytes to: reference
]

{ #category : 'writing' }
JSONCFile >> stage: newBytes [
	"Set the permissions before the contents, so that nobody else can read them meanwhile."

	temporary := reference parent / ('.{1}.{2}.tmp' format: {
			              reference basename.
			              UUID new asString }).
	[ self write: #[  ] to: temporary ]
		on: FileException
		do: [ self refuse: 'cannot be replaced: no new file can be made in its directory' ].
	permissions ifNotNil: [ temporary permissions: permissions ].
	self write: newBytes to: temporary.
	((temporary binaryReadStreamDo: [ :stream | stream upToEnd ]) = newBytes and: [
		 permissions isNil or: [ temporary permissions = permissions ] ]) ifFalse: [
		self refuse: 'was not written: the temporary file is not complete' ]
]

{ #category : 'private' }
JSONCFile >> write: bytes to: aFileReference [

	aFileReference binaryWriteStreamDo: [ :stream | stream nextPutAll: bytes ]
]
