XmlNamespaceManagerKnowsXmlns => {
    id: "xml-namespace-manager-knows-xmlns",
    assumed: "LookupNamespace('xmlns') of an XmlNamespaceManager without a declaration, a removal or an open scope, that lost nothing by taking a table (al-builtins `xml/manager.rs` `declares_nothing`), answers true with the xmlns namespace. Measured for a manager given the table of a new document, before Clear and after it. A manager in any other state answers as before: false unless a declaration of that prefix is in force. HasNamespace('xmlns') is not changed.",
    tests: "No Microsoft test found.",
    probe: "Corpus PR 2438 (merged, not pinned yet; \"LT UL Clear Xml Ref\" ClearXmlNamespaceManager_BuiltInPrefixes_StayKnown, UlClearXmlRef.al), measured on a local service tier of the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[10605],
        cases: &[r#"corpus-pr2438:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_BuiltInPrefixes_StayKnown"#],
        since: "2027-01-01",
    },
}
