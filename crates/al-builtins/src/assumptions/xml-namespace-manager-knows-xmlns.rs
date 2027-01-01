XmlNamespaceManagerKnowsXmlns => {
    id: "xml-namespace-manager-knows-xmlns",
    assumed: "LookupNamespace('xmlns') of an XmlNamespaceManager that never declared the prefix xmlns itself (al-builtins `xml/manager.rs` `declares_nothing`) answers true with the xmlns namespace. Measured for a manager never given a table; given the table of a new or loaded document, of an XmlNameTable variable, of another manager or its own, with and without lost declarations; after PushScope, PopScope, RemoveNamespace and declarations of other prefixes; copied by assignment; and an array element. After a declaration of xmlns the answer is as before. HasNamespace('xmlns') is not changed.",
    tests: "No Microsoft test found.",
    probe: "Corpus PR 3211 (open; \"LT UL Xmlns Prefix\", UlXmlnsPrefix.al) and corpus PR 2438 (merged, not pinned yet; ClearXmlNamespaceManager_BuiltInPrefixes_StayKnown), measured on a local service tier of the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[10605],
        cases: &[
            r#"corpus-pr2438:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_BuiltInPrefixes_StayKnown"#,
            r#"corpus-pr3211:"LT UL Xmlns Prefix"/XmlnsPrefix_AfterScopesAndRemovals_IsKnown"#,
            r#"corpus-pr3211:"LT UL Xmlns Prefix"/XmlnsPrefix_AfterNameTable_IsKnown"#,
            r#"corpus-pr3211:"LT UL Xmlns Prefix"/XmlnsPrefix_OtherCase_IsUnknown"#,
        ],
        since: "2027-01-01",
    },
}
