"
I am the superclass of every error this library signals. Catch me to catch them all:

	[ JSONCDocument fromString: '{' ] on: JSONCError do: [ :error | error messageText ]
"
Class {
	#name : 'JSONCError',
	#superclass : 'Error',
	#category : 'JSONC-Errors',
	#package : 'JSONC',
	#tag : 'Errors'
}
