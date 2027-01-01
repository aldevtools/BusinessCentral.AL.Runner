XmlNamespaceManagerKnowsXmlns => {
    id: "xml-namespace-manager-knows-xmlns",
    assumed: "LookupNamespace('xmlns') of every XmlNamespaceManager (al-builtins `xml/manager.rs` `manager_lookup_namespace`) answers true with the xmlns namespace. No manager can have declared that prefix itself: AddNamespace of `xmlns`, with any namespace also the empty one, raises `Unexpected CLR exception thrown.: System.ArgumentException: Prefix \"xmlns\" is reserved for use by XML.` on BC, which neither asserterror nor a TryFunction catches; the runner raises the same (`reserved_prefix_xmlns`) and the test fails. main let such a test go on, a false pass. BC contains that error at none of these, and the test fails: a guarded (`if Codeunit.Run`, `Runner.Run()`) and a statement `Codeunit.Run`, a normal and an isolated event (the isolated one with and without a pending write), a page `OnOpenPage` (RunModal handler, TestPage), a page action (TestPage, modal handler), a report `OnPreReport` with a request page handler, and a page background task. A session `StartSession` started ends with it as with `Error` (function and statement form, with and without a Record): the function form answers true, the starting session has no last error, uncommitted rows are gone and a committed row stays (entry `failed-session-rolls-back`). Other boundaries are not measured and pass it on as they do every uncatchable error. The lookup is measured for a manager never given a table; given the table of a new or loaded document, of an XmlNameTable variable, of another manager or its own, with and without lost declarations; after PushScope, PopScope, RemoveNamespace and declarations of other prefixes; copied by assignment; an array element, and an element after another manager was assigned to it. HasNamespace('xmlns') is not changed.",
    tests: "No Microsoft test found.",
    probe: "Corpus PR 3232 (merged, not pinned yet;\"LT UL Xmlns Prefix\", UlXmlnsPrefix.al, an element after a manager was assigned to it), corpus PR 3211 (merged, not pinned yet; the same codeunit) and corpus PR 2438 (merged, not pinned yet; ClearXmlNamespaceManager_BuiltInPrefixes_StayKnown), measured on a local service tier of the 28 series, minor 5. A session that declares the prefix: corpus PR 3241 (open,\"LT UXS Xmlns Session Tests\", UlXmlnsPrefixSession.al, 8 tests: the function and the statement form of StartSession, with no Record and with one, each for an uncommitted row that is gone and for a committed row that stays), measured on the same tier. The error of AddNamespace and the boundaries that pass it on are from standalone apps on that tier (al-runner issue 10605); a test that meets the error there fails on BC, so those have no corpus case.",
    awaiting: Awaiting {
        issues: &[10605],
        cases: &[
            r#"corpus-pr2438:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_BuiltInPrefixes_StayKnown"#,
            r#"corpus-pr3211:"LT UL Xmlns Prefix"/XmlnsPrefix_AfterScopesAndRemovals_IsKnown"#,
            r#"corpus-pr3211:"LT UL Xmlns Prefix"/XmlnsPrefix_AfterNameTable_IsKnown"#,
            r#"corpus-pr3211:"LT UL Xmlns Prefix"/XmlnsPrefix_OtherCase_IsUnknown"#,
            r#"corpus-pr3232:"LT UL Xmlns Prefix"/XmlnsPrefix_ElementAfterAssignment_IsKnown"#,
            r#"corpus-pr3241:"LT UXS Xmlns Session Tests""#,
        ],
        since: "2027-01-01",
    },
}
