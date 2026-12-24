Extension { #name : 'Collection' }

{ #category : '*JSONC' }
Collection >> jsoncWriteOn: aWriter [

	aWriter putArray: self
]
