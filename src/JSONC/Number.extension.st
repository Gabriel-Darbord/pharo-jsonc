Extension { #name : 'Number' }

{ #category : '*JSONC' }
Number >> jsoncWriteOn: aWriter [

	aWriter putFloat: self asFloat
]
