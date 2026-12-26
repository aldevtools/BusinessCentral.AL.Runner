ErrorInfoInternalText => {
    id: "errorinfo-internal-text",
    assumed: "An ErrorInfo with ErrorType Internal shows its correlation id without braces in these shapes and histories that a probe measured and no pinned test covers. A DetailedMessage without a Message and no other property set, raised or collected. One whose DetailedMessage, DataClassification or Verbosity was set to another value after it was collected, its Message unchanged: collected again it keeps its Message and id, raised not collectible it gets a new id. One whose ErrorType was set to Client after it was collected and then back to Internal, its Message unchanged, whatever was done with it as a Client error: the same. A raise that is not collectible with no scope open, with a Message and exactly one of Title, ControlName, TableId, FieldNo, PageNo, RecordId, SystemId, CustomDimensions (set or only read) or one action set, or with DataClassification SystemMetadata and a Message and a DetailedMessage, neither of them, or a Message and Verbosity Verbose: the raised text is pinned (corpus:\"LT EIP Internal Props\", the *_RaisedText tests), the Message of GetLastErrorObject keeps main's answer, the raised text, and the raise does not know which one is read. Also marked, with main's answer, the id in braces (TestField: the ErrorInfo's own Message): a step that is not measured and follows a measured collection, of the same ErrorInfo after another change, or while the scope holds an Internal error. Every other Internal shape keeps main's answer without a mark.",
    tests: "No Microsoft test. Outside reports al-runner issue 9409 (the reporter's BC on Windows: no braces) and issue 9741 (SystemMetadata gives the bare id). Corpus PR 1666, corpus PR 1674 and corpus PR 1724 are pinned; what they cover runs without this entry. Corpus PR 2878 (open): 12 new tests, green on a local BC container.",
    probe: "Corpus PR 2878: a DetailedMessage without a Message (NoProperty_DetailedMessageWithoutMessage_*), one changed after it was collected or collected by TestField (CollectedThenChanged_*), GetLastErrorObject for every property set (PropertySets_EveryPath_LastErrorObject), other errors in the scope (HeldErrors_*). It shows that the answers in braces are wrong too; serving that is the next step, after its pin. Still to be written: one collected as an Internal error, collected, raised or given to TestField as a Client error, and Internal again.",
    awaiting: Awaiting {
        issues: &[9409, 9741],
        cases: &[
            r#"corpus-pr2878:"LT EIP Internal Props"/NoProperty_DetailedMessageWithoutMessage_EveryPath"#,
            r#"corpus-pr2878:"LT EIP Internal Props"/HeldErrors_NoProperty_BareId"#,
            r#"corpus-pr2878:"LT EIP Internal Props"/CollectedThenChanged_KeepsId"#,
            r#"corpus-pr2878:"LT EIP Last Error Object"/NoProperty_DetailedMessageWithoutMessage_LastErrorObject"#,
            r#"corpus-pr2878:"LT EIP Last Error Object"/PropertySets_EveryPath_LastErrorObject"#,
            r#"corpus-pr2878:"LT EIP Last Error Object"/HeldErrors_NoProperty_LastErrorObject"#,
            r#"corpus-pr2878:"LT EIP Last Error Object"/CollectedThenChanged_LastErrorObject"#,
        ],
        since: "2026-12-26",
    },
}
