"
I am signaled when an object cannot be written in JSON. My path leads to it.

	[ JSONCWriter write: { 'when' -> Date today } asDictionary ]
		on: JSONCWriteError
		do: [ :error | error path ] ""#('when')""
"
Class {
	#name : 'JSONCWriteError',
	#superclass : 'JSONCPathError',
	#category : 'JSONC-Errors',
	#package : 'JSONC',
	#tag : 'Errors'
}
