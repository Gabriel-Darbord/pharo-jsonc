Extension { #name : 'JSONPathNode' }

{ #category : '*JSONC-JSONPath' }
JSONPathNode >> jsoncPath [
	"Answer the path of my place in a JSONCDocument, where the first index is 1. In a JSONPath it is 0."

	^ self nodesBelowRoot
		  collect: [ :node |
				  node key isString
					  ifTrue: [ node key ]
					  ifFalse: [ node key + 1 ] ]
		  as: Array
]
