"
I load the library for JSON, JSON with comments and JSON5.

	Metacello new
		baseline: 'JSONC';
		repository: 'github://Gabriel-Darbord/pharo-jsonc:main/src';
		load.

My groups:

- `Core`: the library alone, which depends on no other project.
- `default`: the library and its page in the inspector, which needs the Spec of a normal Pharo image.
- `JSONPath`: the library, and edits at the places that a JSONPath selects. It loads pharo-jsonpath.
- `Tests`: all of this with its SUnit tests.
- `Checks`: the image side of the comparisons with other programs, in the directory `checks`.
- `Benchmark`: the measures of time, with NeoJSON to compare.
"
Class {
	#name : 'BaselineOfJSONC',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfJSONC',
	#package : 'BaselineOfJSONC'
}

{ #category : 'baselines' }
BaselineOfJSONC >> baseline: spec [

	<baseline>
	spec for: #common do: [
		spec
			baseline: 'JSONPath' with: [
				spec
					repository: 'github://Gabriel-Darbord/pharo-jsonpath:main/src';
					loads: #( 'Core' ) ];
			baseline: 'NeoJSON' with: [
				spec
					repository: 'github://svenvc/NeoJSON:v18/repository';
					loads: #( 'core' ) ].
		spec
			package: 'JSONC';
			package: 'JSONC-Inspector' with: [ spec requires: #( 'JSONC' ) ];
			package: 'JSONC-JSONPath' with: [ spec requires: #( 'JSONC' 'JSONPath' ) ];
			package: 'JSONC-Tests' with: [ spec requires: #( 'JSONC' ) ];
			package: 'JSONC-Inspector-Tests' with: [ spec requires: #( 'JSONC-Inspector' ) ];
			package: 'JSONC-JSONPath-Tests' with: [ spec requires: #( 'JSONC-JSONPath' ) ];
			package: 'JSONC-Checks' with: [ spec requires: #( 'JSONC' ) ].
		spec
			group: 'Core' with: #( 'JSONC' );
			group: 'default' with: #( 'Core' 'JSONC-Inspector' );
			group: 'JSONPath' with: #( 'JSONC-JSONPath' );
			group: 'Tests' with: #( 'JSONC-Tests' 'JSONC-Inspector-Tests' 'JSONC-JSONPath-Tests' );
			group: 'Checks' with: #( 'JSONC-Checks' );
			group: 'Benchmark' with: #( 'JSONC-Checks' 'NeoJSON' ) ]
]
