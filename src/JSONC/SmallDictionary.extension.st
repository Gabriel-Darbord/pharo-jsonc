Extension { #name : 'SmallDictionary' }

{ #category : '*JSONC' }
SmallDictionary >> jsoncWriteOn: aWriter [

	aWriter putObject: self
]
