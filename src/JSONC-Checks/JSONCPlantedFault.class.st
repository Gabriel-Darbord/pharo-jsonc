"
I am a fault that a check must find. I put it into one method of the library while a block runs, then I put the right method back.

	(JSONCPlantedFault named: 'commaAfterRemoval') during: [
		(JSONCDocument fromString: '[1, 2]' language: JSONCLanguage json)
			remove: 2;
			contents ]

This signals a JSONCParseError, because the text would be `[1,]`.

A check that passes with one of my faults does not look at the right thing. My faults are the mistakes that are easy to make in a library like this one.
"
Class {
	#name : 'JSONCPlantedFault',
	#superclass : 'Object',
	#instVars : [
		'rightMethod',
		'wrongMethod'
	],
	#category : 'JSONC-Checks',
	#package : 'JSONC-Checks'
}

{ #category : 'faults' }
JSONCPlantedFault class >> commaAfterRemoval [
	"The comma stays after an entry that is now the last one."

	^ self new method: JSONCBody >> #correctCommas replace: 'comma isNotNil and: [ trailingComma not ]' with: 'false'
]

{ #category : 'instance creation' }
JSONCPlantedFault class >> named: aName [

	^ self perform: aName asSymbol
]

{ #category : 'faults' }
JSONCPlantedFault class >> placeInUTF16 [
	"A character outside the Basic Multilingual Plane counts as two, as in JavaScript."

	^ self new
		  method: JSONCScanner >> #scan
		  replace: 'stop := position - 1.'
		  with:
		  'stop := position - 1. (text first: start - 1) do: [ :each | each asInteger > 16rFFFF ifTrue: [ start := start + 1. stop := stop + 1 ] ].'
]

{ #category : 'faults' }
JSONCPlantedFault class >> quoteInComment [
	"A quote ends a comment and starts a string."

	^ self new
		  method: JSONCScanner >> #scanLineComment
		  replace: '(self isLineEnd: (text at: position) asInteger) not'
		  with: '(self isLineEnd: (text at: position) asInteger) not and: [ (text at: position) ~~ $" ]'
]

{ #category : 'planting' }
JSONCPlantedFault >> during: aBlock [

	self install: wrongMethod.
	^ aBlock ensure: [ self install: rightMethod ]
]

{ #category : 'private' }
JSONCPlantedFault >> install: aCompiledMethod [
	"Without a trace in the changes of the image."

	rightMethod methodClass addSelectorSilently: rightMethod selector withMethod: aCompiledMethod
]

{ #category : 'initialization' }
JSONCPlantedFault >> method: aCompiledMethod replace: aString with: anotherString [
	"The wrong method must compile: a method that does not would be found by every check, for no reason."

	| source |
	rightMethod := aCompiledMethod.
	source := rightMethod sourceCode.
	(source includesSubstring: aString) ifFalse: [
		self error: 'The method to put a fault in has changed: ' , rightMethod printString ].
	wrongMethod := rightMethod methodClass compiler compile: (source copyReplaceAll: aString with: anotherString)
]
