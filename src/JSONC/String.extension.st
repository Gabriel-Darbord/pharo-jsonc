Extension { #name : 'String' }

{ #category : '*JSONC' }
String >> jsoncWriteOn: aWriter [

	aWriter putString: self
]
