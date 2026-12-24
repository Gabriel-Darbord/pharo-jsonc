"
I am what is between the brackets of one array or object that changed. I start with the pieces of the text, take away the entries that are gone, add the new ones, and correct the commas. Then the pieces that are still in the text stay, and each hole between them is an edit.

What I take away is an entry, its comments and one comma. Of the spaces on its two sides I keep one, so that the lines of the entry go and the next one keeps its indentation.

What I add is on its own line when the entries next to it are, with the same indentation, and on the same line when they are not.
"
Class {
	#name : 'JSONCBody',
	#superclass : 'Object',
	#instVars : [
		'renderer',
		'layout',
		'container',
		'node',
		'pieces',
		'style',
		'indentation',
		'trailingComma',
		'positions',
		'piecesAfter',
		'piecesBefore',
		'lineIndentation'
	],
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'instance creation' }
JSONCBody class >> new: aDraftContainer style: aStyle indentation: aString renderer: aRenderer [
	"For a container that is not in the text yet, and starts on a line with this indentation."

	^ self new
		  initializeContainer: aDraftContainer renderer: aRenderer;
		  initializeStyle: aStyle indentation: aString;
		  yourself
]

{ #category : 'instance creation' }
JSONCBody class >> on: aDraftContainer renderer: aRenderer [
	"For a container that is in the text."

	^ self new
		  initializeContainer: aDraftContainer renderer: aRenderer;
		  readPieces;
		  yourself
]

{ #category : 'correcting' }
JSONCBody >> addCommaAfter: anEntry in: result [

	| index |
	index := result size - 1.
	[ (result at: index) == anEntry ] whileFalse: [ index := index - 2 ].
	result
		add: (JSONCPiece spaces: '') afterIndex: index;
		add: JSONCPiece comma afterIndex: index + 1
]

{ #category : 'inserting' }
JSONCBody >> addCommaTo: added [
	"When the next entry is on the same line, a comment after the comma would belong to it. So there the comma comes last."

	added
		addLast: (JSONCPiece spaces: '');
		addLast: JSONCPiece comma
]

{ #category : 'rendering' }
JSONCBody >> addEdits [
	"Each hole between two pieces that stay is an edit."

	| position added |
	self removeEntries.
	self insertItems.
	self correct.
	position := node start + 1.
	added := WriteStream on: String new.
	pieces do: [ :piece |
			piece isNew
				ifTrue: [ added nextPutAll: piece text ]
				ifFalse: [
						piece start <= piece stop ifTrue: [
								renderer replaceFrom: position to: piece start - 1 with: added contents.
								added := WriteStream on: String new.
								piece item ifNotNil: [ :item | renderer addEditsOfItem: item in: node ].
								position := piece stop + 1 ] ] ].
	renderer replaceFrom: position to: node stop - 1 with: added contents
]

{ #category : 'inserting' }
JSONCBody >> addInsertedPieces [
	"0 stands for the opening bracket."

	| result |
	result := OrderedCollection new.
	piecesAfter at: 0 ifPresent: [ :added | result addAll: added ].
	result addLast: pieces first.
	self piecesDo: [ :piece :index |
			piecesBefore at: index ifPresent: [ :added | result addAll: added ].
			result addLast: piece.
			piecesAfter at: index ifPresent: [ :added | result addAll: added ].
			result addLast: (pieces at: index + 1) ].
	pieces := result
]

{ #category : 'correcting' }
JSONCBody >> addSpaces: aPiece to: result [

	result addLast: (self join: result removeLast with: aPiece)
]

{ #category : 'inserting' }
JSONCBody >> betweenKeyAndValueOf: aMember [

	^ renderer text copyFrom: aMember keyStop + 1 to: aMember valueNode start - 1
]

{ #category : 'inserting' }
JSONCBody >> commaAtStartOfLine [
	"When the commas start the lines, answer the spaces before one and after it. Else answer nil."

	self piecesDo: [ :piece :index |
			piece isComma ifTrue: [
					^ (self isCommaAtStartOfLine: index) ifTrue: [
							  {
								  (pieces at: index - 1) text.
								  (pieces at: index + 1) text } ] ] ].
	^ nil
]

{ #category : 'inserting' }
JSONCBody >> commentsAfter: anItem [

	^ anItem entry ifNil: [ #(  ) ] ifNotNil: [ :entry | (renderer commentsOf: entry) second ]
]

{ #category : 'inserting' }
JSONCBody >> commentsBefore: anItem [
	"In an array there is no key, so the comments between the key and the value come before the value."

	| comments |
	anItem entry ifNil: [ ^ #(  ) ].
	comments := (renderer commentsOf: anItem entry) first.
	^ (anItem comesFromMember and: [ container isArray ])
		  ifTrue: [ comments , (renderer commentsInsideMember: anItem entry) ]
		  ifFalse: [ comments ]
]

{ #category : 'correcting' }
JSONCBody >> correct [

	self correctCommas.
	self moveCommas.
	self startComments.
	self endLineComments
]

{ #category : 'correcting' }
JSONCBody >> correctCommas [
	"Leave one comma between two entries. The last entry has one if it had one before."

	| result entry comma |
	result := OrderedCollection with: pieces first.
	self piecesDo: [ :piece :index |
			(piece isEntry and: [ entry isNotNil and: [ comma isNil ] ]) ifTrue: [ self addCommaAfter: entry in: result ].
			(piece isComma and: [ entry isNil or: [ comma isNotNil ] ])
				ifTrue: [ self addSpaces: (pieces at: index + 1) to: result ]
				ifFalse: [
						result addLast: piece.
						result addLast: (pieces at: index + 1).
						piece isComma ifTrue: [ comma := piece ].
						piece isEntry ifTrue: [
								entry := piece.
								comma := nil ] ] ].
	(entry isNotNil and: [ trailingComma and: [ comma isNil ] ]) ifTrue: [ self addCommaAfter: entry in: result ].
	(comma isNotNil and: [ trailingComma not ]) ifTrue: [ self removeComma: comma in: result ].
	pieces := result
]

{ #category : 'correcting' }
JSONCBody >> endLineComments [
	"A line end must come just after a line comment: any space before it would become a part of the comment."

	self piecesDo: [ :piece :index |
			| spaces |
			spaces := (pieces at: index + 1) text.
			(piece isLineComment and: [ spaces isEmpty or: [ (layout isLineEnd: spaces first) not ] ]) ifTrue: [
					pieces at: index + 1 put: (JSONCPiece spaces: ((layout hasLineEnd: spaces)
								  ifTrue: [ layout fromFirstLineEndIn: spaces ]
								  ifFalse: [ self spacesAfterLineCommentAt: index ])) ] ]
]

{ #category : 'inserting' }
JSONCBody >> findLineIndentation [
	"This looks at all the pieces, so it is done once for all the new entries."

	self piecesDo: [ :piece :index |
			(piece isEntry and: [ layout hasLineEnd: (pieces at: index - 1) text ]) ifTrue: [
				^ layout afterLastLineEndIn: (pieces at: index - 1) text ] ].
	^ style multiline
		  ifTrue: [ indentation , style indentation ]
		  ifFalse: [ indentation ]
]

{ #category : 'inserting' }
JSONCBody >> findPositions [
	"Answer the index of the entry of each item."

	positions := IdentityDictionary new.
	self piecesDo: [ :piece :index | piece item ifNotNil: [ :item | positions at: item put: index ] ]
]

{ #category : 'inserting' }
JSONCBody >> hasLineEndFrom: first to: last [

	first + 1 to: last - 1 by: 2 do: [ :index | (layout hasLineEnd: (pieces at: index) text) ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'inserting' }
JSONCBody >> indentationNear: anIndex [
	"Answer what is before an entry that starts its line: this one, or else the first one that does."

	| spaces |
	spaces := (pieces at: anIndex - 1) text.
	(layout hasLineEnd: spaces) ifTrue: [ ^ layout afterLastLineEndIn: spaces ].
	^ lineIndentation ifNil: [ lineIndentation := self findLineIndentation ]
]

{ #category : 'inserting' }
JSONCBody >> indentationOfComments [
	"An empty container can have comments on their own lines."

	self piecesDo: [ :piece :index |
		(layout hasLineEnd: (pieces at: index - 1) text) ifTrue: [ ^ layout afterLastLineEndIn: (pieces at: index - 1) text ] ].
	^ nil
]

{ #category : 'inserting' }
JSONCBody >> indexAfterCommentsOf: anIndex [
	"Answer the index of the last piece on the line of an entry that belongs to it: its comma or a comment."

	| entry last |
	entry := (pieces at: anIndex) entry.
	last := anIndex.
	anIndex + 2 to: pieces size by: 2 do: [ :index |
			| piece |
			piece := pieces at: index.
			(piece isComma and: [ (self isCommaAtStartOfLine: index) not ]) ifTrue: [ last := index ].
			piece isComment ifTrue: [
					piece owner == entry ifFalse: [ ^ last ].
					last := index ].
			piece isEntry ifTrue: [ ^ last ] ].
	^ last
]

{ #category : 'inserting' }
JSONCBody >> indexAfterCommentsOfContainer [

	| last |
	last := 0.
	self piecesDo: [ :piece :index | (piece isComment and: [ piece owner == node and: [ node isNotNil ] ]) ifTrue: [ last := index ] ].
	^ last
]

{ #category : 'inserting' }
JSONCBody >> indexOfEntryBefore: anIndex [

	anIndex - 2 to: 2 by: -2 do: [ :index | (pieces at: index) isEntry ifTrue: [ ^ index ] ].
	^ 0
]

{ #category : 'inserting' }
JSONCBody >> indexOfFirstCommentOf: anIndex [
	"The comma can be between the comments."

	| entry first |
	entry := (pieces at: anIndex) entry.
	first := anIndex.
	anIndex - 2 to: 2 by: -2 do: [ :index |
			| piece |
			piece := pieces at: index.
			piece isComma ifFalse: [
					(piece isComment and: [ piece owner == entry ]) ifFalse: [ ^ first ].
					first := index ] ].
	^ first
]

{ #category : 'initialization' }
JSONCBody >> initializeContainer: aDraftContainer renderer: aRenderer [

	container := aDraftContainer.
	node := aDraftContainer node.
	renderer := aRenderer.
	layout := aRenderer layout
]

{ #category : 'initialization' }
JSONCBody >> initializeStyle: aStyle indentation: aString [

	style := aStyle.
	indentation := aString.
	trailingComma := aStyle trailingCommas and: [ aStyle multiline ].
	pieces := OrderedCollection with: (JSONCPiece spaces: '')
]

{ #category : 'inserting' }
JSONCBody >> insert: items after: anIndex next: next [

	| place onLines inside near added comma |
	items isEmpty ifTrue: [ ^ self ].
	place := self indexAfterCommentsOf: anIndex.
	near := self styleAt: anIndex.
	onLines := next
		           ifNil: [ self hasLineEndFrom: (self indexOfEntryBefore: anIndex) to: anIndex ]
		           ifNotNil: [ self hasLineEndFrom: anIndex to: next ].
	inside := self indentationNear: anIndex.
	comma := self commaAtStartOfLine.
	added := OrderedCollection new.
	items do: [ :item |
			| spaces |
			spaces := onLines
				          ifTrue: [ near lineEnd , inside ]
				          ifFalse: [ near commaSpace ].
			comma ifNil: [ added addLast: (JSONCPiece spaces: spaces) ] ifNotNil: [
					added
						addLast: (JSONCPiece spaces: comma first);
						addLast: JSONCPiece comma;
						addLast: (JSONCPiece spaces: comma second) ].
			added addAll: (self
					 piecesFor: item
					 near: (pieces at: anIndex) entry
					 multiline: onLines
					 indentation: inside) ].
	piecesAfter at: place put: added
]

{ #category : 'inserting' }
JSONCBody >> insert: items before: anIndex previous: previous [

	| place onLines inside near added |
	items isEmpty ifTrue: [ ^ self ].
	place := self indexOfFirstCommentOf: anIndex.
	near := self styleAt: anIndex.
	onLines := self hasLineEndFrom: (previous ifNil: [ 0 ]) to: anIndex.
	inside := self indentationNear: anIndex.
	added := OrderedCollection new.
	items do: [ :item |
			added addAll: (self
					 piecesFor: item
					 near: (pieces at: anIndex) entry
					 multiline: onLines
					 indentation: inside).
			added addLast: (JSONCPiece spaces: (onLines
						  ifTrue: [ near lineEnd , inside ]
						  ifFalse: [ near commaSpace ])) ].
	piecesBefore at: place put: added
]

{ #category : 'inserting' }
JSONCBody >> insert: items between: previous and: next [
	"The two are indexes of entries, or nil at a bracket."

	| split |
	items isEmpty ifTrue: [ ^ self ].
	(previous isNil and: [ next isNil ]) ifTrue: [ ^ self insertFirst: items ].
	next ifNil: [ ^ self insert: items after: previous next: nil ].
	previous ifNil: [ ^ self insert: items before: next previous: nil ].
	split := items findFirst: [ :each | each isBeforeNext ].
	split = 0 ifTrue: [ split := items size + 1 ].
	self insert: (items first: split - 1) after: previous next: next.
	self insert: (items allButFirst: split - 1) before: next previous: previous
]

{ #category : 'inserting' }
JSONCBody >> insertFirst: items [
	"There is no other entry. Come after the comments that belong to the container, on another line: on the same one they would belong to the entry."

	| index added inside padding onLines |
	index := self indexAfterCommentsOfContainer.
	onLines := style multiline or: [ index > 0 ].
	added := OrderedCollection new.
	inside := self indentationOfComments ifNil: [ indentation , style indentation ].
	padding := self paddingInside.
	items doWithIndex: [ :item :position |
			added addLast: (JSONCPiece spaces: (onLines
						  ifTrue: [ style lineEnd , inside ]
						  ifFalse: [
								  position = 1
									  ifTrue: [ padding ]
									  ifFalse: [ style commaSpace ] ])).
			added addAll: (self
					 piecesFor: item
					 near: nil
					 multiline: onLines
					 indentation: (onLines
							  ifTrue: [ inside ]
							  ifFalse: [ indentation ])) ].
	piecesAfter at: index put: added.
	onLines
		ifTrue: [ (layout hasLineEnd: pieces last text) ifFalse: [ self replaceLastSpaces: style lineEnd , indentation ] ]
		ifFalse: [ pieces size = 1 ifTrue: [ self replaceLastSpaces: padding ] ]
]

{ #category : 'inserting' }
JSONCBody >> insertItems [
	"Collect the new items between two that are in place, then put them all in at once."

	| group previous |
	self findPositions.
	piecesAfter := IdentityDictionary new.
	piecesBefore := IdentityDictionary new.
	group := OrderedCollection new.
	container items do: [ :item |
			item isInPlace
				ifTrue: [
						| piece |
						piece := positions at: item.
						self insert: group between: previous and: piece.
						group := OrderedCollection new.
						previous := piece ]
				ifFalse: [ group addLast: item ] ].
	self insert: group between: previous and: nil.
	(piecesAfter isEmpty and: [ piecesBefore isEmpty ]) ifFalse: [ self addInsertedPieces ]
]

{ #category : 'removing' }
JSONCBody >> isCommaAtStartOfLine: anIndex [
	"Answer whether the comma starts a line and the next entry is on it."

	^ (layout hasLineEnd: (pieces at: anIndex - 1) text) and: [
		  anIndex + 2 <= pieces size and: [ (layout hasLineEnd: (pieces at: anIndex + 1) text) not ] ]
]

{ #category : 'removing' }
JSONCBody >> join: spaces after: previous before: next [
	"The two pieces are nil at a bracket. After a line comment there must be a line end. A comment that starts its line keeps its line: on another one it would belong to something else."

	| joined |
	joined := self
		          joinFirst: spaces first
		          last: spaces last
		          after: previous
		          before: next.
	(layout hasLineEnd: joined text) ifTrue: [ ^ joined ].
	((previous isNotNil and: [ previous isLineComment ]) or: [ next isNotNil and: [ next isComment ] ]) ifFalse: [ ^ joined ].
	^ spaces detect: [ :each | layout hasLineEnd: each text ] ifNone: [ joined ]
]

{ #category : 'correcting' }
JSONCBody >> join: aPiece with: anotherPiece [
	"The comma between them is gone. Two line ends would make an empty line, and separate a comment from its entry."

	aPiece text isEmpty ifTrue: [ ^ anotherPiece ].
	anotherPiece text isEmpty ifTrue: [ ^ aPiece ].
	((layout hasLineEnd: aPiece text) and: [ layout hasLineEnd: anotherPiece text ]) ifTrue: [
		^ self joinLines: aPiece with: anotherPiece ].
	^ JSONCPiece spaces: aPiece text , anotherPiece text
]

{ #category : 'removing' }
JSONCBody >> joinAroundComma: aPiece with: anotherPiece [
	"Only a comma is gone. The line end that was next to it stays."

	(layout hasLineEnd: aPiece text) ifTrue: [
			^ (layout hasLineEnd: anotherPiece text)
				  ifTrue: [ self joinLines: aPiece with: anotherPiece ]
				  ifFalse: [ aPiece ] ].
	^ ((layout hasLineEnd: anotherPiece text) or: [ anotherPiece text size > aPiece text size ])
		  ifTrue: [ anotherPiece ]
		  ifFalse: [ aPiece ]
]

{ #category : 'removing' }
JSONCBody >> joinFirst: first last: last after: previous before: next [
	"Before the closing bracket, the last spaces give the place of the bracket. An entry that is now the first one goes to the line of the one that is gone."

	| firstEnds lastEnds |
	next ifNil: [ ^ last ].
	firstEnds := layout lineEndsIn: first text.
	lastEnds := layout lineEndsIn: last text.
	lastEnds = 0 ifTrue: [ ^ first ].
	firstEnds = 0 ifTrue: [
			^ (previous isNil and: [ next isEntry ])
				  ifTrue: [ first ]
				  ifFalse: [ last ] ].
	(previous isNil and: [ lastEnds > firstEnds ]) ifTrue: [
			^ self piece: (layout throughLastLineEndIn: first text) , (layout afterLastLineEndIn: last text) like: {
					  first.
					  last } ].
	^ self joinLines: first with: last
]

{ #category : 'correcting' }
JSONCBody >> joinLines: aPiece with: anotherPiece [
	"Keep the empty lines of one side only, and the indentation of what follows."

	(layout lineEndsIn: anotherPiece text) > (layout lineEndsIn: aPiece text) ifTrue: [ ^ anotherPiece ].
	^ self piece: (layout throughLastLineEndIn: aPiece text) , (layout afterLastLineEndIn: anotherPiece text) like: {
			  aPiece.
			  anotherPiece }
]

{ #category : 'removing' }
JSONCBody >> joinSpaces [
	"Take away the pieces that are removed. The spaces around them become one."

	| result spaces previous onlyComma |
	result := OrderedCollection new.
	spaces := OrderedCollection new.
	onlyComma := true.
	1 to: pieces size by: 2 do: [ :index |
			| next |
			spaces addLast: (pieces at: index).
			next := index < pieces size ifTrue: [ pieces at: index + 1 ].
			(next isNotNil and: [ next isRemoved ])
				ifTrue: [ onlyComma := onlyComma and: [ next isComma ] ]
				ifFalse: [
						result addLast: (spaces size = 1
								 ifTrue: [ spaces first ]
								 ifFalse: [
										 onlyComma
											 ifTrue: [ self joinAroundComma: spaces first with: spaces last ]
											 ifFalse: [ self join: spaces after: previous before: next ] ]).
						next ifNotNil: [ result addLast: next ].
						previous := next.
						spaces := OrderedCollection new.
						onlyComma := true ] ].
	pieces := result
]

{ #category : 'inserting' }
JSONCBody >> keyOf: anItem style: aStyle [

	^ anItem hasKeyOfEntry
		  ifTrue: [ renderer text copyFrom: anItem entry start to: anItem entry keyStop ]
		  ifFalse: [ renderer keyTextOf: anItem style: aStyle ]
]

{ #category : 'correcting' }
JSONCBody >> moveCommaAt: anIndex after: aCommentIndex [
	"The number of the pieces stays the same, so only the ones between the two places move."

	pieces at: anIndex - 1 put: (self join: (pieces at: anIndex - 1) with: (pieces at: anIndex + 1)).
	anIndex + 2 to: aCommentIndex do: [ :index | pieces at: index - 2 put: (pieces at: index) ].
	pieces
		at: aCommentIndex - 1 put: (JSONCPiece spaces: '');
		at: aCommentIndex put: JSONCPiece comma
]

{ #category : 'correcting' }
JSONCBody >> moveCommas [
	"When the next entry is on the same line, a comment after the comma belongs to it. So a comma goes after the comments of the entry before it."

	| entry comma comment |
	self piecesDo: [ :piece :index |
			(layout hasLineEnd: (pieces at: index - 1) text) ifTrue: [ entry := comma := comment := nil ].
			piece isEntry ifTrue: [
					comment ifNotNil: [ self moveCommaAt: comma after: comment ].
					entry := piece entry.
					comma := comment := nil ].
			(piece isComma and: [ entry isNotNil ]) ifTrue: [ comma := index ].
			(piece isComment and: [ comma isNotNil and: [ piece owner == entry ] ]) ifTrue: [ comment := index ] ]
]

{ #category : 'inserting' }
JSONCBody >> paddingInside [
	"What is inside the brackets now, or what other brackets have inside them."

	pieces last text isEmpty ifFalse: [ ^ pieces last text ].
	^ container isObject
		  ifTrue: [ style objectPadding ]
		  ifFalse: [ style arrayPadding ]
]

{ #category : 'private' }
JSONCBody >> piece: aString like: candidates [
	"Take a piece of the text when one is the same, so that there is less to change."

	^ candidates detect: [ :each | each text = aString ] ifNone: [ JSONCPiece spaces: aString ]
]

{ #category : 'inserting' }
JSONCBody >> piecesAbove: comments onLines: aBoolean spaces: aString [
	"A line comment above an entry must start its line: at the end of another line it would belong to something else."

	| result mustEnd |
	result := OrderedCollection new.
	mustEnd := aBoolean or: [ comments anySatisfy: [ :each | each isLineComment ] ].
	comments do: [ :comment |
			result addLast: (JSONCPiece comment: comment text).
			result addLast: (JSONCPiece spaces: (mustEnd
						  ifTrue: [ aString ]
						  ifFalse: [ ' ' ])) ].
	(mustEnd and: [ result isNotEmpty ]) ifTrue: [ result first spacesBefore: aString ].
	^ result
]

{ #category : 'enumerating' }
JSONCBody >> piecesDo: aBlock [
	"Not the spaces."

	2 to: pieces size by: 2 do: [ :index | aBlock cull: (pieces at: index) cull: index ]
]

{ #category : 'inserting' }
JSONCBody >> piecesFor: anItem near: anEntry multiline: aBoolean indentation: aString [
	"Answer a comment, an entry or a comma at each odd index, and the spaces between them. An entry that moves has its comments."

	| near result |
	near := self styleOf: anItem near: anEntry multiline: aBoolean.
	result := self piecesAbove: (self commentsBefore: anItem) onLines: aBoolean spaces: near lineEnd , aString.
	result addLast: (JSONCPiece entry: (self textOf: anItem style: near indentation: aString)).
	aBoolean ifTrue: [ self addCommaTo: result ].
	(self commentsAfter: anItem) do: [ :comment |
			result
				addLast: (JSONCPiece spaces: ' ');
				addLast: (JSONCPiece comment: comment text) ].
	aBoolean ifFalse: [ self addCommaTo: result ].
	^ result
]

{ #category : 'initialization' }
JSONCBody >> readPieces [

	| inPlace |
	self
		initializeStyle: ((layout styleNear: nil in: node)
				 multiline: (layout isMultiline: node);
				 yourself)
		indentation: (layout indentationAt: node start).
	node children isEmpty ifFalse: [ trailingComma := layout hasTrailingComma: node ].
	pieces := JSONCPieceReader read: node layout: layout.
	inPlace := IdentityDictionary new.
	container items do: [ :item | item isInPlace ifTrue: [ inPlace at: item entry put: item ] ].
	self piecesDo: [ :piece | piece isEntry ifTrue: [ piece item: (inPlace at: piece entry ifAbsent: [ nil ]) ] ]
]

{ #category : 'correcting' }
JSONCBody >> removeComma: aComma in: result [

	| index spaces |
	index := result size - 1.
	[ (result at: index) == aComma ] whileFalse: [ index := index - 2 ].
	spaces := result at: index + 1.
	result
		removeAt: index + 1;
		removeAt: index.
	result at: index - 1 put: (self join: (result at: index - 1) with: spaces)
]

{ #category : 'removing' }
JSONCBody >> removeCommas [
	"One for each entry that goes: the one after it. The last entry takes the one before it, and so does each entry when the commas start the lines."

	| kept mustRemove |
	kept := OrderedCollection new.
	mustRemove := false.
	self piecesDo: [ :piece :index |
			piece isComma ifTrue: [
					mustRemove
						ifTrue: [ piece remove ]
						ifFalse: [ kept addLast: index ].
					mustRemove := false ].
			(piece isEntry and: [ piece isRemoved ]) ifTrue: [
					(kept isNotEmpty and: [ self isCommaAtStartOfLine: kept last ])
						ifTrue: [ (pieces at: kept removeLast) remove ]
						ifFalse: [ mustRemove := true ] ] ].
	(mustRemove and: [ kept isNotEmpty ]) ifTrue: [ (pieces at: kept removeLast) remove ]
]

{ #category : 'removing' }
JSONCBody >> removeEntries [

	| gone |
	gone := IdentitySet new.
	self piecesDo: [ :piece |
			(piece isEntry and: [ piece item isNil ]) ifTrue: [
					piece remove.
					gone add: piece entry ] ].
	gone isEmpty ifTrue: [ ^ self ].
	self piecesDo: [ :piece | (piece isComment and: [ gone includes: piece owner ]) ifTrue: [ piece remove ] ].
	self removeCommas.
	self joinSpaces
]

{ #category : 'inserting' }
JSONCBody >> replaceLastSpaces: aString [

	pieces last text = aString ifTrue: [ ^ self ].
	pieces
		removeLast;
		addLast: (JSONCPiece spaces: aString)
]

{ #category : 'correcting' }
JSONCBody >> spacesAfterLineCommentAt: anIndex [

	^ style lineEnd , (anIndex + 1 = pieces size
		   ifTrue: [ indentation ]
		   ifFalse: [ indentation , style indentation ])
]

{ #category : 'correcting' }
JSONCBody >> startComments [

	self piecesDo: [ :piece :index |
			(piece spacesBefore isNotNil and: [ (layout hasLineEnd: (pieces at: index - 1) text) not ]) ifTrue: [
				pieces at: index - 1 put: (JSONCPiece spaces: piece spacesBefore) ] ]
]

{ #category : 'inserting' }
JSONCBody >> styleAt: anIndex [

	^ layout styleNear: (pieces at: anIndex) entry in: node
]

{ #category : 'inserting' }
JSONCBody >> styleOf: anItem near: anEntry multiline: aBoolean [

	node ifNil: [ ^ style copy ].
	^ layout
		  styleOf: anItem value
		  near: anEntry
		  in: node
		  multiline: aBoolean
]

{ #category : 'rendering' }
JSONCBody >> text [

	self insertItems.
	self correct.
	^ String streamContents: [ :stream |
			  stream nextPut: (container isObject
					   ifTrue: [ ${ ]
					   ifFalse: [ $[ ]).
			  pieces do: [ :piece | stream nextPutAll: piece text ].
			  stream nextPut: (container isObject
					   ifTrue: [ $} ]
					   ifFalse: [ $] ]) ]
]

{ #category : 'inserting' }
JSONCBody >> textOf: anItem style: aStyle indentation: aString [

	| value start |
	value := anItem value textBy: renderer style: aStyle indentation: aString.
	container isArray ifTrue: [ ^ value ].
	start := anItem comesFromMember
		         ifTrue: [ (self keyOf: anItem style: aStyle) , (self betweenKeyAndValueOf: anItem entry) ]
		         ifFalse: [ ((JSONCWriter on: aStyle) writeKey: anItem key) , aStyle colon ].
	^ start , value
]
