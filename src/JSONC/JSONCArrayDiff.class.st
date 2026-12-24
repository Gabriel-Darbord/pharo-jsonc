"
I find the smallest number of elements to add and to remove, to make one array from another. I use the algorithm of Eugene Myers, An O(ND) Difference Algorithm (1986), on the canonical texts of the elements.

	(JSONCArrayDiff from: #( 1 2 3 ) to: #( 1 9 3 4 )) steps. ""#(#keep #change #keep #add)""

The steps go through the two arrays from their starts. An element that goes away where another one comes is one `#change`, so that its own entries can be compared. Two arrays with more than `maximumDistance` differences are compared element by element.
"
Class {
	#name : 'JSONCArrayDiff',
	#superclass : 'Object',
	#instVars : [
		'old',
		'new',
		'steps'
	],
	#category : 'JSONC-Patching',
	#package : 'JSONC',
	#tag : 'Patching'
}

{ #category : 'instance creation' }
JSONCArrayDiff class >> from: anArray to: anotherArray [

	^ self new initializeFrom: anArray to: anotherArray
]

{ #category : 'computing' }
JSONCArrayDiff >> add: added removed: removed to: result [

	| changed |
	changed := removed min: added.
	result
		addAll: (Array new: changed withAll: #change);
		addAll: (Array new: removed - changed withAll: #remove);
		addAll: (Array new: added - changed withAll: #add)
]

{ #category : 'computing' }
JSONCArrayDiff >> computeSteps [
	"What is the same at the two ends needs no search."

	| shortest first last |
	shortest := old size min: new size.
	first := 0.
	[ first < shortest and: [ (old at: first + 1) = (new at: first + 1) ] ] whileTrue: [ first := first + 1 ].
	last := 0.
	[ last < (shortest - first) and: [ (old at: old size - last) = (new at: new size - last) ] ] whileTrue: [ last := last + 1 ].
	old := old copyFrom: first + 1 to: old size - last.
	new := new copyFrom: first + 1 to: new size - last.
	^ OrderedCollection new
		  addAll: ((1 to: first) collect: [ :each | #keep ]);
		  addAll: (self pair: self search);
		  addAll: ((1 to: last) collect: [ :each | #keep ]);
		  yourself
]

{ #category : 'initialization' }
JSONCArrayDiff >> initializeFrom: anArray to: anotherArray [

	old := anArray collect: [ :each | JSONCCanonicalWriter write: each ] as: Array.
	new := anotherArray collect: [ :each | JSONCCanonicalWriter write: each ] as: Array
]

{ #category : 'private' }
JSONCArrayDiff >> maximumDistance [

	^ 1000
]

{ #category : 'computing' }
JSONCArrayDiff >> pair: aCollection [
	"Between two elements that stay, make a change of one that goes and one that comes."

	| result removed added |
	result := OrderedCollection new.
	removed := added := 0.
	aCollection do: [ :step |
			step == #remove ifTrue: [ removed := removed + 1 ].
			step == #add ifTrue: [ added := added + 1 ].
			step == #keep ifTrue: [
					self add: added removed: removed to: result.
					removed := added := 0.
					result addLast: step ] ].
	self add: added removed: removed to: result.
	^ result
]

{ #category : 'computing' }
JSONCArrayDiff >> search [
	"Answer #keep, #remove and #add. In each round, reach as far as one more difference allows, on each diagonal: the elements of the old array read, minus those of the new one."

	| reached rounds offset |
	offset := self maximumDistance + 2.
	reached := Array new: 2 * offset + 1 withAll: 0.
	rounds := OrderedCollection new.
	0 to: (old size + new size min: self maximumDistance) do: [ :distance |
			rounds addLast: (reached copyFrom: offset - distance - 1 to: offset + distance + 1).
			distance negated to: distance by: 2 do: [ :diagonal |
					| x |
					x := (diagonal = distance negated or: [
						      diagonal ~= distance and: [ (reached at: offset + diagonal - 1) < (reached at: offset + diagonal + 1) ] ])
						     ifTrue: [ reached at: offset + diagonal + 1 ]
						     ifFalse: [ (reached at: offset + diagonal - 1) + 1 ].
					[ x < old size and: [ x - diagonal < new size and: [ (old at: x + 1) = (new at: x - diagonal + 1) ] ] ] whileTrue: [
						x := x + 1 ].
					reached at: offset + diagonal put: x.
					(x >= old size and: [ x - diagonal >= new size ]) ifTrue: [ ^ self stepsBackThrough: rounds ] ] ].
	^ self stepsOneByOne
]

{ #category : 'accessing' }
JSONCArrayDiff >> steps [

	^ steps ifNil: [ steps := self computeSteps ]
]

{ #category : 'computing' }
JSONCArrayDiff >> stepsBackThrough: rounds [
	"Go back from the end, one difference in each round."

	| x y result |
	x := old size.
	y := new size.
	result := OrderedCollection new.
	rounds size - 1 to: 1 by: -1 do: [ :distance |
			| before center diagonal isAdded startX |
			before := rounds at: distance + 1.
			center := distance + 2.
			diagonal := x - y.
			isAdded := diagonal = distance negated or: [
				           diagonal ~= distance and: [ (before at: center + diagonal - 1) < (before at: center + diagonal + 1) ] ].
			startX := isAdded
				          ifTrue: [ before at: center + diagonal + 1 ]
				          ifFalse: [ (before at: center + diagonal - 1) + 1 ].
			x - startX timesRepeat: [ result addFirst: #keep ].
			result addFirst: (isAdded
					 ifTrue: [ #add ]
					 ifFalse: [ #remove ]).
			y := startX - diagonal.
			x := startX.
			isAdded
				ifTrue: [ y := y - 1 ]
				ifFalse: [ x := x - 1 ] ].
	x timesRepeat: [ result addFirst: #keep ].
	^ result
]

{ #category : 'computing' }
JSONCArrayDiff >> stepsOneByOne [

	| shortest |
	shortest := old size min: new size.
	^ OrderedCollection new
		  addAll: ((1 to: shortest) collect: [ :index |
						   (old at: index) = (new at: index)
							   ifTrue: [ #keep ]
							   ifFalse: [ #change ] ]);
		  addAll: (Array new: old size - shortest withAll: #remove);
		  addAll: (Array new: new size - shortest withAll: #add);
		  yourself
]
