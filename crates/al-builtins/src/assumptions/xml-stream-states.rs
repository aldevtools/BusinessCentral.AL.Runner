XmlStreamStates => {
    id: "xml-stream-states",
    assumed: "XmlDocument.ReadFrom(InStream[, XmlReadOptions], Doc) of an InStream that was never opened (no CreateInStream, or assigned from one that was not; a cleared stream is not measured): the value forms answer false with 'Microsoft.Dynamics.Nav.Runtime.NavInStream variable not initialized.' (NotInitialized) as the last error, the statement forms raise it, and the document stays as it was (al-builtins `xml/read_stream_states.rs` `never_opened`). The statement form with XmlReadOptions raises as the form without options does for the two failures measured there: 'Root element is missing.' and 'Data at the root level is invalid. Line 1, position 1.' (`options_statement_raises`). Bytes without a byte order mark that are no UTF-8 text: with exactly the declaration `<?xml version=\"1.0\" encoding=\"iso-8859-1\"?>` at the start they read as ISO-8859-1; without a declaration, a byte E9 after ASCII text on line 1 fails with 'Invalid character in the given encoding. Line 1, position N.' (Xml:Xml) in GetLastErrorText, value forms only (`non_utf8`). WriteTo(OutStream) without XmlWriteOptions of an XmlElement, XmlText, XmlComment, XmlCData, XmlProcessingInstruction or XmlAttribute (also through an XmlNode), or of an XmlDocument whose only child is one element and that has no declaration or exactly XmlDeclaration.Create('1.0', 'utf-8' or 'iso-8859-1', '') (`write_to_position.rs` `measured_receiver`): the bytes go to the stream's position, over what is there, in UTF-8 whatever the OutStream's encoding, ISO-8859-1 for that declaration; the UTF-8 byte order mark comes first only at position 0, never for an XmlAttribute or the ISO-8859-1 document; the position stays, except that an XmlAttribute moves it past its bytes and a document with its own declaration past the mark, the declaration and its CR LF (`write_at_position`). When the character U+0001 stops that WriteTo into an empty OutStream made without an encoding (`kept_before_value`), it keeps the bytes up to the start of the value that holds it, the mark first: the value of a text, CDATA, comment or processing instruction inside an element or written on its own, or of the first attribute of an element where neither has a namespace or prefix; an XmlAttribute keeps nothing; the position stays, then the Argument error is raised. Every other shape keeps main's result.",
    tests: "No Microsoft test. al-runner issue 10094 (SShadowS's own repro, corpus PR 1865) reads a never-opened InStream.",
    probe: "Corpus PR 1867 (tests/al-language/xml/xml/XmlReadFromStreamStates.al, XmlReadFromUntouchedInStream.al, XmlReadFromStreamEncodings.al, XmlWriteToStreamWriters.al), measured on BC 27.5, 28.5 and 29.0 with the same values.",
    awaiting: Awaiting {
        issues: &[10094, 10084],
        cases: &[
            r#"corpus-pr1867:"XML ReadUntouched Tests""#,
            r#"corpus-pr1867:"XML ReadFrom States""#,
            r#"corpus-pr1867:"XML ReadFrom Encodings""#,
            r#"corpus-pr1867:"XML WriteTo Error Stream""#,
            r#"corpus-pr1867:"XML WriteTo Written Stream""#,
            r#"corpus-pr1867:"XML WriteTo Encodings""#,
        ],
        since: "2026-12-03",
    },
}
