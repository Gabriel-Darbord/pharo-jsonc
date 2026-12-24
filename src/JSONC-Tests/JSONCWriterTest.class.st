Class {
	#name : 'JSONCWriterTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests',
	#package : 'JSONC-Tests'
}

{ #category : 'tests' }
JSONCWriterTest >> testOnlyJSON5HasNaN [

	self assert: (JSONCWriter write: Float infinity negated language: JSONCLanguage json5) equals: '-Infinity'.
	self
		should: [
				JSONCWriter write: {
						1.
						{ (#a -> Float nan) } asDictionary } ]
		raise: JSONCWriteError
		whoseDescriptionIncludes: '/1/a'
		description: 'the path of the value'
]

{ #category : 'tests' }
JSONCWriterTest >> testRefusesAValueInsideItself [

	| array |
	array := Array new: 1.
	array at: 1 put: array.
	self should: [ JSONCWriter write: array ] raise: JSONCWriteError
]

{ #category : 'tests' }
JSONCWriterTest >> testRefusesWhatJSONCannotHold [

	self should: [ JSONCWriter write: Object new ] raise: JSONCWriteError.
	self should: [ JSONCWriter write: { (1 -> 2) } asDictionary ] raise: JSONCWriteError
]

{ #category : 'tests' }
JSONCWriterTest >> testWritesHalfASurrogatePairAsAnEscape [

	self assert: (JSONCWriter write: (Character value: 16rD83D) asString) equals: '"\ud83d"'.
	self assert: (JSONCWriter write: (Character value: 16r1F600) asString) equals: '"' , (Character value: 16r1F600) asString , '"'
]

{ #category : 'tests' }
JSONCWriterTest >> testWritesJSON5InItsStyle [

	| style |
	style := (JSONCStyle for: JSONCLanguage json5)
		         quote: $';
		         quotesKeys: false;
		         trailingCommas: true;
		         yourself.
	self
		assert: ((JSONCWriter on: style) write: ({
					  (#a -> 'it''s').
					  ('b c' -> 1) } as: OrderedDictionary))
		equals: '{
  a: ''it\''s'',
  ''b c'': 1,
}' withUnixLineEndings
]

{ #category : 'tests' }
JSONCWriterTest >> testWritesLines [

	self
		assert: (JSONCWriter write: ({
					  (#a -> #( 1 2 )).
					  (#b -> Dictionary new).
					  (#c -> #(  )) } as: OrderedDictionary))
		equals: '{
  "a": [
    1,
    2
  ],
  "b": {},
  "c": []
}' withUnixLineEndings
]

{ #category : 'tests' }
JSONCWriterTest >> testWritesScalars [

	| write |
	write := [ :object | JSONCWriter write: object ].
	self assert: (write value: nil) equals: 'null'.
	self assert: (write value: true) equals: 'true'.
	self assert: (write value: 100 factorial) equals: 100 factorial printString.
	self assert: (write value: 1 / 2) equals: '0.5'.
	self assert: (write value: 1.0e100) equals: '1.0e100'.
	self assert: (write value: #symbol) equals: '"symbol"'.
	self assert: (write value: 'a"b\c' , String tab , (Character value: 1) asString) equals: '"a\"b\\c\t\u0001"'
]
