Extension { #name : 'Integer' }

{ #category : '*JSONC' }
Integer >> jsoncWriteOn: aWriter [

	aWriter putInteger: self
]
