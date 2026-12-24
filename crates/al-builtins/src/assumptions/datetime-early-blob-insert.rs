DatetimeEarlyBlobInsert => {
    id: "datetime-early-blob-insert",
    assumed: "Insert() of a row with empty Blob fields and a key no row has, into a table without insert code, holding the DateTime 0000-01-01 00:00, 0001-01-01 00:00:00.001, 00:00:01, 02:00 or 22:00, 0001-01-03 00:00 or 1601-01-01 00:00, raises the column error at the Insert, showing the value as MM/DD/YYYY hh:mm with AM or PM.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2690 (merged, not yet in the pin), tests/al-language/json/json/JsonBlankDateTimeText.al.",
    awaiting: Awaiting {
        issues: &[11507],
        cases: &[
            r#"corpus-pr2690:"JSON BlankDateTime Tests"/JsonValue_AsDateTime_ObjectReadFrom_OffsetPlus2_ReadsValueInsertThrows"#,
            r#"corpus-pr2690:"JSON BlankDateTime Tests"/JsonValue_AsDateTime_ObjectReadFrom_OffsetMinus2_ReadsValueInsertThrows"#,
            r#"corpus-pr2690:"JSON BlankDateTime Tests"/JsonValue_AsDateTime_ObjectReadFrom_OneMillisecond_ReadsValueInsertThrows"#,
            r#"corpus-pr2690:"JSON BlankDateTime Tests"/JsonValue_AsDateTime_ObjectReadFrom_OneSecond_ReadsValueInsertThrows"#,
            r#"corpus-pr2690:"JSON BlankDateTime Tests"/JsonValue_AsDateTime_ObjectReadFrom_SecondDay_ReadsValueInsertThrows"#,
            r#"corpus-pr2690:"JSON BlankDateTime Tests"/JsonValue_AsDateTime_ObjectReadFrom_ThirdDay_ReadsValueInsertThrows"#,
            r#"corpus-pr2690:"JSON BlankDateTime Tests"/JsonValue_AsDateTime_ObjectReadFrom_Year1601_ReadsValueInsertThrows"#,
        ],
        since: "2026-12-24",
    },
}
