XmlReadDeclaration => {
    id: "xml-read-declaration",
    assumed: "XmlDocument.ReadFrom, all four overloads, reads an XML declaration at the start of the text only when its attributes are `version`, then `encoding`, then `standalone`, only `version` required, each at most once, a blank before each. `version` is exactly `1.0` and `standalone` exactly `yes` or `no`. Otherwise the Boolean form returns false, the target keeps what it held and the last error is code Xml:Xml, `The following exception was encountered when processing XML data: '<what> Line <L>, position <P>.' at line <L> and position <P>.`; the statement form raises it. <what> is `Syntax for an XML declaration is invalid.` at: the name of an attribute that is unknown, repeated or out of order; the `?>` of a declaration without attributes; the opening quote of a standalone value that is not yes or no; the first character of a version or standalone value that holds `&` or `<`. An attribute name directly after a value gives `'<name>' is an unexpected token. The expected token is '?>'.` at the name. Any other version gives `Version number '<v>' is invalid.` at the value, also in the statement form of ReadFrom(InStream, XmlReadOptions). ReadFrom(InStream) also refuses an empty encoding with `System does not support '' encoding.` at the value. Code: al-builtins `xml/declaration.rs`, `xml/parse.rs` `declaration`, `xml/read.rs`. Every other shape keeps main's result: an InStream whose declaration names an encoding that is not its bytes' own (utf-8 for bytes, utf-16 for UTF-16 bytes) from that attribute on, a Text with any encoding name, a missing `=` or quote, an XmlPort import.",
    tests: "No Microsoft test. al-runner issue 12872, an outside reporter's repro (11 declarations on a BC of the 28 series, Linux).",
    probe: "A standalone app on a local BC of the 28 series, minor 5: 61 declarations, each through the four ReadFrom overloads, Boolean and statement form, and nine written and read back. Not in the corpus; cells handed to a corpus probe writer.",
    awaiting: Awaiting {
        issues: &[12872],
        cases: &[],
        since: "2027-01-01",
    },
}
