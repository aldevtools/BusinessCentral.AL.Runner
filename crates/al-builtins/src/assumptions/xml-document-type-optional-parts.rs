XmlDocumentTypeOptionalParts => {
    id: "xml-document-type-optional-parts",
    assumed: "Of a document type made by XmlDocumentType.Create with one, two or three arguments: the public identifier, the system identifier and the internal subset are each absent or present, and '' is present. Create makes the ones it has an argument for. SetPublicId, SetSystemId and SetInternalSubset make theirs present; SetName keeps them. GetName answers the name. A getter of a present property answers true with its value. A getter of an absent one answers false where the result is used and leaves the variable, and raises as a statement. WriteTo (of the type, of its node, of a document that holds it), Format, Format with format number 9, Format of a Variant and StrSubstNo give one markup: `<!DOCTYPE n >` with nothing present; `PUBLIC \"p\" \"s\"` when the public identifier is present, with `\"\"` for an absent system identifier; `SYSTEM \"s\"` with only the system identifier; `[i]` for a present subset after them. Of a type made with any number of arguments: a quote in the public identifier raises the Argument error, and a quote in the system identifier alone is written as it is. Pinned and not flagged (LT P142 DocType Args, LT P83 DocType Setters, LT P83 DocType Errors): a getter called as a statement, and a write, of a type of one to three arguments that has all three present or is as Create left it (except, of three arguments with a part missing: a getter of an empty value, and a write where the public identifier is '' or where SetSystemId made the system identifier ''. The write of what Create made with a public identifier and '' as the system identifier is not flagged; no pinned test shows it, corpus PR 3272 measures it), the setters themselves, SetName('') answering false on three arguments, and every member, write and Format of a type made with four arguments without a quote in the system identifier alone.",
    tests: "Measured on a local BC of the 28 series.",
    probe: "Corpus PR 3237, tests/al-language/datatypes/xmldocumenttype/data-type/XmlDocumentTypeParts.al and XmlDocumentTypeFormat.al, and corpus PR 3272, which adds the empty system identifier of three arguments to XmlDocumentTypeParts.al.",
    awaiting: Awaiting {
        issues: &[12541],
        cases: &[
            r#"corpus-pr3237:"XDTP Parts""#,
            r#"corpus-pr3237:"XDTF Format""#,
            r#"corpus-pr3272:"XDTP Parts""#,
        ],
        since: "2027-01-01",
    },
}
