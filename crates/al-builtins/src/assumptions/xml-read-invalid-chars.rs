XmlReadInvalidChars => {
    id: "xml-read-invalid-chars",
    assumed: "XmlDocument.ReadFrom of text that holds a character XML 1.0 does not allow (U+0001 to U+0008, U+000B, U+000C, U+000E to U+001F, U+FFFE, U+FFFF) in a text value, an attribute value, a comment, CDATA, the data of a processing instruction, or right before or after the root element raises code Xml:Xml with `The following exception was encountered when processing XML data: ''<c>', hexadecimal value 0x<HEX>, is an invalid character. Line <L>, position <P>.' at line <L> and position <P>.`, the character quoted as it is, line and position those of the character counted from 1 (al-builtins `xml/parse.rs` `fail_invalid_char`). The forms ReadFrom(Text), ReadFrom(Text, XmlReadOptions), and ReadFrom(InStream) and ReadFrom(InStream, XmlReadOptions) of a UTF-8 stream read the same (al-builtins `xml/read.rs` `stream_text`); the Boolean form returns false with that text and code as the last error; the target document keeps what it held. Every other shape keeps main's result: a UTF-16 stream, a character in a name, a processing instruction target, a declaration or a document type, a comment with `--`, an XmlPort import.",
    tests: "No Microsoft test. al-runner issue 10038 (an outside reporter) reports the WriteTo side; the ReadFrom side is the probe's.",
    probe: "Corpus PR 1856 (\"LT Xml ReadFrom Errors\" XmlReadFromErrors.al:227-:470; \"LT Xml Invalid Chars\" ReadFrom_Text_Content, ReadFrom_Attribute_Value, ReadFrom_Text_Content_NamesTheCharacter), measured on the supported majors at the time of the probe.",
    awaiting: Awaiting {
        issues: &[10038],
        cases: &[r#"corpus-pr1856:"LT Xml ReadFrom Errors""#],
        since: "2026-12-02",
    },
}
