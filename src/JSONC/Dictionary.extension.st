Extension { #name : 'Dictionary' }

{ #category : '*JSONC' }
Dictionary >> jsoncWriteOn: aWriter [

	aWriter putObject: self
]
