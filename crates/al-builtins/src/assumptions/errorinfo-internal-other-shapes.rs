ErrorInfoInternalOtherShapes => {
    id: "errorinfo-internal-other-shapes",
    assumed: "An `Error(ErrorInfo)` with ErrorType Internal shows its correlation id without braces, in the forms the pinned shapes have (corpus:\"LT EIP Internal Props\", corpus:\"LT EIP Last Error Object\"), also for: (1) a DetailedMessage without a Message and every other property as a fresh ErrorInfo has it, on every path the pinned shapes have (raised, collected, collected again, raised again, TestField, end of a collecting procedure, GetLastErrorObject); (2) raised while not collectible and with no collecting scope open, whether it was collected before or not, with exactly one of Title, ControlName, TableId, FieldNo, PageNo, RecordId, SystemId, CustomDimensions (set or only read) or one action set (any value), a Message and no DetailedMessage; or with DataClassification SystemMetadata and a Message and a DetailedMessage, or neither, or Verbosity Verbose and a Message. For (2) the text of GetLastErrorText(), GetLastErrorText(false) and the failure text, the personal data removed text of GetLastErrorText(true) and a GetLastErrorObject whose Message has CR LF before the id, whoever catches the error: asserterror, a [TryFunction] or Codeunit.Run. Pinned of (2) is only the text after asserterror of one never collected. The collected Message and the scope-end text of (2) keep main's answer, and so does SystemMetadata without a Message that is raised after it was collected (the probe measures it, a known gap).",
    tests: "No Microsoft test. Corpus PR @PR@ (open): codeunit 77480 \"LT EIP Internal Props\" and codeunit 95312 \"LT EIP Last Error Object\", 6 new tests, green on a local BC container. The pinned shapes are from corpus PR 1666, corpus PR 1674 and corpus PR 1724.",
    probe: "Corpus PR @PR@: NoProperty_DetailedMessageWithoutMessage_EveryPath and NoProperty_DetailedMessageWithoutMessage_LastErrorObject for (1); OtherProperties_OtherRaisePaths_RaisedText and OtherProperties_RaisePaths_LastErrorObject for (2), one value of each property: [TryFunction], Codeunit.Run, collected once and then raised not collectible with the collected Message and with another one, and GetLastErrorObject after each. SystemMetadata_NoMessage_CollectedThenRaised_RaisedText and SystemMetadata_NoMessage_CollectedThenRaised_LastErrorObject hold the known gap.",
    awaiting: Awaiting {
        issues: &[9409, 9741],
        cases: &[
            r#"corpus-pr@PR@:"LT EIP Internal Props"/NoProperty_DetailedMessageWithoutMessage_EveryPath"#,
            r#"corpus-pr@PR@:"LT EIP Internal Props"/OtherProperties_OtherRaisePaths_RaisedText"#,
            r#"corpus-pr@PR@:"LT EIP Last Error Object"/NoProperty_DetailedMessageWithoutMessage_LastErrorObject"#,
            r#"corpus-pr@PR@:"LT EIP Last Error Object"/OtherProperties_RaisePaths_LastErrorObject"#,
        ],
        since: "2026-12-26",
    },
}
