"
I am the place of `true`, `false` or `null`.
"
Class {
	#name : 'JSONCLiteralNode',
	#superclass : 'JSONCNode',
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}

{ #category : 'reading' }
JSONCLiteralNode >> readWith: aValueReader [

	^ aValueReader literalAt: start
]
