Class {
	#name : 'JSONCDocumentTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests',
	#package : 'JSONC-Tests'
}

{ #category : 'helpers' }
JSONCDocumentTest >> settings [

	^ JSONCDocument fromString: '{
  // How wide a tab is
  "editor": { "tabSize": 2, "rulers": [80] },
  "files": ["a", "b"]
}'
]

{ #category : 'tests' }
JSONCDocumentTest >> testABrokenTextCannotChange [

	| document |
	document := JSONCDocument fromBrokenString: '{"a": 1, "b" 2}'.
	self assert: document problems size equals: 1.
	self assert: (document at: 'a') equals: 1.
	self deny: document canChange.
	self should: [ document at: 'a' put: 2 ] raise: JSONCEditError
]

{ #category : 'tests' }
JSONCDocumentTest >> testATextWithoutAValueGetsOne [

	| document |
	document := JSONCDocument fromBrokenString: ''.
	document at: 'a' put: 1.
	self assert: document contents equals: '{
  "a": 1
}' withUnixLineEndings.
	document := JSONCDocument fromBrokenString: '// My settings
'.
	document at: 'a' put: 1.
	self assert: document contents equals: '// My settings
{
  "a": 1
}
'
]

{ #category : 'tests' }
JSONCDocumentTest >> testAnErrorChangesNothing [

	| document before |
	document := self settings.
	before := document contents.
	self
		should: [
				document change: [ :draft |
						draft remove: 'files'.
						draft remove: 'nothing' ] ]
		raise: JSONCEditError
		whoseDescriptionIncludes: 'Expected a value at /nothing'
		description: 'the path in the message'.
	self assert: document contents equals: before.
	self assert: (document includesPath: 'files')
]

{ #category : 'tests' }
JSONCDocumentTest >> testAnswersTheEdits [

	| edits |
	edits := (JSONCDocument fromString: '[10, 20]') at: 2 put: 3.
	self assert: edits size equals: 1.
	self assert: edits first start equals: 6.
	self assert: edits first stop equals: 7.
	self assert: edits first newText equals: '3'
]

{ #category : 'tests' }
JSONCDocumentTest >> testCopiesWithoutTheComments [

	| document |
	document := JSONCDocument fromString: '{"a": [1, /* two */ 2]}'.
	document copy: 'a' to: 'b'.
	self assert: document contents equals: '{"a": [1, /* two */ 2], "b": [1, 2]}'
]

{ #category : 'tests' }
JSONCDocumentTest >> testErrorsOfPaths [

	| document |
	document := self settings.
	self should: [ document at: 'x' ] raise: JSONCEditError.
	self should: [ document at: #( 'files' 4 ) put: 1 ] raise: JSONCEditError.
	self should: [ document at: #( 'files' 'x' ) put: 1 ] raise: JSONCEditError.
	self should: [ document at: #( 'editor' 1 ) put: 1 ] raise: JSONCEditError.
	self should: [ document at: #( 'editor' 'tabSize' 'x' ) put: 1 ] raise: JSONCEditError.
	self should: [ document remove: #(  ) ] raise: JSONCEditError.
	self should: [ document rename: #( 'files' 1 ) to: 'x' ] raise: JSONCEditError.
	self should: [ document rename: 'files' to: 'editor' ] raise: JSONCEditError.
	self should: [ document move: 'editor' to: #( 'editor' 'x' ) ] raise: JSONCEditError.
	self should: [ document at: 'x' put: Object new ] raise: JSONCWriteError.
	self should: [ document at: 'x' put: Float nan ] raise: JSONCWriteError.
	self assert: document contents equals: self settings contents
]

{ #category : 'tests' }
JSONCDocumentTest >> testKeepsTheByteOrderMarkAndTheBytes [

	| bytes document |
	bytes := #[ 239 187 191 91 34 240 159 152 128 34 44 32 49 93 13 10 ].
	document := JSONCDocument fromUTF8: bytes.
	self assert: document utf8Contents equals: bytes.
	document at: 2 put: 2.
	self assert: document utf8Contents equals: (bytes copy
			 at: 13 put: 50;
			 yourself)
]

{ #category : 'tests' }
JSONCDocumentTest >> testMakesTheContainersOnTheWay [

	| document |
	document := JSONCDocument fromString: '{}'.
	document at: #( 'a' 'b' 1 ) put: true.
	self assert: document contents equals: '{
  "a": {
    "b": [
      true
    ]
  }
}' withUnixLineEndings
]

{ #category : 'tests' }
JSONCDocumentTest >> testManyChangesAtOnce [

	| document |
	document := self settings.
	document change: [ :draft |
			draft at: #( 'editor' 'tabSize' ) put: 8.
			draft remove: #( 'files' 1 ).
			self assert: (draft at: 'files') equals: #( 'b' ).
			draft at: #( 'files' 2 ) put: 'c'.
			draft rename: 'files' to: 'open' ].
	self assert: document contents equals: '{
  // How wide a tab is
  "editor": { "tabSize": 8, "rulers": [80] },
  "open": ["b", "c"]
}'
]

{ #category : 'tests' }
JSONCDocumentTest >> testManyEditsOfOneLine [
	"The time grows in line with the number of the edits. When each edit looks at the whole line, this takes minutes."

	| count document |
	count := 20000.
	document := JSONCDocument fromString: (String streamContents: [ :stream |
				             stream << '[0'.
				             count timesRepeat: [ stream << ', {"a": 1, "b": 2}' ].
				             stream << ']' ]).
	self
		should: [
				document change: [ :draft |
						count + 1 to: 2 by: -1 do: [ :index |
								draft
									at: {
											index.
											'a' }
									put: 3.
								draft remove: {
										index.
										'b' }.
								draft at: { index } insert: index ] ] ]
		notTakeMoreThan: 30 seconds.
	self assert: (document contents first: 30) equals: '[0, 2, {"a": 3}, 3, {"a": 3}, '.
	self assert: document value size equals: 2 * count + 1
]

{ #category : 'tests' }
JSONCDocumentTest >> testMoveOverAMemberKeepsItsPlace [

	| document |
	document := JSONCDocument fromString: '{"a": 1, /* b */ "b": 2, "c": 3}'.
	document move: 'c' to: 'b'.
	self assert: document contents equals: '{"a": 1, /* b */ "b": 3}'
]

{ #category : 'tests' }
JSONCDocumentTest >> testMovesToAPlaceWithoutTheEntry [

	| document |
	document := JSONCDocument fromString: '[1, 2, 3, 4]'.
	document move: 1 to: 3.
	self assert: document contents equals: '[2, 3, 1, 4]'.
	document move: 4 to: 1.
	self assert: document contents equals: '[4, 2, 3, 1]'
]

{ #category : 'tests' }
JSONCDocumentTest >> testReadsValuesByPath [

	| document |
	document := self settings.
	self assert: (document at: #( 'editor' 'tabSize' )) equals: 2.
	self assert: (document at: #( 'editor' 'rulers' 1 )) equals: 80.
	self assert: (document at: 'files') equals: #( 'a' 'b' ).
	self assert: (document at: #( 'files' 3 ) ifAbsent: [ 'none' ]) equals: 'none'.
	self assert: (document includesPath: #( 'editor' 'rulers' )).
	self deny: (document includesPath: #( 'editor' 'font' )).
	self assert: (document nodeAt: #( 'editor' 'tabSize' )) text equals: '2'
]

{ #category : 'tests' }
JSONCDocumentTest >> testRemovesEveryMemberWithTheKey [

	| document |
	document := JSONCDocument fromString: '{"a": 1, "b": 2, "a": 3}'.
	self assert: (document at: 'a') equals: 3.
	document remove: 'a'.
	self assert: document contents equals: '{"b": 2}'
]

{ #category : 'tests' }
JSONCDocumentTest >> testSetsOneValue [

	| document |
	document := self settings.
	document at: #( 'editor' 'tabSize' ) put: 4.
	self assert: document contents equals: '{
  // How wide a tab is
  "editor": { "tabSize": 4, "rulers": [80] },
  "files": ["a", "b"]
}'.
	self assert: (document at: #( 'editor' 'tabSize' )) equals: 4
]

{ #category : 'tests' }
JSONCDocumentTest >> testTheLimitsOfTheReaderStay [

	| document |
	document := JSONCDocument fromString: '[1]' reader: (JSONCReader json
			             maximumDepth: 2;
			             yourself).
	self should: [ document at: 1 put: #( #( 1 ) ) ] raise: JSONCParseError.
	self assert: document contents equals: '[1]'
]

{ #category : 'tests' }
JSONCDocumentTest >> testTheSameValueIsNoEdit [

	| document |
	document := JSONCDocument fromString: '[1.0, "\u0041", {"a": 1, "b": 2}]'.
	self assertEmpty: (document at: 1 put: 1).
	self assertEmpty: (document at: 2 put: 'A').
	self assertEmpty: (document at: 3 put: ({
				  (#b -> 2).
				  (#a -> 1) } as: Dictionary))
]

{ #category : 'tests' }
JSONCDocumentTest >> testTheSignOfZeroIsAChange [

	| document |
	document := JSONCDocument fromString: '[0, -0]'.
	self assert: (document at: 1 put: Float negativeZero) size equals: 1.
	self assert: (document at: 2 put: 0) size equals: 1.
	self assert: document value printString equals: #( -0.0 0 ) printString.
	self assertEmpty: (document at: 1 put: Float negativeZero).
	self assertEmpty: (document at: 2 put: 0.0)
]
