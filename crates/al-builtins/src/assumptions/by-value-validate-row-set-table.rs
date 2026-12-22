ByValueValidateRowSetTable => {
    id: "by-value-validate-row-set-table",
    assumed: "When the general Validate statement rule is unavailable, an AL test validates a normal Integer, Decimal or Code field on an unextended permanent table without table subscribers. Its OnValidate passes Rec and xRec in that order by value to a plain procedure on the same instance. Each copy keeps its field image with a fresh view. The input has the ascending primary key and Integer or Code equality ranges or lower bounds in the active group zero or two.",
    tests: "Corpus PR 2298, recordref-fieldref/recordref/P92SetTable.al. The pair tests exercise both local and global callees, validated key and non-key fields, Code widths 1, 10, 30 and 50, zero to three ranges, nonadjacent key fields, a changed row outside the range, group two and open filters. The subscriber checks both images and their views after RecordRef.SetTable.",
    probe: "RecordRef_SetTable_*_KeepsBothRows and the loaded, initialized and successive validation cases of LT P92 SetTable.",
    awaiting: Awaiting {
        issues: &[10867],
        cases: &[r#"corpus-pr2298:"LT P92 SetTable""#],
        since: "2026-12-15",
    },
}
