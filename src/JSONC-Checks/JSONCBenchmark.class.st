"
I measure how the time grows with the size of a text, next to NeoJSON when the image has it.

	JSONCBenchmark run. ""a table, in Markdown""

The texts are plain JSON on many lines, with strings, numbers, arrays and objects, so that every reader can read them. Each time is the shortest of some runs, after a garbage collection.
"
Class {
	#name : 'JSONCBenchmark',
	#superclass : 'Object',
	#instVars : [
		'results'
	],
	#category : 'JSONC-Checks',
	#package : 'JSONC-Checks'
}

{ #category : 'running' }
JSONCBenchmark class >> run [

	^ self new runOn: #( 1 2 4 10 )
]

{ #category : 'running' }
JSONCBenchmark >> measure: aBlock [
	"Answer the shortest time in milliseconds."

	| times |
	times := (1 to: 5) collect: [ :each |
			         3 timesRepeat: [ Smalltalk garbageCollect ].
			         aBlock timeToRun asMilliSeconds ].
	^ times min
]

{ #category : 'running' }
JSONCBenchmark >> neoJSONOn: aString value: aValue [
	"NeoJSON is optional: without it there is nothing to compare with."

	| environment reader writer |
	environment := self class environment.
	reader := environment at: #NeoJSONReader ifAbsent: [ ^ #(  ) ].
	writer := environment at: #NeoJSONWriter.
	^ {
		  ('NeoJSON: read values' -> [ reader fromString: aString ]).
		  ('NeoJSON: write values' -> [ writer toStringPretty: aValue ]) }
]

{ #category : 'running' }
JSONCBenchmark >> operationsOn: aString [
	"Answer associations from a name to a block."

	| tree value last line |
	tree := JSONCReader json treeOf: aString.
	value := tree value.
	last := {
		        value size.
		        'name' }.
	line := JSONCWriter new
		        style: ((JSONCStyle for: JSONCLanguage json)
				         compact;
				         yourself);
		        write: value.
	^ {
		  ('Read values' -> [ JSONCReader json read: aString ]).
		  ('Read the tree of places' -> [ JSONCReader json treeOf: aString ]).
		  ('Read, set one value' -> [ (JSONCDocument fromString: aString language: JSONCLanguage json) at: last put: 'new' ]).
		  ('Read, set a value of each object' -> [ self setAllNamesOf: aString ]).
		  ('The same, for a text on one line' -> [ self setAllNamesOf: line ]).
		  ('Format' -> [ JSONCFormatter new format: tree ]).
		  ('Write values' -> [ JSONCWriter write: value language: JSONCLanguage json ]).
		  ('STONJSON: read values' -> [ STONJSON fromString: aString ]).
		  ('STONJSON: write values' -> [ STONJSON toStringPretty: value ]) } , (self neoJSONOn: aString value: value)
]

{ #category : 'running' }
JSONCBenchmark >> runOn: sizes [
	"The sizes are in millions of characters."

	results := OrderedDictionary new.
	sizes do: [ :size |
			(self operationsOn: (self textOf: size)) do: [ :each |
				(results at: each key ifAbsentPut: [ OrderedCollection new ]) addLast: (self measure: each value) ] ].
	^ self tableOf: sizes
]

{ #category : 'running' }
JSONCBenchmark >> setAllNamesOf: aString [
	"Make one change of many edits."

	| document |
	document := JSONCDocument fromString: aString language: JSONCLanguage json.
	document change: [ :draft |
			1 to: document tree root children size do: [ :index |
					draft
						at: {
								index.
								'name' }
						put: 'new' ] ]
]

{ #category : 'printing' }
JSONCBenchmark >> tableOf: sizes [

	^ String streamContents: [ :stream |
			  stream nextPutAll: '| Milliseconds |'.
			  sizes do: [ :size | stream << ' ' << size printString << ' MB |' ].
			  stream
				  lf;
				  nextPutAll: '| --- |'.
			  sizes do: [ :size | stream nextPutAll: ' ---: |' ].
			  results keysAndValuesDo: [ :name :times |
					  stream lf.
					  stream << '| ' << name << ' |'.
					  times do: [ :time | stream << ' ' << time printString << ' |' ] ] ]
]

{ #category : 'texts' }
JSONCBenchmark >> textOf: aNumber [
	"Answer a text of at least this many millions of characters."

	| entries |
	entries := (1 to: (aNumber * 1000000 / 220) ceiling) collect: [ :index |
			           OrderedDictionary new
				           at: 'id' put: index;
				           at: 'name' put: ('entry number {1}' format: { index });
				           at: 'path' put: ('src/main/{1}/"quoted"' format: { index });
				           at: 'enabled' put: index even;
				           at: 'weight' put: index / 8.0;
				           at: 'tags' put: #( 'one' 'two' 'three' );
				           at: 'parent' put: nil;
				           yourself ].
	^ JSONCWriter write: entries language: JSONCLanguage json
]
