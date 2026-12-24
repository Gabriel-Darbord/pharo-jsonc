"
I am signaled when a text cannot be read. My problem says what is wrong, and where.

	[ JSONCReader read: '[1 2]' ]
		on: JSONCParseError
		do: [ :error | { error messageText. error line. error column } ]
	""#('Expected a comma or ], at line 1, column 4' 1 4)""
"
Class {
	#name : 'JSONCParseError',
	#superclass : 'JSONCError',
	#instVars : [
		'problem'
	],
	#category : 'JSONC-Errors',
	#package : 'JSONC',
	#tag : 'Errors'
}

{ #category : 'accessing' }
JSONCParseError >> column [

	^ problem column
]

{ #category : 'accessing' }
JSONCParseError >> expected [

	^ problem expected
]

{ #category : 'initialization' }
JSONCParseError >> initializeProblem: aProblem [

	problem := aProblem
]

{ #category : 'accessing' }
JSONCParseError >> line [

	^ problem line
]

{ #category : 'accessing' }
JSONCParseError >> messageText [

	^ '{1}, at line {2}, column {3}' format: {
			  problem messageText.
			  self line.
			  self column }
]

{ #category : 'accessing' }
JSONCParseError >> position [
	"The place of the first wrong character, counted from 1."

	^ problem start
]

{ #category : 'accessing' }
JSONCParseError >> problem [

	^ problem
]
