TempGetBySystemIdNullFirstRow => {
    id: "temp-getbysystemid-null-first-row",
    assumed: "Record.GetBySystemId of the null Guid, in the statement form, on a temporary record whose rows all hold the null SystemId (an Insert() of a buffer with the null SystemId leaves them so: record/PnASystemFields.al:50, record/TestSystemFieldStampsContracts.al:115), with the view Clear leaves (no filters, marks or filter group, the primary key ascending), finds the first row in primary key order (al-vm `recmeta.rs` `null_system_id_measured`). Measured with two rows; any other number of rows is assumed alike. Not covered, main's answer (no row found): a key set with SetCurrentKey, a descending order, filters, marks, a filter group, rows of which some hold another SystemId (Insert(false, true)), the result used (Boolean form), a RecordRef, a database table (pinned: events/binding-senders/DbtSystemFields.al:311-321) and an empty temporary table.",
    tests: "No Microsoft test. The corpus probe below, measured on a local BC and by the corpus CI on every supported major (no version guard).",
    probe: "Corpus PR 1670, merged at 06dc758f, not pinned yet: record/lt-blob-field-assign/BlobInsertUnloadedTemp.al:217 T1_GetBySystemIdNull and :307 T12_GetBySystemIdNull (two temporary rows T0 and T1 inserted with Insert(), Clear, then GetBySystemId of T1's null SystemId reads T0), :243 TS_TempSystemIds (both SystemIds null and equal). Still to measure: the shapes listed as not covered.",
    awaiting: Awaiting {
        issues: &[9563],
        files: &["tests/al-language/record/lt-blob-field-assign/BlobInsertUnloadedTemp.al"],
        since: "2026-11-28",
    },
}
