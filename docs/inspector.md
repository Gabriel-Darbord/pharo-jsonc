# See a document in the inspector

Inspect a `JSONCDocument`, or a `JSONCTree`:

```smalltalk
(JSONCDocument fromBrokenString: '{ "rulers": [80 120] }') inspect
```

The page "Text and tree" shows the text on the left, and the keys and values on the right. Select an entry on the right to see its place in the text.

When the text is broken, a list below names each problem. Select one to see where it is.

A text field of Pharo is slow with a very large text. So the page shows only a part of such a text: the one around the entry that you select.

The page is also a window of its own: `(JSONCTreePresenter on: document tree) open`.
