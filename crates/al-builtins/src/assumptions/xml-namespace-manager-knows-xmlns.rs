XmlNamespaceManagerKnowsXmlns => {
    id: "xml-namespace-manager-knows-xmlns",
    assumed: "LookupNamespace('xmlns') of every XmlNamespaceManager (al-builtins `xml/manager.rs` `manager_lookup_namespace`) answers true with the xmlns namespace. No manager can have declared that prefix itself: AddNamespace of `xmlns`, with any namespace also the empty one, raises `Unexpected CLR exception thrown.: System.ArgumentException: Prefix \"xmlns\" is reserved for use by XML.` on BC, which neither asserterror nor a TryFunction catches; the runner raises the same (`reserved_prefix_xmlns`) and the test fails. main let such a test go on, a false pass. Codeunit.Run and other boundaries around that error are not measured and pass it on as they do every uncatchable error. Measured for a manager never given a table; given the table of a new or loaded document, of an XmlNameTable variable, of another manager or its own, with and without lost declarations; after PushScope, PopScope, RemoveNamespace and declarations of other prefixes; copied by assignment; an array element, and an element after another manager was assigned to it. HasNamespace('xmlns') is not changed.",
    tests: "No Microsoft test found.",
    probe: "Corpus PR 3232 (open; \"LT UL Xmlns Prefix\", UlXmlnsPrefix.al, an element after a manager was assigned to it), corpus PR 3211 (merged, not pinned yet; the same codeunit) and corpus PR 2438 (merged, not pinned yet; ClearXmlNamespaceManager_BuiltInPrefixes_StayKnown), measured on a local service tier of the 28 series, minor 5. The error of AddNamespace is from a standalone app on the same tier (al-runner issue 10605); an uncatchable error has no corpus case.",
    awaiting: Awaiting {
        issues: &[10605],
        cases: &[
            r#"corpus-pr2438:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_BuiltInPrefixes_StayKnown"#,
            r#"corpus-pr3211:"LT UL Xmlns Prefix"/XmlnsPrefix_AfterScopesAndRemovals_IsKnown"#,
            r#"corpus-pr3211:"LT UL Xmlns Prefix"/XmlnsPrefix_AfterNameTable_IsKnown"#,
            r#"corpus-pr3211:"LT UL Xmlns Prefix"/XmlnsPrefix_OtherCase_IsUnknown"#,
            r#"corpus-pr3232:"LT UL Xmlns Prefix"/XmlnsPrefix_ElementAfterAssignment_IsKnown"#,
        ],
        since: "2027-01-01",
    },
}
