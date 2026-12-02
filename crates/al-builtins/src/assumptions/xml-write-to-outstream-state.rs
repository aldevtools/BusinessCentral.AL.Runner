XmlWriteToOutStreamState => {
    id: "xml-write-to-outstream-state",
    assumed: "WriteTo(OutStream) without XmlWriteOptions of a document or an element (also through an XmlNode) into a stream that WriteText wrote to, its position at the end of those bytes, writes after them without a byte order mark (al-builtins `xml/write_to.rs` `appends_to_written_stream`). When it raises for a character XML 1.0 does not allow in a text value (`xml-invalid-chars`), what it wrote before that text stays in the stream, with the byte order mark of a stream nothing was written to, and the stream's position stays where it was before the call, so a later shorter write does not make the stream longer (`write_to_outstream`); an XmlText and an XmlComment write nothing. Every other stream keeps main's byte order mark and position; a character in another place keeps main's result.",
    tests: "No Microsoft test. al-runner issue 10038 (an outside reporter's own repro) raises at WriteTo; the stream after the error is the probe's.",
    probe: "Corpus PR 1856 (\"LT Xml WriteTo Errors\" XmlWriteToErrors.al:690 State_OutStream_Length: 3 bytes, then 26 for an element and an XmlNode, 66 for a document, a later write of one character keeps 26 and 66; an XmlText 3, then 4; valid writes 40 and 80), measured on the supported majors at the time of the probe.",
    awaiting: Awaiting {
        issues: &[10038],
        cases: &[r#"corpus-pr1856:"LT Xml WriteTo Errors""#],
        since: "2026-12-02",
    },
}
