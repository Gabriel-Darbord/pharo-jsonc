Extension { #name : 'JSONCDocument' }

{ #category : '*JSONC-Inspector' }
JSONCDocument >> inspectionTextAndTree: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Text and tree'>
	^ tree inspectionTextAndTree: aBuilder
]
