"
I fill a JSONCStyle with what I find in a text. The first place that shows something wins: the first key says if keys have quotes, the first two entries on one line say what follows a comma.

I look at the first entries only, so that a large file takes no more time than a small one.
"
Class {
	#name : 'JSONCStyleFinder',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'text',
		'style',
		'found'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCStyleFinder class >> on: aLayout style: aStyle [

	^ self new initializeLayout: aLayout style: aStyle
]

{ #category : 'instance creation' }
JSONCStyleFinder class >> styleOf: aLayout [
	"Answer the style of a whole document. What it does not show is as in a new one."

	^ (self on: aLayout style: (JSONCStyle for: aLayout tree language)) findInDocument
]

{ #category : 'private' }
JSONCStyleFinder >> find: aSymbol do: aBlock [
	"Take each thing once."

	(found includes: aSymbol) ifTrue: [ ^ self ].
	found add: aSymbol.
	aBlock value
]

{ #category : 'finding' }
JSONCStyleFinder >> findInDocument [

	| nodes index |
	nodes := OrderedCollection new.
	layout tree root ifNotNil: [ :root | nodes addLast: root ].
	index := 1.
	[ index <= nodes size and: [ index <= self maximumNodes ] ] whileTrue: [
			| node |
			node := nodes at: index.
			node isContainer ifTrue: [
					self takeFromContainer: node.
					nodes addAll: (node children first: (node children size min: self maximumNodes)) ].
			self takeFrom: node.
			node valueNode == node ifFalse: [ node valueNode ifNotNil: [ :value | nodes addLast: value ] ].
			index := index + 1 ].
	(found includes: #commaSpace) ifFalse: [ (style colon endsWith: ':') ifTrue: [ style commaSpace: '' ] ].
	^ style
]

{ #category : 'initialization' }
JSONCStyleFinder >> initializeLayout: aLayout style: aStyle [

	layout := aLayout.
	text := aLayout tree text.
	style := aStyle.
	found := Set new
]

{ #category : 'private' }
JSONCStyleFinder >> maximumNodes [

	^ 500
]

{ #category : 'private' }
JSONCStyleFinder >> quoteAt: aPosition [
	"Answer the quote that starts here, or nil."

	| character |
	character := text at: aPosition.
	^ ('"''' includes: character) ifTrue: [ character ]
]

{ #category : 'private' }
JSONCStyleFinder >> spacesFrom: first to: last [
	"Answer the text when it is only spaces and tabs, else nil."

	| spaces |
	spaces := text copyFrom: first to: last.
	^ (spaces allSatisfy: [ :each | each == Character space or: [ each == Character tab ] ]) ifTrue: [ spaces ]
]

{ #category : 'finding' }
JSONCStyleFinder >> takeCommaBetween: anEntry and: anotherEntry [

	| comma |
	comma := text indexOf: $, startingAt: anEntry stop + 1.
	(self spacesFrom: comma + 1 to: anotherEntry start - 1) ifNotNil: [ :spaces |
		self find: #commaSpace do: [ style commaSpace: spaces ] ]
]

{ #category : 'finding' }
JSONCStyleFinder >> takeFrom: aNode [
	"Take the quotes and the colon of a member, and the quotes of a string."

	aNode valueNode == aNode ifFalse: [ self takeFromMember: aNode ].
	aNode valueNode ifNotNil: [ :value |
		(self quoteAt: value start) ifNotNil: [ :quote | self find: #quote do: [ style quote: quote ] ] ]
]

{ #category : 'finding' }
JSONCStyleFinder >> takeFromContainer: aContainer [

	| children |
	children := aContainer children.
	children isEmpty ifTrue: [ ^ self ].
	(layout indentationIn: aContainer) ifNotNil: [ :string | self find: #indentation do: [ style indentation: string ] ].
	(layout isMultiline: aContainer) ifTrue: [
		^ self find: #trailingCommas do: [ style trailingCommas: (layout hasTrailingComma: aContainer) ] ].
	(self spacesFrom: aContainer start + 1 to: children first start - 1) ifNotNil: [ :padding |
			aContainer isObject
				ifTrue: [ self find: #objectPadding do: [ style objectPadding: padding ] ]
				ifFalse: [ self find: #arrayPadding do: [ style arrayPadding: padding ] ] ].
	children size > 1 ifTrue: [ self takeCommaBetween: children first and: children second ]
]

{ #category : 'finding' }
JSONCStyleFinder >> takeFromMember: aMember [

	| quote between |
	quote := self quoteAt: aMember start.
	self find: #quotesKeys do: [ style quotesKeys: quote isNotNil ].
	quote ifNotNil: [ self find: #keyQuote do: [ style keyQuote: quote ] ].
	aMember valueNode ifNil: [ ^ self ].
	between := text copyFrom: aMember keyStop + 1 to: aMember valueNode start - 1.
	(between allSatisfy: [ :each | each == $: or: [ each == Character space or: [ each == Character tab ] ] ]) ifTrue: [
		self find: #colon do: [ style colon: between ] ]
]
