XmlReadInvalidChars => {
    id: "xml-read-invalid-chars",
    assumed: "XmlDocument.ReadFrom of text that holds one of these characters XML 1.0 does not allow raises code Xml:Xml with the text, line and position that the pinned characters give in the same place. In a comment, CDATA and the data of a processing instruction: U+0002 to U+0008, U+000C, U+000E to U+001F and U+FFFF (U+0001, U+000B and U+FFFE are pinned). Right before or after the root element: every such character but U+0001. In a text and in an attribute value every character is pinned. The reads are those that raise for the pinned characters (al-builtins `xml/parse.rs` `RawChars`, `xml/read.rs` `measured_raw_chars_stream`); every other shape keeps main's result, a character after a name in a form that no cell ran among them.",
    tests: "No Microsoft test.",
    probe: "No probe is open yet. Cells to add to corpus:\"LT Xml ReadFrom Errors\": U+0002, U+001F and U+FFFF in a comment, CDATA and a processing instruction; U+0002, U+000B, U+001F, U+FFFE and U+FFFF before and after the root.",
    awaiting: Awaiting {
        issues: &[10171],
        cases: &["no-open-probe:XmlReadForbiddenCharacterPlaces"],
        since: "2026-12-26",
    },
}
