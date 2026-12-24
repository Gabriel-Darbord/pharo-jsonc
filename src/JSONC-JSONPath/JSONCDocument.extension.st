Extension { #name : 'JSONCDocument' }

{ #category : '*JSONC-JSONPath' }
JSONCDocument >> applyEdit: aJSONPathEdit [
	"Make the changes of a JSONPathEdit, all or none. pharo-jsonpath says what they are and which ones are in conflict."

	self checkCanChange.
	tree root ifNil: [ ^ #(  ) ].
	^ self applyPatch: (aJSONPathEdit planFor: self value) jsonPatch
]

{ #category : '*JSONC-JSONPath' }
JSONCDocument >> nodesMatching: aJSONPath [
	"Answer the places in the text that this JSONPath, or string, selects. They come in the order of the JSONPath, and a place can come twice.

	((JSONCDocument fromString: '{ports: [80, 443]}' language: JSONCLanguage json5) nodesMatching: '$.ports[?@ > 100]') first start >>> 14"

	tree root ifNil: [ ^ #(  ) ].
	^ aJSONPath asJSONPath nodesIn: self value collect: [ :match | self nodeAt: match jsoncPath ]
]

{ #category : '*JSONC-JSONPath' }
JSONCDocument >> removeMatching: aJSONPath [
	"Take away what this JSONPath, or string, selects, with the comments that belong to it. Nothing happens when it selects nothing."

	^ self applyEdit: (JSONPathEdit new remove: aJSONPath)
]

{ #category : '*JSONC-JSONPath' }
JSONCDocument >> replaceMatching: aJSONPath using: aBlock [
	"Put at each place what the block answers for its JSONPathNode, which has a value and a path."

	^ self applyEdit: (JSONPathEdit new replace: aJSONPath using: aBlock)
]

{ #category : '*JSONC-JSONPath' }
JSONCDocument >> replaceMatching: aJSONPath with: anObject [
	"Put this value at each place that the JSONPath, or string, selects."

	^ self applyEdit: (JSONPathEdit new replace: aJSONPath with: anObject)
]
