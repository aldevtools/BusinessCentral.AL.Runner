ClearXmlNamespaceManager => {
    id: "clear-xml-namespace-manager",
    assumed: "Clear of an XmlNamespaceManager variable that is not and never was an array element (al-builtins `native/values.rs` `clear`) leaves that variable a never-used manager: no declaration, no open scope, a table of its own. Every other variable, List, Variant or NameTable variable that holds the old manager or its table keeps it. Measured for a local, a global, a var and a value parameter, one never used, one cleared twice, and for ClearAll of global managers. A manager that is or was an array element keeps the refusal: BC gives the elements of an array one manager and Clear of an element keeps it (al-runner issue 10605).",
    tests: "No Microsoft test found.",
    probe: "Corpus PR 2438 (merged, not pinned yet; \"LT UL Clear Xml Ref\" ClearXmlNamespaceManager_*, UlClearXmlRef.al) and corpus PR 3200 (open; the same codeunit, uses after Clear), measured on a local service tier of the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[10605],
        cases: &[
            r#"corpus-pr2438:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_AfterAddNamespace_PrefixIsGone"#,
            r#"corpus-pr2438:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_SecondVariableAssignedBefore_ClearOfOriginalLeavesCopy"#,
            r#"corpus-pr2438:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_PushedScope_PopScopeAfterClearRaisesNothingAndBringsNothingBack"#,
            r#"corpus-pr2438:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_PassedByVar_ClearInProcedureClearsCallersManager"#,
            r#"corpus-pr3200:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_UsedWithoutFill_ReadsAsNeverUsed"#,
            r#"corpus-pr3200:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_TableVariableAndCopy_KeepTheOldNames"#,
            r#"corpus-pr3200:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_DocumentTable_KeepsItsNames"#,
            r#"corpus-pr3200:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_CopiesAfterAndCollections"#,
            r#"corpus-pr3200:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_VarParameter_ClearAndFillReachesTheCaller"#,
            r#"corpus-pr3200:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_ClearAll_ClearsGlobalsNotALocalCopy"#,
            r#"corpus-pr3200:"LT UL Clear Xml Ref"/ClearXmlNamespaceManager_ScopesAndSelectAfterClear"#,
        ],
        since: "2027-01-01",
    },
}
