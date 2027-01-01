XmlDocumentTypeOptionalParts => {
    id: "xml-document-type-optional-parts",
    assumed: "Of a document type made by XmlDocumentType.Create with one, two or three arguments: the public identifier, the system identifier and the internal subset are each absent or present, and '' is present. Create makes the ones it has an argument for. SetPublicId, SetSystemId and SetInternalSubset make theirs present; SetName keeps them. GetName answers the name. A getter of a present property answers true with its value. A getter of an absent one answers false where the result is used and leaves the variable, and raises as a statement. WriteTo writes `<!DOCTYPE n >` with nothing present, `PUBLIC \"p\" \"\"` with only the public identifier, `SYSTEM \"s\"` with only the system identifier, `PUBLIC \"p\" \"s\"` with both, ` [i]` with only the subset, and `PUBLIC \"p\" \"s\"[i]` with all three; an empty public identifier from Create is written `\"\"`. A subset with exactly one identifier is not written: the run is refused. A type made with four arguments is not part of this entry. Pinned already and not flagged (LT P142 DocType Args): a getter called as a statement on an unchanged type of one to three arguments (except an empty value of three arguments), the markup of Create with two arguments, and SetName('') answering false on three arguments.",
    tests: "Measured on a local BC of the 28 series, 20 cells.",
    probe: "Corpus PR 3237 (open), tests/al-language/datatypes/xmldocumenttype/data-type/XmlDocumentTypeParts.al.",
    awaiting: Awaiting {
        issues: &[12541],
        cases: &[r#"corpus-pr3237:"XDTP Parts""#],
        since: "2027-01-01",
    },
}
