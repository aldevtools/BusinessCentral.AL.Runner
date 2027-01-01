XmlReadUnfinishedRootTag => {
    id: "xml-read-unfinished-root-tag",
    assumed: "The statement form of XmlDocument.ReadFrom(Text, Doc), ReadFrom(Text, XmlReadOptions, Doc) and ReadFrom(InStream, Doc), its result not used, of a text that is `<` and a name of ASCII letters and nothing after it raises with the code Xml:Xml: for one or two letters `... 'Data at the root level is invalid. Line 1, position 1.' at line 1 and position 1.`, for four or more `... 'Unexpected end of file while parsing Name has occurred. Line 1, position N.' at line 1 and position N.`, N the number of letters plus 2. Three letters, the form whose result is used, ReadFrom(InStream, XmlReadOptions, Doc) and every other text that does not parse keep the earlier behavior.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2602 (open), testpage/open-modes/PageOpenModesR7DialogClasses.al, the *_AXmlE cells: the read stands in an OnNewRecord, whose error reaches the test with its text (the code there is the wrapped Xml:TargetInvocation). The forms and names: local BC run for runner PR 10778, cells Xml_Text, Xml_Options and Xml_Stream.",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr2602:"P7 Tests""#],
        since: "2027-01-01",
    },
}
