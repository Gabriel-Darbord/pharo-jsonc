"
I check the places in the text: of the values, of the keys and of the comments.
"
Class {
	#name : 'JSONCTreeTest',
	#superclass : 'TestCase',
	#category : 'JSONC-Tests-Reading',
	#package : 'JSONC-Tests',
	#tag : 'Reading'
}

{ #category : 'tests' }
JSONCTreeTest >> testAbsentNode [

	#( #( 'b' ) #( 1 ) #( 'a' 3 ) #( 'a' 0 ) #( 'a' 'b' ) #( 'c' 'd' ) ) do: [ :each |
		self assert: (self tree nodeAt: each ifAbsent: [ #none ]) equals: #none ]
]

{ #category : 'tests' }
JSONCTreeTest >> testComments [

	| tree |
	tree := self tree.
	self assert: (tree comments collect: [ :each | each textIn: tree text ]) equals: #( '// one' '/* two */' )
]

{ #category : 'tests' }
JSONCTreeTest >> testLastDuplicateHasThePath [

	| tree |
	tree := JSONCReader jsonc treeOf: '{"a": 1, "a": 2}'.
	self assert: (tree nodeAt: #( 'a' ) ifAbsent: [ self fail ]) text equals: '2'
]

{ #category : 'tests' }
JSONCTreeTest >> testMembers [

	| member |
	member := self tree root children first.
	self assert: member key equals: 'a'.
	self assert: (member tree text copyFrom: member start to: member keyStop) equals: '"a"'.
	self assert: member text equals: '"a": [10, {"b": "x"}]'.
	self assert: member path equals: #( 'a' ).
	self assert: member container identicalTo: member tree root
]

{ #category : 'tests' }
JSONCTreeTest >> testPathOfANode [

	| tree |
	tree := self tree.
	self assert: tree root path equals: #(  ).
	#( #( 'a' ) #( 'a' 1 ) #( 'a' 2 'b' ) #( 'c' ) ) do: [ :each |
		self assert: (tree nodeAt: each ifAbsent: [ self fail ]) path equals: each ]
]

{ #category : 'tests' }
JSONCTreeTest >> testTextOfANode [

	self assert: (self tree nodeAt: #( 'a' ) ifAbsent: [ self fail ]) text equals: '[10, {"b": "x"}]'.
	self assert: (self tree nodeAt: #( 'a' 2 'b' ) ifAbsent: [ self fail ]) text equals: '"x"'.
	self assert: self tree root text equals: self tree text
]

{ #category : 'tests' }
JSONCTreeTest >> testValueOfANode [

	self assert: (self tree nodeAt: #( 'a' 1 ) ifAbsent: [ self fail ]) value equals: 10.
	self assert: (self tree nodeAt: #( 'c' ) ifAbsent: [ self fail ]) value isNil
]

{ #category : 'accessing' }
JSONCTreeTest >> tree [

	^ JSONCReader jsonc treeOf: '{ "a": [10, {"b": "x"}], // one
  "c": null /* two */ }'
]
