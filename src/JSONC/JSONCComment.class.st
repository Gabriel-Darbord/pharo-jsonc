"
I am the place of a comment, from its first slash to its last character. The line end after a comment that starts with // is not part of me.

	document := JSONCDocument fromString: '[1] // one'.
	document comments first start. ""5""
"
Class {
	#name : 'JSONCComment',
	#superclass : 'JSONCPlace',
	#category : 'JSONC-Tree',
	#package : 'JSONC',
	#tag : 'Tree'
}
