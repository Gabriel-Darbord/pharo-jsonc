"
I read the tokens of a text and make the nodes of a JSONCTree. Use a JSONCReader, which has the options.

I do not call myself for a value inside another one, so the depth of a text costs no stack. `current` is the open array or object, and `pending` holds the entries of all the open ones: an entry goes to its parent when the parent is closed.

A broken text is read to its end when `problemBlock` returns. After a problem I take the token that makes sense as if nothing was missing, and I skip a token that makes no sense.
"
Class {
	#name : 'JSONCParser',
	#superclass : 'JSONCScanner',
	#instVars : [
		'root',
		'current',
		'pending',
		'needsComma',
		'depth',
		'maximumDepth',
		'comments'
	],
	#category : 'JSONC-Reading',
	#package : 'JSONC',
	#tag : 'Reading'
}

{ #category : 'private' }
JSONCParser >> advance [
	"Go to the next token that is not a comment."

	[
		self scan.
		self isComment ] whileTrue: [ comments addLast: (JSONCComment from: start to: stop) ]
]

{ #category : 'private' }
JSONCParser >> closeAt: aPosition [
	"Give the current array or object its entries, and go back to the one around it."

	| before |
	before := current entriesBefore.
	current closeAt: aPosition children: (self entriesAfter: before).
	pending removeLast: pending size - before.
	current := current container.
	depth := depth - 1.
	needsComma := true
]

{ #category : 'parsing' }
JSONCParser >> closeAtEnd [
	"Each open array and object misses its bracket."

	[ current isNil ] whileFalse: [
			self
				problem: #closeExpected
				detail: current closingBracket
				from: start
				to: stop.
			self closeAt: stop ]
]

{ #category : 'accessing' }
JSONCParser >> comments [

	^ comments
]

{ #category : 'private' }
JSONCParser >> entriesAfter: aCount [

	| entries |
	aCount = pending size ifTrue: [ ^ #(  ) ].
	entries := Array new: pending size - aCount.
	1 to: entries size do: [ :index | entries at: index put: (pending at: aCount + index) ].
	^ entries
]

{ #category : 'initialization' }
JSONCParser >> initialize [

	super initialize.
	pending := OrderedCollection new.
	comments := OrderedCollection new.
	needsComma := false.
	depth := 0
]

{ #category : 'testing' }
JSONCParser >> isAtKey [

	kind == #string ifTrue: [ ^ true ].
	kind == #word ifFalse: [ ^ false ].
	language isJSON5
		ifTrue: [ (JSONCLanguage isIdentifier: self tokenText) ifFalse: [ self problem: #invalidIdentifier from: start to: stop ] ]
		ifFalse: [ self problem: #keyNotQuoted from: start to: stop ].
	^ true
]

{ #category : 'initialization' }
JSONCParser >> maximumDepth: anInteger [

	maximumDepth := anInteger
]

{ #category : 'private' }
JSONCParser >> open: aNodeClass in: aParent [

	depth >= maximumDepth ifTrue: [
			(JSONCProblem
				 kind: #tooDeep
				 detail: maximumDepth printString
				 in: text
				 from: start
				 to: stop) signal ].
	depth := depth + 1.
	current := aNodeClass from: start to: stop in: aParent.
	current openAfter: pending size.
	needsComma := false.
	self advance.
	^ current
]

{ #category : 'parsing' }
JSONCParser >> parseIn: aTree [
	"Read the whole text and answer the node of its value, or nil for none."

	self advance.
	root := self readValueIn: aTree.
	[ current isNil ] whileFalse: [ self readNextEntry ].
	kind == #end ifFalse: [
			self problem: #endExpected from: start to: stop.
			"Find the comments and the wrong tokens after it too."
			[ kind == #end ] whileFalse: [ self advance ] ].
	^ root
]

{ #category : 'private' }
JSONCParser >> read: aNodeClass in: aParent [

	| node |
	node := aNodeClass from: start to: stop in: aParent.
	self advance.
	^ node
]

{ #category : 'parsing' }
JSONCParser >> readClose [
	"A wrong bracket closes the current array or object if it fits one around it, and is skipped if not."

	| around |
	kind == current closingKind ifTrue: [
			self closeAt: stop.
			^ self advance ].
	self
		problem: #closeMismatch
		detail: current closingBracket
		from: start
		to: stop.
	around := current container.
	[ around isNil or: [ around closingKind == kind ] ] whileFalse: [ around := around container ].
	around ifNil: [ self advance ] ifNotNil: [ self closeAt: start - 1 ]
]

{ #category : 'parsing' }
JSONCParser >> readComma [

	| first isLast |
	first := start.
	isLast := needsComma.
	needsComma ifFalse: [ self problem: #valueExpected from: start to: stop ].
	needsComma := false.
	self advance.
	(isLast and: [ kind == current closingKind and: [ language allowsTrailingCommas not ] ]) ifTrue: [
		self problem: #trailingComma from: first to: first ]
]

{ #category : 'parsing' }
JSONCParser >> readElement [
	"Take the place of the element first: its own entries come after it."

	| index |
	needsComma := true.
	pending addLast: nil.
	index := pending size.
	(self readValueIn: current) ifNil: [ pending removeLast ] ifNotNil: [ :node | pending at: index put: node ]
]

{ #category : 'parsing' }
JSONCParser >> readMember [

	| member |
	needsComma := true.
	self isAtKey ifFalse: [
			self problem: #keyExpected from: start to: stop.
			^ self skipMember ].
	member := JSONCMember from: start to: stop in: current.
	pending addLast: member.
	self advance.
	kind == #colon
		ifTrue: [ self advance ]
		ifFalse: [
				self problem: #colonExpected from: start to: stop.
				(#( openBrace openBracket number ) includes: kind) ifFalse: [ ^ self ] ].
	member valueNode: (self readValueIn: member)
]

{ #category : 'parsing' }
JSONCParser >> readNextEntry [
	"The token follows an opening bracket, an entry or a comma of the current array or object."

	kind == #comma ifTrue: [ ^ self readComma ].
	(kind == #closeBrace or: [ kind == #closeBracket ]) ifTrue: [ ^ self readClose ].
	kind == #end ifTrue: [ ^ self closeAtEnd ].
	needsComma ifTrue: [
			self
				problem: #commaExpected
				detail: current closingBracket
				from: start
				to: stop ].
	current readEntryWith: self
]

{ #category : 'parsing' }
JSONCParser >> readValueIn: aParent [
	"Read the value that starts here and answer its node. Only open an array or an object. Answer nil when there is no value here."

	kind == #string ifTrue: [ ^ self read: JSONCStringNode in: aParent ].
	kind == #number ifTrue: [ ^ self read: JSONCNumberNode in: aParent ].
	kind == #openBrace ifTrue: [ ^ self open: JSONCObjectNode in: aParent ].
	kind == #openBracket ifTrue: [ ^ self open: JSONCArrayNode in: aParent ].
	kind == #word ifTrue: [ ^ self readWordIn: aParent ].
	kind == #unknown ifFalse: [
			self problem: #valueExpected from: start to: stop.
			kind == #colon ifFalse: [ ^ nil ] ].
	self advance.
	^ nil
]

{ #category : 'parsing' }
JSONCParser >> readWordIn: aParent [

	((self wordIs: 'true') or: [ (self wordIs: 'false') or: [ self wordIs: 'null' ] ]) ifTrue: [
		^ self read: JSONCLiteralNode in: aParent ].
	(language isJSON5 and: [ (self wordIs: 'NaN') or: [ self wordIs: 'Infinity' ] ]) ifTrue: [
		^ self read: JSONCNumberNode in: aParent ].
	self
		problem: #unknownWord
		detail: (self tokenText contractTo: 40)
		from: start
		to: stop.
	self advance.
	^ nil
]

{ #category : 'private' }
JSONCParser >> skipMember [

	[ #( comma closeBrace end ) includes: kind ] whileFalse: [ self advance ]
]

{ #category : 'testing' }
JSONCParser >> wordIs: aString [

	aString size = (stop - start + 1) ifFalse: [ ^ false ].
	aString withIndexDo: [ :character :index | (text at: start + index - 1) == character ifFalse: [ ^ false ] ].
	^ true
]
