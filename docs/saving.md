# Save a file

```smalltalk
file := FileSystem memory / 'settings.json'.
file writeStreamDo: [ :stream | stream nextPutAll: '{"tabSize": 2} // mine' ].

document := JSONCDocument fromFile: file.
document at: 'tabSize' put: 4.
document save.
file contents. "{""tabSize"": 4} // mine"
```

Without an edit, `save` writes nothing. Reading and writing a file gives the same bytes, also with a byte order mark or with several kinds of line ends.

## What a save does

1. It writes the new text to a temporary file in the same directory, with the permissions of the old file.
2. It reads the temporary file again. A full disk can cut a file without an error.
3. It checks that the file still holds the text that the document was read from.
4. It renames the temporary file over the old one. The operating system does this in one step.

So another program that reads the file sees the old text or the new one. When the image dies during the save, the old file is complete, and a file named `.settings.json.<unique>.tmp` can stay next to it. You can delete it.

This does not cover a computer that loses its power: Pharo cannot ask the system to write a file to the disk at once.

## What it refuses

A `JSONCFileError` says why, and the file stays as it was:

- Another program changed the file since the document was read. Read it again, and make the edit again.
- The file is a symbolic link, or has several hard links. A rename would cut the link. Give the name of the real file.
- The file or its directory cannot be written.

`saveTo: aFile` writes another file, over the one that is there. From then on, it is the file of the document. When it cannot be written, the document keeps the file it had.
