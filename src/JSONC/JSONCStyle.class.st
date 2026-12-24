"
I say how new text looks: its indentation, line ends, quotes, spaces and commas. A JSONCWriter writes with me.

	JSONCStyle for: JSONCLanguage json. ""two spaces, one entry per line""
	(JSONCStyle for: JSONCLanguage json) onOneLine. ""{""""a"""": [1, 2]}""
	(JSONCStyle for: JSONCLanguage json) compact. ""{""""a"""":[1,2]}""

A new style of JSON5 writes as the reference library does: keys without quotes, single quotes around strings, and a comma after the last entry of several lines. For an edit, a JSONCLayout makes a style from the text around the place.
"
Class {
	#name : 'JSONCStyle',
	#superclass : 'Object',
	#instVars : [
		'language',
		'indentation',
		'lineEnd',
		'quote',
		'quotesKeys',
		'colon',
		'commaSpace',
		'objectPadding',
		'arrayPadding',
		'trailingCommas',
		'multiline'
	],
	#category : 'JSONC-Writing',
	#package : 'JSONC',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
JSONCStyle class >> for: aLanguage [

	^ self new
		  language: aLanguage;
		  yourself
]

{ #category : 'accessing' }
JSONCStyle >> arrayPadding [

	^ arrayPadding
]

{ #category : 'accessing' }
JSONCStyle >> arrayPadding: aString [

	arrayPadding := aString
]

{ #category : 'accessing' }
JSONCStyle >> colon [

	^ colon
]

{ #category : 'accessing' }
JSONCStyle >> colon: aString [
	"The colon with the spaces around it."

	colon := aString
]

{ #category : 'accessing' }
JSONCStyle >> commaSpace [

	^ commaSpace
]

{ #category : 'accessing' }
JSONCStyle >> commaSpace: aString [
	"What follows a comma when the next entry is on the same line."

	commaSpace := aString
]

{ #category : 'accessing' }
JSONCStyle >> compact [
	"No space at all."

	self onOneLine.
	colon := ':'.
	commaSpace := ''.
	objectPadding := ''.
	arrayPadding := ''
]

{ #category : 'accessing' }
JSONCStyle >> indentation [

	^ indentation
]

{ #category : 'accessing' }
JSONCStyle >> indentation: aString [
	"What each level adds before a line, such as two spaces or a tab."

	indentation := aString
]

{ #category : 'initialization' }
JSONCStyle >> initialize [

	super initialize.
	indentation := '  '.
	lineEnd := String lf.
	colon := ': '.
	commaSpace := ' '.
	objectPadding := ''.
	arrayPadding := ''.
	multiline := true
]

{ #category : 'accessing' }
JSONCStyle >> language [

	^ language
]

{ #category : 'accessing' }
JSONCStyle >> language: aLanguage [

	language := aLanguage.
	quote := aLanguage isJSON5
		         ifTrue: [ $' ]
		         ifFalse: [ $" ].
	quotesKeys := aLanguage isJSON5 not.
	trailingCommas := aLanguage isJSON5
]

{ #category : 'accessing' }
JSONCStyle >> lineEnd [

	^ lineEnd
]

{ #category : 'accessing' }
JSONCStyle >> lineEnd: aString [

	lineEnd := aString
]

{ #category : 'accessing' }
JSONCStyle >> multiline [

	^ multiline
]

{ #category : 'accessing' }
JSONCStyle >> multiline: aBoolean [

	multiline := aBoolean
]

{ #category : 'accessing' }
JSONCStyle >> objectPadding [

	^ objectPadding
]

{ #category : 'accessing' }
JSONCStyle >> objectPadding: aString [
	"What is between the entries and each bracket of an object on one line."

	objectPadding := aString
]

{ #category : 'accessing' }
JSONCStyle >> onOneLine [

	multiline := false
]

{ #category : 'accessing' }
JSONCStyle >> quote [

	^ quote
]

{ #category : 'accessing' }
JSONCStyle >> quote: aCharacter [
	"Only JSON5 has another one than the double quote."

	language isJSON5 ifTrue: [ quote := aCharacter ]
]

{ #category : 'accessing' }
JSONCStyle >> quotesKeys [

	^ quotesKeys
]

{ #category : 'accessing' }
JSONCStyle >> quotesKeys: aBoolean [

	quotesKeys := aBoolean or: [ language isJSON5 not ]
]

{ #category : 'accessing' }
JSONCStyle >> trailingCommas [

	^ trailingCommas
]

{ #category : 'accessing' }
JSONCStyle >> trailingCommas: aBoolean [
	"Whether the last entry has a comma too, when each one has a line."

	trailingCommas := aBoolean and: [ language allowsTrailingCommas ]
]
