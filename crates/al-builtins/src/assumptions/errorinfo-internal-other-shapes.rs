ErrorInfoInternalOtherShapes => {
    id: "errorinfo-internal-other-shapes",
    assumed: "An ErrorInfo with ErrorType Internal shows the generic text and its correlation id without braces, whatever else is set on it, wherever `Error` raises or collects it, `TestField` collects it or the end of a collecting procedure raises it. Raised: a backslash before the id, a new id on every raise, code Dialog, the personal data removed text for GetLastErrorText(true). Collected: CR LF before the id; one that was collected before gets the same Message and id again, also where its Message or another property was changed since; one that was a Client error when it was collected gets a new id. End of a collecting procedure that holds only it: the collected id after a backslash, and the not-classified text for GetLastErrorText(true). GetLastErrorObject has the form with CR LF in both cases. Pinned, and not marked: the shapes and histories of al-builtins `errorinfo.rs` `pinned_state` with the scopes `raise_internal` and `testfield_collect_internal` name (no property, or one other DataClassification or Verbosity). Marked: every other property set, a DetailedMessage without a Message, one that differs from what was collected, was a Client error when it was collected or was collected by TestField before, two errors or an Internal one in the scope, more nested scopes, a raise in an empty scope, and a collectible one raised with no scope open. A TestRunner's OnAfterTestRun that reads the failure text of a test that did not catch such an error keeps main's text, with braces (not measured).",
    tests: "No Microsoft test. Corpus PR 2878 (open): codeunit 77480 \"LT EIP Internal Props\" and codeunit 95312 \"LT EIP Last Error Object\", 12 new tests, green on a local BC container. The pinned shapes are from corpus PR 1666, corpus PR 1674 and corpus PR 1724.",
    probe: "Corpus PR 2878: 14 properties alone, every pair and all of them on each path (PropertySets_*), other errors in the scope and nested scopes (HeldErrors_*), one changed after it was collected or collected by TestField (CollectedThenChanged_*), one collected as a Client error (CollectedAsClient_ThenInternal_NewId), a collectible one with no scope open (NoScope_Collectible_BareId), a DetailedMessage without a Message (NoProperty_DetailedMessageWithoutMessage_*), and GetLastErrorObject for all of them (codeunit 95312).",
    awaiting: Awaiting {
        issues: &[9409, 9741],
        cases: &[
            r#"corpus-pr2878:"LT EIP Internal Props"/NoProperty_DetailedMessageWithoutMessage_EveryPath"#,
            r#"corpus-pr2878:"LT EIP Internal Props"/PropertySets_Raised_BareId"#,
            r#"corpus-pr2878:"LT EIP Internal Props"/PropertySets_Collected_BareId"#,
            r#"corpus-pr2878:"LT EIP Internal Props"/PropertySets_EndOfScope_BareId"#,
            r#"corpus-pr2878:"LT EIP Internal Props"/HeldErrors_NoProperty_BareId"#,
            r#"corpus-pr2878:"LT EIP Internal Props"/NoScope_Collectible_BareId"#,
            r#"corpus-pr2878:"LT EIP Internal Props"/CollectedThenChanged_KeepsId"#,
            r#"corpus-pr2878:"LT EIP Internal Props"/CollectedAsClient_ThenInternal_NewId"#,
            r#"corpus-pr2878:"LT EIP Last Error Object"/NoProperty_DetailedMessageWithoutMessage_LastErrorObject"#,
            r#"corpus-pr2878:"LT EIP Last Error Object"/PropertySets_EveryPath_LastErrorObject"#,
            r#"corpus-pr2878:"LT EIP Last Error Object"/HeldErrors_NoProperty_LastErrorObject"#,
            r#"corpus-pr2878:"LT EIP Last Error Object"/CollectedThenChanged_LastErrorObject"#,
        ],
        since: "2026-12-26",
    },
}
