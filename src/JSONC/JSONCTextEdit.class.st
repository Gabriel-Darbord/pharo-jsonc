"
I replace the characters between two places by a new text. When my stop is before my start, I only insert.

	JSONCTextEdit apply: { JSONCTextEdit from: 2 to: 2 with: '4' } to: '[1]'. ""'[4]'""
"
Class {
	#name : 'JSONCTextEdit',
	#superclass : 'JSONCPlace',
	#instVars : [
		'newText'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'applying' }
JSONCTextEdit class >> apply: edits to: aString [
	"The edits are in the order of the text, and none is over another one."

	^ self
		  apply: edits
		  to: aString
		  from: 1
		  to: aString size
]

{ #category : 'applying' }
JSONCTextEdit class >> apply: edits to: aString from: first to: last [
	"Answer this part of the text, with the edits made. Their places are in the whole text."

	| position |
	position := first.
	^ String new: last - first + 1 streamContents: [ :stream |
			  edits do: [ :edit |
					  stream next: edit start - position putAll: aString startingAt: position.
					  stream nextPutAll: edit newText.
					  position := edit stop + 1 ].
			  stream next: last - position + 1 putAll: aString startingAt: position ]
]

{ #category : 'instance creation' }
JSONCTextEdit class >> from: first to: last with: aString [

	^ (self from: first to: last) initializeNewText: aString
]

{ #category : 'initialization' }
JSONCTextEdit >> initializeNewText: aString [

	newText := aString
]

{ #category : 'accessing' }
JSONCTextEdit >> newText [

	^ newText
]

{ #category : 'printing' }
JSONCTextEdit >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' -> ';
		print: newText
]
