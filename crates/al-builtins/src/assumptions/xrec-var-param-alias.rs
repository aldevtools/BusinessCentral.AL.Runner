XrecVarParamAlias => {
    id: "xrec-var-param-alias",
    assumed: "In a call of xrec-copy-at-call (al-vm `records/write_call_xrec.rs`, `Session::write_call_var_param_xrec`), on a normal or a temporary record: a procedure of the table or of a table extension called on Rec from a trigger of the call, or from a procedure such a trigger called unqualified (the unqualified hop is pinned on its own: XRecTableProcThroughCodeunit.al:577), with the xRec of a trigger of the call bound to one of its var parameters (also through such procedures sharing it), gets that xRec itself as its own xRec: a write to the parameter in the procedure, or in a codeunit or subscriber it hands the parameter on to by var, shows in the procedure's xRec. A test is flagged where code reads that xRec while the procedure runs, also after code assigned a record to it or cleared it, and next to any other mark the xRec holds. Also where the procedure would get the copy of the trigger's xRec a table extension's OnBeforeModify hands a table procedure. Measured shapes: Insert, Delete, Modify(true) and Rename, the table's trigger and an extension's OnBefore, On and OnAfter trigger, a table procedure (TPVar), an extension procedure (EPVar) and an extension procedure that hands the parameter on by var or by value to a codeunit that raises an event with it to a subscriber that writes or reads it (ChVVCh, ChVLCh, ChVVRd, ChVLRd), sets S and O; a temporary record (corpus PR 1940) gives the same as a normal one. Not served (the copy of xrec-copy-at-call): a procedure's own xRec bound by var to another procedure on Rec, a procedure called without the xRec after code wrote the trigger's xRec, a procedure called on another record variable.",
    tests: "No Microsoft test. Outside report: al-runner issue 6924 (a partner suite passing xRec by var to an extension procedure).",
    probe: "Corpus PR 1912 (open, head 6d60b43be), table-objects/extensions/xrec-rec-methods/XRecParam*.al: the {S,O}_{Ins,Del,Mod,Ren}_*_{TPVar,EPVar,ChVVCh,ChVLCh,ChVVRd,ChVLRd} cells of codeunits \"XRP S Tests\" and \"XRP O Tests\" (among them the 24 Insert and Delete read-only cells {S,O}_Ins_{EBI,EI,EAI}_{ChVVRd,ChVLRd} and {S,O}_Del_{EBD,ED,EAD}_{ChVVRd,ChVLRd}, and S_Ins_TI_TPVar and S_Del_TD_TPVar at the table trigger), identical on the latest minor of majors 27, 28 and 29 on a local BC. Temporary records: corpus PR 1940 (draft), table-objects/extensions/xrec-insert-delete/XRecVarFieldsTests.al, codeunit \"XVF Tests\", Tmp_Ins_T_TPVar :2523 to Tmp_Ren_EA_ChVVRd :2952, the same one for one as the normal-record cells Nrm_* :2963-:3392, on a local BC of majors 27, 28 and 29.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr1912:"XRP S Tests""#,
            r#"corpus-pr1912:"XRP O Tests""#,
            r#"corpus-pr1940:"XVF Tests""#,
        ],
        since: "2026-12-04",
    },
}
