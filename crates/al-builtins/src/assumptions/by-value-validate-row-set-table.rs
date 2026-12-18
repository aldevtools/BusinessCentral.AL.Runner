ByValueValidateRowSetTable => {
    id: "by-value-validate-row-set-table",
    assumed: "A permanent table field OnValidate called by AL Validate passes Rec then xRec by value to a plain procedure of the same table instance. The copy keeps its fields and has the default view. For xRec in Integer validation this covers one group-zero Integer equality range on the validated field or first key field. Two ordered adjacent Code primary-key equality ranges cover xRec in Integer validation and Rec in Decimal validation. The same two ranges also cover xRec passed to a non-local procedure during validation of a non-key Code[10] or Code[20] field.",
    tests: "Corpus PR 2298, recordref-fieldref/recordref/P92SetTable.al. The CodeValidate, TagValidate and SuccessiveCodeValidations cases hand xRec straight to GetTable and check the previous code, key and view after SetTable. The Integer and Decimal cases also check the copy before GetTable.",
    probe: "RecordRef_SetTable_FilteredLoadedXRec_KeepsFieldsAndFreshView, the filtered new and initialized xRec cases, and the CodeValidateTwoRanges, RecTwoCodeRanges and XRecTwoCodeRanges cases in LT P92 SetTable. One Code range, group two and an open-ended filter remain outside this rule.",
    awaiting: Awaiting {
        issues: &[10867],
        cases: &[r#"corpus-pr2298:"LT P92 SetTable""#],
        since: "2026-12-15",
    },
}
