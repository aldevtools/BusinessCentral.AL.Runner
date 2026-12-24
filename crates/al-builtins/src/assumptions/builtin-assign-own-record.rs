BuiltinAssignOwnRecord => {
    id: "builtin-assign-own-record",
    assumed: "A builtin method written as an assignment does what the call does when the target or the value is the object's implicit record, or in a page extension: `Rec.Get := v` and `Rec.FindSet := v` in table and page code and in OnRun of a codeunit with TableNo, `xRec.Get := v` in table and page code, `Cu.Run := Rec` in page code, `CurrPage.Update := v` in a page extension. Other methods, other object kinds (table extensions, reports, and Rec in a page extension) and xRec with another method keep `is not assignable`. Not measured but taken: a Text or Code value of Get, `CurrPage.Update := false` in a page extension (the probe has Integer and true), the table triggers other than OnModify and the page triggers other than OnAction, where the call is what main runs.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2737 (codeunit 69451, the RecTarget_, XRecTarget_, RunTarget_ and PageUpdate_ tests of ProbePropertyAssignmentForms.al), measured on real BC in Docker, asserted in the pull request.",
    awaiting: Awaiting {
        issues: &[9465],
        cases: &[
            r#"corpus-pr2737:"Probe Property Assign Forms"/RecTarget_TableProcedure_AssignmentIsTheCall"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/XRecTarget_TableTrigger_AssignmentIsTheCall"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/RecTarget_OnRunOfTableNoCodeunit_AssignmentIsTheCall"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/RecTarget_PageAction_AssignmentIsTheCall"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/RunTarget_RecOfPage_AssignmentIsTheCall"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/PageUpdate_PageExtensionAction_AssignmentIsTheCall"#,
        ],
        since: "2026-12-24",
    },
}
