TempGetBySystemIdNullFirstRow => {
    id: "temp-getbysystemid-null-first-row",
    assumed: "Record.GetBySystemId of the null Guid on a temporary record reads the first row in primary key order whose SystemId is null, as a row an Insert() of a buffer with the null SystemId leaves (corpus:\"LT PnA SF Tests\"/TemporaryRecord_IsNotStamped, corpus:\"Probe System Field Stamps\"/TemporaryRecord_HasNoStampsAndNoSystemId) (al-vm `recmeta.rs` `null_system_id_measured`). It skips rows with another SystemId (Insert(false, true)), and ignores the record's view and position: filters of every filter group (they stay set), marks and MarkedOnly, the current key (declared or ad hoc) and its order (Ascending, a per-field SetAscending), no Clear; the statement form and the Boolean form alike, after Delete, Modify and Rename of rows too; for a variable declared temporary, a table declared TableType = Temporary and a page Rec with SourceTableTemporary; through a RecordRef in the statement form. With no such row, main's answer: false and the buffer kept, or the not-found error. Not covered, main's miss: the Boolean form through a RecordRef; a database table keeps main's miss (pinned: corpus:\"LT DbT SystemFields\"/GetBySystemId_NullGuid).",
    tests: "No Microsoft test. The corpus probes below, measured on a local BC and by the corpus CI on every supported major (no version guard).",
    probe: "Corpus PR 1670, merged at 06dc758f, not pinned yet: record/lt-blob-field-assign/BlobInsertUnloadedTemp.al T1_GetBySystemIdNull, T12_GetBySystemIdNull (two rows inserted with Insert(), Clear, the statement form reads T0) and TS_TempSystemIds (both SystemIds null). Corpus PR 1675, open: record/system-fields/TestRecordGetBySystemIdTempNull.al Statement_OneRow, Statement_ThreeRows, Statement_NoRow, Boolean_TwoRows, Boolean_ThreeRows, Boolean_NoRow, Filter_SetRangeT2, Filter_NoMatch, Sort_DescendingPrimaryKey, Sort_SecondaryKeyByName, Mixed_FirstKeyRowGivenId, Mixed_OthersGivenId, After_DeleteFirstKeyRow, After_ModifyFirstKeyRow, After_RenameToFirstKey, Positioned_OnT2_NoClear, Boolean_MissKeepsFields, TableTypeTemporary_ThreeRows, SourceTableTemporary_PageRec, FilterGroup2_WithFilter, MarkedOnly_NoMarks, MarkedOnly_T2Marked, AdHocKey_Amount, SetAscending_IdFalse, RecordRef_GetTableThenGetBySystemId. Still to measure: the Boolean form through a RecordRef.",
    awaiting: Awaiting {
        issues: &[9563],
        cases: &[
            r#"corpus-pr1670:"LT BIU Temp Read Tests""#,
            r#"corpus-pr1675:"REC SystemId Temp Null Tests""#,
        ],
        since: "2026-11-28",
    },
}
