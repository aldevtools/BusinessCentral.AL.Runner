XmlReadNameChars => {
    id: "xml-read-name-chars",
    assumed: "XmlDocument.ReadFrom(Text, var Document) reports the column of a character that XML does not allow right after a name, and not the second column of the name, when a name of the document has more than one letter or more than one letter follows the character: `<`, a name of ASCII letters, U+0001 or U+FFFE, `/>` and `<`, name, blank, name, U+0001, `=\"1\"/>` with the result unused; `<`, name, U+0001, letters, `/>` with the result used or unused; with the result used the test is flagged when it reads the last error, because the Boolean is main's (al-builtins `xml/read.rs` `character_after_a_name`). The corpus tests corpus:\"LT Xml ReadFrom Errors\"/Text_Names and corpus:\"Xml Invalid Chars Read\"/ReadFrom_RawChar1_OtherPlaces pin the same documents with names of one letter, where the two columns are the same number; those run without this entry. Every other document and form keeps main's result.",
    tests: "No Microsoft test. al-runner issue 10171 reports the character in a name.",
    probe: "Corpus PR 3332 (\"LT Xml ReadFrom Errors\" ReadFrom_ElementName_Lengths_EveryForm, ReadFrom_ElementName_LettersAfter_EveryForm, ReadFrom_AttributeName_Lengths_EveryForm): names of 1, 2, 8 and 20 letters, each reports the column of the character. Measured on a local service tier.",
    awaiting: Awaiting {
        issues: &[10171],
        cases: &[
            r#"corpus-pr3332:"LT Xml ReadFrom Errors"/ReadFrom_ElementName_Lengths_EveryForm"#,
            r#"corpus-pr3332:"LT Xml ReadFrom Errors"/ReadFrom_ElementName_LettersAfter_EveryForm"#,
            r#"corpus-pr3332:"LT Xml ReadFrom Errors"/ReadFrom_AttributeName_Lengths_EveryForm"#,
        ],
        since: "2027-01-02",
    },
}
