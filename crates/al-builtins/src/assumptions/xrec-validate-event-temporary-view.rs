XrecValidateEventTemporaryView => {
    id: "xrec-validate-event-temporary-view",
    assumed: "The xRec a Validate on a temporary record hands the OnBeforeValidateEvent and OnAfterValidateEvent subscribers has the default view: no filter, filter group 0, no marks, not MarkedOnly, the primary key ascending, so its Count is the count of every row of the temporary table, while the record's own variable keeps its view. The xRec a Validate on a stored record has the variable's view (filters, filter groups in effect, current key, order, MarkedOnly, marks) and the runner already hands that (it copies the record's state). A subscriber and a table procedure it calls read the same xRec. The default view goes on the xRec while the event's subscribers run and the view it had comes back after them: the OnValidate trigger's xRec, the same object, keeps the answer it had (no cell reads it). The key field is a field like the others: the xRec has the old key, Rec the new one, with no read of the store. It applies when the temporary record's xRec has a view other than the default, for both events and every field the pinned cells and `xrec-validate-event-field-kinds` serve; other readers of the event's xRec in the subscriber (its own parameter) read the same object.",
    tests: "al-runner issue 6924: a suite whose subscribers read xRec of a Validate on a record variable that has filters.",
    probe: "tests/al-language/record/validate/XRecViewOfHandedXRec.al (new file, ids 63980..63983; identical on 27.5, 28.5 and 29.0): Validate_Name_Temp_RangeVal, _FilterCodes, _KeyDesc, _MarkedOnly, _FilterGroup (a temporary record with each view: xRec has the default view, Rec its own), Validate_Name_Stored_* (the variable's view on a stored record), Validate_Key_StoredNewKey, _NotStored, _TempHoldsRowA (the key field); the OnAfterValidateEvent only. The OnBeforeValidateEvent takes the same xRec object (corpus PR 2020 :719 and :787 read it there for the values); its own view cell is not written. Its corpus pull request is not opened yet.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &["no-open-probe:XRecViewOfHandedXRec"],
        since: "2026-12-18",
    },
}
