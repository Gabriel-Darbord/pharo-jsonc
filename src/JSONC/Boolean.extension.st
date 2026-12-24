Extension { #name : 'Boolean' }

{ #category : '*JSONC' }
Boolean >> jsoncWriteOn: aWriter [

	aWriter putBoolean: self
]
