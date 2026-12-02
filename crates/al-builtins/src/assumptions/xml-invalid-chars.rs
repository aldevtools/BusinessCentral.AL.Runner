XmlInvalidChars => {
    id: "xml-invalid-chars",
    assumed: "Characters XML 1.0 does not allow (U+0001 to U+0008, U+000B, U+000C, U+000E to U+001F, U+FFFE, U+FFFF) are taken when the nodes are made: XmlElement.Create, XmlText, XmlAttribute, XmlCData, XmlComment and XmlProcessingInstruction Create, SetAttribute and Add. They raise `Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException' was thrown.` with code Argument when the tree is written: WriteTo(Text) and WriteTo(OutStream) without options of a document, an element, an XmlNode that holds one, or an XmlText (`xml/write.rs` `check_xml_chars`). Flagged: every such WriteTo except a document of one element and one text for U+0001 and U+000B (pinned). XmlDocument.ReadFrom(Text) of text or an attribute value that holds such a character raises code Xml:Xml, `The following exception was encountered when processing XML data: ...is an invalid character.` naming the character in hexadecimal (`xml/parse.rs` `decode`); the line and position at the end of that text are the parser's and not asserted by the probe. Every other shape keeps main's result or refuses: an attribute, CDATA, comment, processing instruction or document type written on its own, WriteTo with XmlWriteOptions, InnerXml, ReadFrom of a stream (refused), half of a surrogate pair in any Text (Create refuses, as on main), ReadFrom of a text with half of a pair (refused), a comment, CDATA or processing instruction read from text, and a name with such a character.",
    tests: "No Microsoft test. al-runner issue 10038 (an outside reporter's own repro): XmlElement.Create('r', '', 'a' + U+0001 + 'b') then WriteTo raises the NavNCLArgumentException text.",
    probe: "Corpus PR 1856 (\"LT Xml Invalid Chars\", every test but Nul_Is_Not_Held_By_Text), measured on the supported majors at the time of the probe.",
    awaiting: Awaiting {
        issues: &[10038],
        cases: &[r#"corpus-pr1856:"LT Xml Invalid Chars""#],
        since: "2026-12-02",
    },
}
