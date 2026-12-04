XrecVarParamAlias => {
    id: "xrec-var-param-alias",
    assumed: "In a call of xrec-copy-at-call (al-vm `records/write_call_xrec.rs`, `Session::write_call_var_param_xrec`): a procedure of the table or of a table extension called on Rec from a trigger of the call, or from a procedure such a trigger called unqualified, with the xRec of a trigger of the call bound to one of its var parameters (also through such procedures sharing it), gets that xRec itself as its own xRec: a write to the parameter in the procedure, or in a codeunit or subscriber it hands the parameter on to by var, shows in the procedure's xRec. A test is flagged only where code reads that xRec while the procedure runs. Also where the procedure would get the copy of the trigger's xRec a table extension's OnBeforeModify hands a table procedure. Measured shapes: Insert, Delete, Modify(true) and Rename, the table's trigger and an extension's OnBefore, On and OnAfter trigger, a table procedure (TPVar), an extension procedure (EPVar) and an extension procedure that hands the parameter on by var or by value to a codeunit that raises an event with it to a subscriber that writes or reads it (ChVVCh, ChVVRd, ChVLRd), sets S and O. Not served (main's answer): a procedure's own xRec bound by var to another procedure on Rec, a procedure called without the xRec after code wrote the trigger's xRec, a procedure called on another record variable.",
    tests: "No Microsoft test. Outside report: al-runner issue 6924 (a partner suite passing xRec by var to an extension procedure).",
    probe: "Corpus PR 1912 (open, head 6d60b43be), table-objects/extensions/xrec-rec-methods/XRecParam*.al: the {S,O}_{Mod,Ren}_*_{TPVar,EPVar,ChVVCh} cells of codeunits \"XRP S Tests\" and \"XRP O Tests\", identical on the latest minor of majors 27, 28 and 29 on a local BC.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr1912:"XRP S Tests""#,
            r#"corpus-pr1912:"XRP O Tests""#,
        ],
        since: "2026-12-04",
    },
}
