XrecValidateEventStoredView => {
    id: "xrec-validate-event-stored-view",
    assumed: "On a stored record the Rec and the xRec a Validate hands its OnBeforeValidateEvent and OnAfterValidateEvent subscribers, the OnBeforeValidate and OnAfterValidate triggers of a table extension on the field and the field's OnValidate trigger share one view during the Validate: a subscriber's SetRange, SetFilter, SetCurrentKey, Ascending, Mark, MarkedOnly, Reset or Copy on either of them is seen by the other and by every later reader, and Rec, the caller's variable, keeps it after the Validate (the values are not shared). A subscriber that takes Rec and xRec by value gets, on a stored record, the default view on both parameters (no filter, the primary key ascending, no marks) and keeps the values. Applies to the field classes and value types `xrec-validate-event-field-kinds` names and an Integer FlowField (its events run, then BC raises FlowFieldValidation), for every caller of the Validate (Record.Validate, FieldRef.Validate, a TestPage write, a page action, a nested Validate, the table's own code), with or without table extension triggers on the field, subscribers of any app, bound statically or manually. The assumption is marked when code reads the view of a record that took the other's changed view, or of a by-value parameter that lost the caller's view. A Validate of a Decimal FlowField (BC raises an internal exception) and a Validate that hands the xRec of a running Insert, Modify or Delete keep main's answer.",
    tests: "al-runner issue 6924: a suite whose subscribers read xRec of a Validate on a record variable that has filters.",
    probe: "Corpus branch p1218-xrec-view (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/record/validate/XRecViewOfValidateEvent.al, 164 tests, identical on 27.5, 28.5 and 29.0: the cells Chg_Stored_* (shared view), ByVal_Stored_*, FRefByVal_Stored_*, Cnt_*, CntOne_*. Its corpus pull request is not opened yet.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &["no-open-probe:XRecViewOfValidateEvent"],
        since: "2026-12-18",
    },
}
