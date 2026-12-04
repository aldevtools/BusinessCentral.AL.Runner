RecordRelationNoRelationship => {
    id: "record-relation-no-relationship",
    assumed: "Record.Relation of a field without a TableRelation, and of a field whose conditional TableRelation has no arm that matches the record (no else), raises the error 'No relationship has been associated with the field <field name> in <table name>.' with the code NoRelationship. The relation reads the record's field values only, so a record read from any table gets the same answer (the probe measures one only assigned and one read back from a temporary table). The text is served only for a field the table object declares itself, below the system field range, whose caption is its name, of a table in no namespace whose caption is its name (the probe's table and fields); a field without a TableRelation of any other field or table refuses (main); an unmatched conditional relation of any other field or table keeps the answer the runner gave before (no error). A matched arm keeps the table of that arm (main).",
    tests: "No Microsoft test. Corpus PR 1477 (merged, not pinned yet): tests/al-language/metadata/platform-tables/FieldRelationFieldNoReaders.al:462-472 Record_Relation_UnmatchedCondition_AssertError and :476-495 Record_Relation_Neighbors (codeunit 75953 'RFR Relation Readers Tests'), green on the corpus CI.",
    probe: "Corpus PR 1477 (pinned by the next corpus bump). Not measured: a field or table with a caption, a system field, a table in a namespace, a field a table extension declares (each keeps main's answer).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr1477:"RFR Relation Readers Tests"/Record_Relation_UnmatchedCondition_AssertError"#,
            r#"corpus-pr1477:"RFR Relation Readers Tests"/Record_Relation_Neighbors"#,
        ],
        since: "2026-12-04",
    },
}
