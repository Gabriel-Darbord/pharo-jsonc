"
I say why a document was not saved. The file is then as it was before.

	document file writeStreamDo: [ :stream | stream nextPutAll: '{}' ].
	[ document save ] on: JSONCFileError do: [ :error | error messageText ]. ""'settings.json changed after it was read'""
"
Class {
	#name : 'JSONCFileError',
	#superclass : 'JSONCError',
	#category : 'JSONC-Errors',
	#package : 'JSONC',
	#tag : 'Errors'
}
