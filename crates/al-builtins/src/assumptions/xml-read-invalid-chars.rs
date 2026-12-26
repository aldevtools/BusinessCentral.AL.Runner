XmlReadInvalidChars => {
    id: "xml-read-invalid-chars",
    assumed: "XmlDocument.ReadFrom of text that holds a character XML 1.0 does not allow (U+0001 to U+0008, U+000B, U+000C, U+000E to U+001F, U+FFFE, U+FFFF) in a text value, an attribute value, a comment, CDATA, the data of a processing instruction, or right before or after the root element raises code Xml:Xml with `The following exception was encountered when processing XML data: ''<c>', hexadecimal value 0x<HEX>, is an invalid character. Line <L>, position <P>.' at line <L> and position <P>.`, the character quoted as it is, line and position those of the character counted from 1 (al-builtins `xml/parse.rs` `fail_invalid_char`). The forms ReadFrom(Text), ReadFrom(Text, XmlReadOptions), ReadFrom(InStream) and ReadFrom(InStream, XmlReadOptions) read the same, the stream forms only for UTF-8 bytes without a byte order mark and without an XML declaration, read through an InStream of TextEncoding UTF8 from position 0 (al-builtins `xml/read.rs` `measured_raw_chars_stream`); the Boolean form returns false with that text and code as the last error; the target document keeps what it held. Every other shape keeps main's result: a stream with a byte order mark (UTF-8 or UTF-16), UTF-16 bytes, a stream that starts with an XML declaration, an InStream of another TextEncoding, an InStream read from another position, a character in a name (only U+0001 and U+FFFE right after an element name and U+0001 right after an attribute name raise, as pinned), a processing instruction target, a declaration or a document type, a comment with `--`, an XmlPort import.",
    tests: "No Microsoft test. al-runner issue 10038 (an outside reporter) reports the WriteTo side; the ReadFrom side is the probe's.",
    probe: "Corpus PR 1856 (\"LT Xml ReadFrom Errors\" XmlReadFromErrors.al:227-:470; \"LT Xml Invalid Chars\" ReadFrom_Text_Content, ReadFrom_Attribute_Value, ReadFrom_Text_Content_NamesTheCharacter), measured on the supported majors at the time of the probe.",
    awaiting: Awaiting {
        issues: &[10038],
        cases: &[r#"corpus-pr1856:"LT Xml ReadFrom Errors""#],
        since: "2026-12-02",
    },
}
