XmlWriteToOutStreamState => {
    id: "xml-write-to-outstream-state",
    assumed: "WriteTo(OutStream) without XmlWriteOptions into the stream corpus PR 1856 measured: CreateOutStream without a TextEncoding on an empty Blob, then one WriteText of 3 bytes through it and nothing else, its position at the end of those bytes (al-builtins `xml/write_to.rs` `measured_written_stream`). Into that stream a document or an element (also through an XmlNode) writes after the 3 bytes without a byte order mark. When the write raises for a character XML 1.0 does not allow in a text value (`xml-invalid-chars`), a document or an element leaves in the stream what it wrote before that text, after the 3 bytes and without a byte order mark, and the stream's position stays at 3, so a later shorter write does not make the stream longer; an XmlText writes nothing (`write_to_outstream`, `state_measured_kind`). Every other stream keeps main's bytes and position: a stream nothing was written to, another TextEncoding, other bytes or other writers before (another WriteText, a WriteTo, a Write), an XmlComment; when the write raises there, it first writes what main wrote.",
    tests: "No Microsoft test. al-runner issue 10038 (an outside reporter's own repro) raises at WriteTo; the stream after the error is the probe's.",
    probe: "Corpus PR 1856 (\"LT Xml WriteTo Errors\" XmlWriteToErrors.al:690 State_OutStream_Length: 3 bytes, then 26 for an element and an XmlNode, 66 for a document, a later write of one character keeps 26 and 66; an XmlText 3, then 4; valid writes 40 and 80), measured on the supported majors at the time of the probe.",
    awaiting: Awaiting {
        issues: &[10038],
        cases: &[r#"corpus-pr1856:"LT Xml WriteTo Errors""#],
        since: "2026-12-02",
    },
}
