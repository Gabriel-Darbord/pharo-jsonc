"
I run the Smalltalk examples of the pages in Markdown, so that they stay right.

	JSONCExamples run: { 'README.md' asFileReference }

I run each block of code that starts with ```smalltalk. A comment on the line where a statement ends says how its value prints, or how it displays:

	3 + 4. ""7""

When a value has several lines, a block of another language shows it, after a line that says `The text is now:`.

The variables of a block are also there in the next blocks of its page. I answer a text for each example that is wrong.
"
Class {
	#name : 'JSONCExamples',
	#superclass : 'Object',
	#instVars : [
		'temporaries',
		'failures',
		'count',
		'lastValue'
	],
	#category : 'JSONC-Checks',
	#package : 'JSONC-Checks'
}

{ #category : 'running' }
JSONCExamples class >> run: files [
	"Answer a text for each wrong example."

	^ files flatCollect: [ :file | self new runPage: file contents named: file basename ]
]

{ #category : 'private' }
JSONCExamples >> blocksOf: aString [
	"Answer associations. The key is #code, #text for what a value must be, or nil. The value is what the block holds."

	| block blocks kind before |
	blocks := OrderedCollection new.
	before := ''.
	aString linesDo: [ :line |
			block
				ifNil: [
						(line beginsWith: '```')
							ifTrue: [
									block := WriteStream on: String new.
									kind := line = '```smalltalk'
										        ifTrue: [ #code ]
										        ifFalse: [ before = 'The text is now:' ifTrue: [ #text ] ] ]
							ifFalse: [ line ifNotEmpty: [ before := line ] ] ]
				ifNotNil: [
						line = '```'
							ifTrue: [
									blocks add: kind -> block contents.
									block := nil.
									before := '' ]
							ifFalse: [
									block
										nextPutAll: line;
										lf ] ] ].
	^ blocks
]

{ #category : 'private' }
JSONCExamples >> check: aValue is: aString in: aSource [
	"The end of the last line does not count."

	count := count + 1.
	({
		 aValue printString.
		 aValue displayString } anySatisfy: [ :text | text trimRight = aString trimRight ]) ifTrue: [ ^ self ].
	failures add: ('expected {1}, but {2} is {3}' format: {
				 aString.
				 aSource.
				 aValue displayString })
]

{ #category : 'private' }
JSONCExamples >> commentAfter: aPosition in: aString [
	"Answer the comment on the rest of the line, or nil."

	| rest |
	rest := (aString copyFrom: aPosition + 1 to: aString size) lines ifEmpty: [ ^ nil ] ifNotEmpty: [ :lines | lines first trimBoth ].
	(rest beginsWith: '.') ifTrue: [ rest := rest allButFirst trimLeft ].
	((rest beginsWith: '"') and: [ rest size > 1 and: [ rest endsWith: '"' ] ]) ifFalse: [ ^ nil ].
	^ (rest copyFrom: 2 to: rest size - 1) copyReplaceAll: '""' with: '"'
]

{ #category : 'accessing' }
JSONCExamples >> count [
	"How many values I compared."

	^ count
]

{ #category : 'private' }
JSONCExamples >> evaluate: aString [
	"The variables of the page are the arguments of a block."

	| names |
	names := temporaries keys asArray.
	names ifEmpty: [ ^ self class compiler evaluate: aString ].
	^ (self class compiler evaluate: (String streamContents: [ :stream |
				    stream nextPutAll: '[ :arguments | | '.
				    names do: [ :name |
						    stream
							    nextPutAll: name;
							    space ].
				    stream nextPutAll: '| '.
				    names doWithIndex: [ :name :index |
						    stream
							    nextPutAll: name;
							    nextPutAll: ' := arguments at: ';
							    print: index;
							    nextPutAll: '. ' ].
				    stream
					    nextPutAll: aString;
					    nextPutAll: ' ]' ])) value: (names collect: [ :name | temporaries at: name ])
]

{ #category : 'initialization' }
JSONCExamples >> initialize [

	super initialize.
	temporaries := Dictionary new.
	failures := OrderedCollection new.
	count := 0
]

{ #category : 'running' }
JSONCExamples >> runBlock: aString [
	"The parser answers the statement itself when there is only one."

	| tree |
	tree := OCParser parseExpression: aString.
	(tree isSequence
		 ifTrue: [ tree statements ]
		 ifFalse: [ { tree } ]) do: [ :statement | self runStatement: statement in: aString ]
]

{ #category : 'running' }
JSONCExamples >> runPage: aString named: aName [
	"Answer a text for each wrong example of the page. Do not load the library again, as the page says how to do."

	(self blocksOf: aString) do: [ :each |
			| block |
			block := each value.
			each key = #text ifTrue: [ self check: lastValue is: block in: 'the last example before it' ].
			(each key = #code and: [ (block beginsWith: 'Metacello new') not ]) ifTrue: [
					[ self runBlock: block ]
						on: Error
						do: [ :error |
								failures add: ('{1}: {2} in{3}{4}' format: {
											 error class name.
											 error messageText.
											 String lf.
											 block }) ] ] ].
	^ failures collect: [ :failure |
			  '{1}: {2}' format: {
					  aName.
					  failure } ]
]

{ #category : 'private' }
JSONCExamples >> runStatement: aNode in: aString [
	"The last statement of a block can have no point."

	| node |
	node := aNode isAssignment
		        ifTrue: [ aNode value ]
		        ifFalse: [ aNode ].
	lastValue := self evaluate: (aString copyFrom: node start to: node stop).
	aNode isAssignment ifTrue: [ temporaries at: aNode variable name put: lastValue ].
	(self commentAfter: aNode stop in: aString) ifNotNil: [ :expected | self check: lastValue is: expected in: aNode sourceCode ]
]
