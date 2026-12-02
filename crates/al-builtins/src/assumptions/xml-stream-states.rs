XmlStreamStates => {
    id: "xml-stream-states",
    assumed: "XmlDocument.ReadFrom(InStream[, XmlReadOptions], Doc) of an InStream that was never opened (no CreateInStream, or assigned from one that was not; a cleared stream is not measured): the value forms answer false with 'Microsoft.Dynamics.Nav.Runtime.NavInStream variable not initialized.' (NotInitialized) as the last error, the statement forms raise it, and the document stays as it was (al-builtins `xml/read_stream_states.rs` `never_opened`). The statement form with XmlReadOptions raises as the form without options does for the two failures measured there: 'Root element is missing.' and 'Data at the root level is invalid. Line 1, position 1.' (`options_statement_raises`). Bytes without a byte order mark that are no UTF-8 text: with exactly the declaration `<?xml version=\"1.0\" encoding=\"iso-8859-1\"?>` at the start they read as ISO-8859-1; without a declaration, a byte E9 after ASCII text on line 1 fails with 'Invalid character in the given encoding. Line 1, position N.' (Xml:Xml) in GetLastErrorText, value forms only (`non_utf8`). Every other shape keeps main's result.",
    tests: "No Microsoft test. al-runner issue 10094 (SShadowS's own repro, corpus PR 1865) reads a never-opened InStream.",
    probe: "Corpus PR 1867 (tests/al-language/xml/xml/XmlReadFromStreamStates.al, XmlReadFromUntouchedInStream.al, XmlReadFromStreamEncodings.al), measured on BC 27.5, 28.5 and 29.0 with the same values.",
    awaiting: Awaiting {
        issues: &[10094, 10084],
        cases: &[
            r#"corpus-pr1867:"XML ReadUntouched Tests""#,
            r#"corpus-pr1867:"XML ReadFrom States""#,
            r#"corpus-pr1867:"XML ReadFrom Encodings""#,
        ],
        since: "2026-12-03",
    },
}
