TemporaryRecordIntoRecordref => {
    id: "temporary-record-into-recordref",
    assumed: "A temporary Record (declared `temporary` on a normal table, or a record of a TableType = Temporary table) assigned to a RecordRef variable or passed to a by-value RecordRef parameter converts as RecordRef.GetTable of it does (al-builtins `record_into_recordref.rs`): the RecordRef is temporary, has the table's number, a copy of the record's buffer, filters, current row, key, sort order and marks (MarkedOnly), and shares the record's temporary table: a row inserted, modified or deleted through either one is seen by the other, also when the record was empty. A field set through the RecordRef does not change the record, and a filter the record sets later does not reach the RecordRef. A Variant holding the converted RecordRef, assigned to a RecordRef, still shares the temporary table. A record whose buffer carries an unpinned state keeps its refusal.",
    tests: "No Microsoft test. Measured by the probe below on BC on Linux, majors 27, 28 and 29 (standalone extension, then the corpus file).",
    probe: "Corpus PR 1889, recordref-fieldref/recordref/RecordToRecordRefTemp.al (\"LT RRT Implicit\" :258-:865), al-runner issue 10180.",
    awaiting: Awaiting {
        issues: &[10180],
        cases: &[r#"corpus-pr1889:"LT RRT Implicit""#],
        since: "2026-12-03",
    },
}
