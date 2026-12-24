Class {
	#name : 'JSONCFormatterTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests',
	#package : 'JSONC-Tests'
}

{ #category : 'helpers' }
JSONCFormatterTest >> assert: aString formatted: expected [

	self assert: aString with: JSONCFormatter new formatted: expected
]

{ #category : 'helpers' }
JSONCFormatterTest >> assert: aString with: aFormatter formatted: expected [

	| result |
	result := aFormatter format: (JSONCReader jsonc treeOf: aString withUnixLineEndings).
	self assert: result equals: expected withUnixLineEndings.
	self assert: (aFormatter format: (JSONCReader jsonc treeOf: result)) equals: result
]

{ #category : 'tests' }
JSONCFormatterTest >> testABrokenTextKeepsWhatIsNotUnderstood [

	| tree |
	tree := JSONCReader jsonc brokenTreeOf: '{"a" :1, ?? "b" :2}'.
	self assert: (JSONCFormatter new format: tree) equals: '{
  "a": 1, ?? "b": 2
}' withUnixLineEndings
]

{ #category : 'tests' }
JSONCFormatterTest >> testADocumentKeepsItsIndentation [

	| document |
	document := JSONCDocument fromString: ('{1    "a": {1"b": [2]1    }1}1' copyReplaceAll: '1' with: String crlf).
	document format.
	self assert: document contents equals: ('{1    "a": {1        "b": [1            21        ]1    }1}1' copyReplaceAll: '1' with: String crlf)
]

{ #category : 'tests' }
JSONCFormatterTest >> testCommentsStayOnTheirLine [

	self assert: '{ // the container
"a": 1, // one
    // above
 /* near */ "b": 2 /* two */ }' formatted: '{ // the container
  "a": 1, // one
  // above
  /* near */ "b": 2 /* two */
}'
]

{ #category : 'tests' }
JSONCFormatterTest >> testFormatsOneValue [

	| document |
	document := JSONCDocument fromString: '{ "a" : 1,
  "b" : {"c" :[ ]} }' withUnixLineEndings.
	document formatAt: 'b'.
	self assert: document contents equals: '{ "a" : 1,
  "b" : {
    "c": []
  } }' withUnixLineEndings
]

{ #category : 'tests' }
JSONCFormatterTest >> testFormatsSomeLines [

	| tree edits |
	tree := JSONCReader jsonc treeOf: '{ "a" : 1,
  "b" :2,
 "c" :3 }' withUnixLineEndings.
	edits := JSONCFormatter new editsOf: tree from: 13 to: 20.
	self assert: (JSONCTextEdit apply: edits to: tree text) equals: '{ "a" : 1,
  "b": 2,
 "c" :3 }' withUnixLineEndings
]

{ #category : 'tests' }
JSONCFormatterTest >> testJSON5 [

	| document |
	document := JSONCDocument fromString: '{a:+1,b:''x'',}' language: JSONCLanguage json5.
	document formatWith: (JSONCFormatter new indentation: String tab; yourself).
	self assert: document contents equals: (('{
>a: +1,
>b: ''x'',
}' copyReplaceAll: '>' with: String tab) withUnixLineEndings)
]

{ #category : 'tests' }
JSONCFormatterTest >> testKeepsTheLines [

	self
		assert: '{ "a" :[1,2],
"b": {"c":3}
}'
		with: (JSONCFormatter new
				 keepsLines: true;
				 yourself)
		formatted: '{"a": [1, 2],
  "b": {"c": 3}
}'
]

{ #category : 'tests' }
JSONCFormatterTest >> testOneEmptyLineStays [

	self assert: '{

"a": 1,


"b": 2

}' formatted: '{
  "a": 1,

  "b": 2
}'.
	self assert: '{"a": 1,

"b": 2}' with: (JSONCFormatter new keepsBlankLines: false; yourself) formatted: '{
  "a": 1,
  "b": 2
}'
]

{ #category : 'tests' }
JSONCFormatterTest >> testOneEntryOnEachLine [

	self assert: '{"a":1 ,"b":[ 1,{ } ,[ ]]}' formatted: '{
  "a": 1,
  "b": [
    1,
    {},
    []
  ]
}'
]

{ #category : 'tests' }
JSONCFormatterTest >> testTheEndOfTheText [

	| formatter |
	self assert: '1  ' formatted: '1'.
	self assert: '1 

' formatted: '1
'.
	formatter := JSONCFormatter new endsWithLineEnd: true; yourself.
	self assert: '1' with: formatter formatted: '1
'.
	formatter endsWithLineEnd: false.
	self assert: '1
' with: formatter formatted: '1'
]

{ #category : 'tests' }
JSONCFormatterTest >> testTheLineEndIsNotOneInsideAComment [
	"The text has CR between its tokens and LF inside a comment."

	| document once |
	document := JSONCDocument fromString:
		            (('{ /* one<n>two */<r>"a": 1, "b": 2}' copyReplaceAll: '<r>' with: String cr) copyReplaceAll: '<n>' with: String lf).
	document format.
	once := document contents.
	self assert: (once occurrencesOf: Character lf) equals: 1.
	self assert: (once occurrencesOf: Character cr) equals: 3.
	document format.
	self assert: document contents equals: once
]
