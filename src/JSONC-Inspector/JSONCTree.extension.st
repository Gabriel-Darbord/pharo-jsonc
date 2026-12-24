Extension { #name : 'JSONCTree' }

{ #category : '*JSONC-Inspector' }
JSONCTree >> inspectionTextAndTree: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Text and tree'>
	^ aBuilder instantiate: JSONCTreePresenter on: self
]
