MissingObjectOneFrameCaller => {
    id: "missing-object-one-frame-caller",
    assumed: "The object the missing-object error names as the caller when one frame is between the [Test] method and the call (al-vm missing_object.rs `missing_object_caller` and `missing_object_trigger_caller`). A codeunit run in OnOpenPage or a page action's OnAction, in OnPreReport or in OnPreXmlPort names that page, report or XmlPort itself. A codeunit run in a MessageHandler or in a subscriber of an event the test codeunit publishes names the test codeunit, and so does a table that a helper codeunit or a local procedure asks for (RecordRef.Open, FilterPageBuilder.AddTable). Another trigger, another handler, and another object kind in these routines: a read of the text refuses. Pinned, not assumed: the runs by id from a helper and a local procedure (corpus:\"MOC Missing Caller Tests\"/Helper_All, corpus:\"MOC Missing Caller Tests\"/Local_Codeunit).",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2875 (aldevtools/BusinessCentral.AL.Language.Tests, open), corpus:\"MOC Missing Caller Tests\": Helper_RecordRefOpen, Helper_FilterPageBuilderAddTable, Local_RecordRefOpen, PageTrigger_Codeunit, PageAction_Codeunit, ReportTrigger_Codeunit, XmlPortTrigger_Codeunit, Handler_Codeunit and OwnSubscriber_Codeunit. All pass on a local Business Central of the major 28 under runner 130450.",
    awaiting: Awaiting {
        issues: &[9715],
        cases: &[r#"corpus-pr2875:"MOC Missing Caller Tests"/Helper_RecordRefOpen"#, r#"corpus-pr2875:"MOC Missing Caller Tests"/Helper_FilterPageBuilderAddTable"#, r#"corpus-pr2875:"MOC Missing Caller Tests"/Local_RecordRefOpen"#, r#"corpus-pr2875:"MOC Missing Caller Tests"/PageTrigger_Codeunit"#, r#"corpus-pr2875:"MOC Missing Caller Tests"/PageAction_Codeunit"#, r#"corpus-pr2875:"MOC Missing Caller Tests"/ReportTrigger_Codeunit"#, r#"corpus-pr2875:"MOC Missing Caller Tests"/XmlPortTrigger_Codeunit"#, r#"corpus-pr2875:"MOC Missing Caller Tests"/Handler_Codeunit"#, r#"corpus-pr2875:"MOC Missing Caller Tests"/OwnSubscriber_Codeunit"#],
        since: "2026-12-26",
    },
}
