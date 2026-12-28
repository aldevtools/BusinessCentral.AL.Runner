XmlDeclarationLineBreak => {
    id: "xml-declaration-line-break",
    assumed: "An XmlDocument whose first child is a white space text (read by ReadFrom, or added by AL), written with its own declaration (one read with an encoding, also when moved from another read document by `SetDeclaration` or when AL changes or adds its encoding to another non-empty one, or one made by `XmlDeclaration.Create`): the indented form (WriteTo without XmlWriteOptions, or options with PreserveWhitespace true and then false) writes one line end after the declaration and then the text, whatever the text is (measured: LF, LF LF, CR LF, CR, a space, a tab, empty); the unindented form (PreserveWhitespace(true), or false on a new value) writes the declaration and then the text. The same for `WriteTo(Text)`, `WriteTo(OutStream)`, `XmlNode.WriteTo` and a document given in an XmlNodeList as content. Flagged: every such write except two kinds, the indented one of a single line end read after a read declaration with an encoding (pinned) and an unindented one of any other text (nothing added, as before). Kept as before and not flagged: no declaration or one without an encoding, moved or not (no added line end); a read declaration whose encoding AL set to '' (BC writes `encoding=\"\"` and the line end there, the runner does not); a document that holds a character XML 1.0 does not allow (one line end only for a single LF after a read declaration, as before).",
    tests: "No Microsoft test. An outside reporter's own repro writes a read document with XmlWriteOptions.",
    probe: "Corpus PR 3025, tests/al-language/datatypes/xmldocument/writeto/XmlDocumentWriteToLineBreak.Codeunit.al, codeunit \"LT Xml WriteTo Line Break\", measured on a local BC of the 28 series.",
    awaiting: Awaiting {
        issues: &[12359],
        cases: &[r#"corpus-pr3025:"LT Xml WriteTo Line Break""#],
        since: "2026-12-28",
    },
}
