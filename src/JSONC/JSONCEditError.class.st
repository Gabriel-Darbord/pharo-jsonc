"
I am signaled when a change cannot be made: there is nothing at my path, or something is in the way. The document stays as it was.

	[ (JSONCDocument fromString: '{}') remove: #( 'a' ) ]
		on: JSONCEditError
		do: [ :error | error messageText ] ""'Expected a value at /a'""
"
Class {
	#name : 'JSONCEditError',
	#superclass : 'JSONCPathError',
	#category : 'JSONC-Errors',
	#package : 'JSONC',
	#tag : 'Errors'
}
