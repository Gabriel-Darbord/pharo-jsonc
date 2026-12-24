"
I test the inspector page that shows a text and its tree.
"
Class {
	#name : 'JSONCTreePresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'presenter'
	],
	#category : 'JSONC-Inspector-Tests',
	#package : 'JSONC-Inspector-Tests'
}

{ #category : 'tests' }
JSONCTreePresenterTest >> rowOf: aNode [
	"Answer what the two columns show for this node."

	^ presenter entriesPresenter columns collect: [ :column | column readObject: aNode ] as: Array
]

{ #category : 'tests' }
JSONCTreePresenterTest >> show: aString [

	presenter := JSONCTreePresenter on: (JSONCReader jsonc brokenTreeOf: aString)
]

{ #category : 'tests' }
JSONCTreePresenterTest >> testBrokenTextShowsItsProblems [

	self show: '{"a" 1}'.
	self assert: presenter problemsPresenter items size equals: 1.
	self
		assert: (presenter problemsPresenter display value: presenter problemsPresenter items first)
		equals: 'Line 1, column 6: Expected a colon after the key'.
	presenter problemsPresenter selectIndex: 1.
	self assert: presenter textPresenter selectionInterval equals: (6 to: 6)
]

{ #category : 'tests' }
JSONCTreePresenterTest >> testDocumentHasThePage [

	| page |
	page := (JSONCDocument fromString: '[1]') inspectionTextAndTree: SpPresenter new.
	self assert: page textPresenter text asString equals: '[1]'
]

{ #category : 'tests' }
JSONCTreePresenterTest >> testKeyWithoutValue [

	self show: '{"a"}'.
	self assert: (self rowOf: presenter entriesPresenter roots first children first) equals: #( 'a' '' )
]

{ #category : 'tests' }
JSONCTreePresenterTest >> testLargeTextIsShownInParts [

	self show: (JSONCWriter write: (1 to: 30000) asArray language: JSONCLanguage json).
	self assert: presenter textPresenter text size equals: presenter maximumTextSize.
	presenter entriesPresenter selectPath: #( 1 20000 ).
	self assert: presenter textPresenter text size equals: presenter maximumTextSize.
	self
		assert: (presenter textPresenter text asString copyFrom: presenter textPresenter selectionInterval first to: presenter textPresenter selectionInterval last)
		equals: '20000'.
	presenter entriesPresenter selectPath: #( 1 30000 ).
	self
		assert: (presenter textPresenter text asString copyFrom: presenter textPresenter selectionInterval first to: presenter textPresenter selectionInterval last)
		equals: '30000'
]

{ #category : 'tests' }
JSONCTreePresenterTest >> testRows [

	| root rows |
	self show: '{"ports": [80, "two"], "none": {}} // end'.
	root := presenter entriesPresenter roots first.
	self assert: (self rowOf: root) equals: #( '' '{2}' ).
	rows := presenter entriesPresenter children value: root.
	self assert: (rows collect: [ :node | self rowOf: node ] as: Array) equals: #( #( 'ports' '[2]' ) #( 'none' '{0}' ) ).
	rows := presenter entriesPresenter children value: rows first.
	self assert: (rows collect: [ :node | self rowOf: node ] as: Array) equals: #( #( '1' '80' ) #( '2' '"two"' ) ).
	self assertEmpty: (presenter entriesPresenter children value: rows first)
]

{ #category : 'tests' }
JSONCTreePresenterTest >> testSelectingAnEntryShowsItsPlace [

	self show: '{"a": 1, /* b */ "b": [true]}'.
	presenter entriesPresenter selectPath: #( 1 2 ).
	self assert: presenter textPresenter selectionInterval equals: (18 to: 28).
	presenter entriesPresenter selectPath: #( 1 2 1 ).
	self assert: presenter textPresenter selectionInterval equals: (24 to: 27)
]

{ #category : 'tests' }
JSONCTreePresenterTest >> testTextWithoutValue [

	self show: '// nothing'.
	self assertEmpty: presenter entriesPresenter roots.
	self assert: presenter textPresenter text asString equals: '// nothing'
]
