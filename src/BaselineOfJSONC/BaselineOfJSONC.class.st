"
Load the library for JSON, JSON with comments and JSON5, and its SUnit tests.

Metacello new
    baseline: 'JSONC';
    repository: 'github://Gabriel-Darbord/pharo-jsonc:main/src';
    load: 'Tests'.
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
				package: 'JSONC';
				package: 'JSONC-Tests' with: [ spec requires: #( 'JSONC' ) ];
				package: 'JSONC-Checks' with: [ spec requires: #( 'JSONC' ) ];
				group: 'default' with: #( 'JSONC' );
				group: 'Tests' with: #( 'JSONC-Tests' );
				group: 'Checks' with: #( 'JSONC-Checks' ) ]
]
