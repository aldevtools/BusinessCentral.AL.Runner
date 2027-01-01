XmlReadUnfinishedRootTag => {
    id: "xml-read-unfinished-root-tag",
    assumed: "The statement form of XmlDocument.ReadFrom(Text or InStream, Doc), its result not used, of a text that is `<` and a name of letters and nothing after it raises `The following exception was encountered when processing XML data: 'Data at the root level is invalid. Line 1, position 1.' at line 1 and position 1.` with the code Xml:Xml, as the text `<a>` does. The form whose result is used, the forms with XmlReadOptions and every other text that does not parse keep the earlier behavior.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2602 (open), testpage/open-modes/PageOpenModesR7DialogClasses.al, the *_AXmlE cells: the read stands in an OnNewRecord, whose error reaches the test with its text (the code there is the wrapped Xml:TargetInvocation).",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr2602:"P7 Tests""#],
        since: "2027-01-01",
    },
}
