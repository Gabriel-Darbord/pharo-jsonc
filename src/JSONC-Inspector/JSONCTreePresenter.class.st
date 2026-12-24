"
I show a JSONCTree: the text on the left, and its keys and values on the right. Selecting an entry on the right selects its place in the text.

	(JSONCTreePresenter on: (JSONCReader jsonc treeOf: '{""ports"": [80, 443] // two of them
	}')) open

When the text is broken, a list below names each problem, and selecting one shows where it is.

A text presenter needs minutes for a text of 10 MB. I show only a part of a large text, `shown`: the one around the selected place.

I am the first page of the inspector on a JSONCDocument and on a JSONCTree.
"
Class {
	#name : 'JSONCTreePresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'tree',
		'textPresenter',
		'entriesPresenter',
		'problemsPresenter',
		'shown'
	],
	#category : 'JSONC-Inspector',
	#package : 'JSONC-Inspector'
}

{ #category : 'layout' }
JSONCTreePresenter >> defaultLayout [

	| sides |
	sides := SpPanedLayout newLeftToRight
		         add: textPresenter;
		         add: entriesPresenter;
		         yourself.
	tree problems ifEmpty: [ ^ sides ].
	^ SpPanedLayout newTopToBottom
		  positionOfSlider: 0.8;
		  add: sides;
		  add: problemsPresenter;
		  yourself
]

{ #category : 'private' }
JSONCTreePresenter >> entriesOf: aNode [

	^ (aNode isNotNil and: [ aNode isContainer ])
		  ifTrue: [ aNode children ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'accessing' }
JSONCTreePresenter >> entriesPresenter [

	^ entriesPresenter
]

{ #category : 'initialization' }
JSONCTreePresenter >> initializePresenters [

	textPresenter := self newText.
	textPresenter
		addStyle: 'code';
		beNotEditable.
	self showTextAround: 1.
	entriesPresenter := self newTreeTable.
	entriesPresenter
		beResizable;
		addColumn: (SpStringTableColumn title: 'Key' evaluated: [ :node | self keyTextOf: node ]);
		addColumn: (SpStringTableColumn title: 'Value' evaluated: [ :node | self valueTextOf: node valueNode ]);
		children: [ :node | self entriesOf: node valueNode ];
		roots: (tree root ifNil: [ #(  ) ] ifNotNil: [ :root | { root } ]);
		whenSelectionChangedDo: [ :selection | self showPlace: selection selectedItem ].
	tree root ifNotNil: [ entriesPresenter expandPath: #( 1 ) ].
	problemsPresenter := self newList.
	problemsPresenter
		items: tree problems;
		display: [ :problem | self problemTextOf: problem ];
		whenSelectionChangedDo: [ :selection | self showPlace: selection selectedItem ]
]

{ #category : 'initialization' }
JSONCTreePresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: tree language name;
		initialExtent: 900 @ 600
]

{ #category : 'private' }
JSONCTreePresenter >> keyTextOf: aNode [
	"Show the last step of the path: a key, or an index counted from 1. The root has none."

	^ aNode path ifEmpty: [ '' ] ifNotEmpty: [ :path | path last asString ]
]

{ #category : 'accessing' }
JSONCTreePresenter >> maximumTextSize [
	"How many characters I show at once."

	^ 50000
]

{ #category : 'private' }
JSONCTreePresenter >> problemTextOf: aProblem [

	^ 'Line {1}, column {2}: {3}' format: {
			  aProblem line.
			  aProblem column.
			  aProblem messageText }
]

{ #category : 'accessing' }
JSONCTreePresenter >> problemsPresenter [

	^ problemsPresenter
]

{ #category : 'initialization' }
JSONCTreePresenter >> setModelBeforeInitialization: aTree [

	tree := aTree
]

{ #category : 'private' }
JSONCTreePresenter >> showPlace: aNodeOrProblem [
	"There is none when the user takes the selection away."

	aNodeOrProblem ifNil: [ ^ self ].
	(shown includes: aNodeOrProblem start) ifFalse: [ self showTextAround: aNodeOrProblem start ].
	textPresenter selectionInterval:
		(aNodeOrProblem start - shown first + 1 to: (aNodeOrProblem stop min: shown last) - shown first + 1)
]

{ #category : 'private' }
JSONCTreePresenter >> showTextAround: aPosition [

	| first |
	first := aPosition - (self maximumTextSize // 2) max: 1.
	shown := first to: (first + self maximumTextSize - 1 min: tree text size).
	textPresenter text: (tree text copyFrom: first to: shown last)
]

{ #category : 'accessing' }
JSONCTreePresenter >> textPresenter [

	^ textPresenter
]

{ #category : 'private' }
JSONCTreePresenter >> valueTextOf: aNode [
	"Show the size of an object as {3} and the one of an array as [3]. A broken text can have a key without a value."

	| brackets |
	aNode ifNil: [ ^ '' ].
	aNode isContainer ifFalse: [ ^ aNode text truncateWithElipsisTo: 200 ].
	brackets := aNode isObject
		            ifTrue: [ '{}' ]
		            ifFalse: [ '[]' ].
	^ String streamContents: [ :stream |
			  stream
				  nextPut: brackets first;
				  print: aNode children size;
				  nextPut: brackets last ]
]
