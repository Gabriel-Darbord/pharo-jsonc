"
I am a value in a JSONCDraft. My subclasses are a value that stays as it is in the text, one that is new, and an array or an object that was opened to change its entries.
"
Class {
	#name : 'JSONCDraftValue',
	#superclass : 'Object',
	#category : 'JSONC-Editing',
	#package : 'JSONC',
	#tag : 'Editing'
}

{ #category : 'rendering' }
JSONCDraftValue >> addEditsTo: aRenderer [
	"I am still at my place in the text. Add what changed inside me."

	
]

{ #category : 'testing' }
JSONCDraftValue >> isArray [

	^ false
]

{ #category : 'testing' }
JSONCDraftValue >> isObject [

	^ false
]

{ #category : 'accessing' }
JSONCDraftValue >> node [
	"The node I was in the text, or nil when I am new."

	^ nil
]

{ #category : 'converting' }
JSONCDraftValue >> opened [
	"Answer an array or an object whose entries can change."

	^ self subclassResponsibility
]

{ #category : 'rendering' }
JSONCDraftValue >> textBy: aRenderer style: aStyle indentation: aString [
	"Answer my text for another place, whose line starts with this indentation."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
JSONCDraftValue >> value [
	"Answer what I hold now, as plain Pharo objects."

	^ self subclassResponsibility
]
