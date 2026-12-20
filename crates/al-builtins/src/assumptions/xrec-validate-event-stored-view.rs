XrecValidateEventStoredView => {
    id: "xrec-validate-event-stored-view",
    assumed: "On a stored record the Rec and the xRec a Validate hands its OnBeforeValidateEvent and OnAfterValidateEvent subscribers, the OnBeforeValidate and OnAfterValidate triggers of a table extension on the field and the field's OnValidate trigger share one view during the Validate: a subscriber's SetRange, SetFilter, SetCurrentKey, Ascending, Mark, MarkedOnly, Reset or Copy on either of them is seen by the other and by every later reader, and Rec, the caller's variable, keeps it after the Validate (the values are not shared). A subscriber that takes Rec and xRec by value gets, on a stored record, the default view on both parameters (no filter, the primary key ascending, no marks) and keeps the values. Applies to the field classes and value types `xrec-validate-event-field-kinds` names and an Integer FlowField (its events run, then BC raises FlowFieldValidation), for every caller of the Validate (Record.Validate, FieldRef.Validate, a TestPage write, a page action, a nested Validate, the table's own code), with no table extension validate trigger on the field or any of them (one extension or two, an OnBeforeValidate, an OnAfterValidate or both: cells Ext_Stored_* of XRecViewTwoExtensions.al and ExtFU_Stored_* of XRecViewTwoExtensionsFieldTypes.al), subscribers of any app, bound statically or manually. The assumption is marked when code reads the view of a record that took the other's changed view, or of a by-value parameter that lost the caller's view. A Validate of a Decimal FlowField (BC raises an internal exception) and a Validate that hands the xRec of a running Insert, Modify or Delete keep main's answer.",
    tests: "al-runner issue 6924: a suite whose subscribers read xRec of a Validate on a record variable that has filters.",
    probe: "Corpus pull request 2398, tests/al-language/record/validate/XRecViewOfValidateEvent.al (codeunit XV Tests, 164 tests, identical on 27, 28 and 29): the cells Chg_Stored_* (shared view), ByVal_Stored_*, FRefByVal_Stored_*, Cnt_*, CntOne_*, Own_Stored_*; XRecViewTwoExtensions.al (XE Tests, Ext_Stored_*) and XRecViewTwoExtensionsFieldTypes.al (XU Tests, ExtFU_Stored_*). Corpus branch p1219-xrec-validate-shared (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/record/validate/XRecSharedXRec.al, ids 99885..99895, 147 tests, identical on all three measured versions (corpus pull request not opened yet): the cells H1_* (every field form, stored and temporary, readers and writers), H2_* and H2T_* (a nest per record state and per field type) and H3_* (table extension triggers that nest a Validate on Rec or on a copy).",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2398:"XV Tests""#,
            r#"corpus-pr2398:"XE Tests""#,
            r#"corpus-pr2398:"XU Tests""#,
            "no-open-probe:XRecSharedXRec",
        ],
        since: "2026-12-18",
    },
}
