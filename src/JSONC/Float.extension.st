Extension { #name : 'Float' }

{ #category : '*JSONC' }
Float >> jsoncWriteOn: aWriter [

	aWriter putFloat: self
]
