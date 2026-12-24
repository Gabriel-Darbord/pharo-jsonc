Extension { #name : 'OrderedDictionary' }

{ #category : '*JSONC' }
OrderedDictionary >> jsoncWriteOn: aWriter [

	aWriter putObject: self
]
