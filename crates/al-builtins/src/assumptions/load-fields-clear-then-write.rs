LoadFieldsClearThenWrite => {
    id: "load-fields-clear-then-write",
    assumed: "A Record variable that fetched a row (a full or partial Get, FindSet with Next, its own Insert, also a temporary record), then Clear, then a write to a stored field (an assignment, also of the default value, Validate, TransferFields, Insert, Modify, an Init after an assignment): AreFieldsLoaded answers true for every stored field, system fields included, also in a copy of the variable, a RecordRef.GetTable of it and an Insert or Modify event subscriber. Clear with no write answers false (pinned). A change of a column that is not stored keeps the refusal.",
    tests: "No Microsoft test. al-runner issue 10002 (reporter's repro on BC). Corpus PR 2606 (open): tests/al-language/record/load-fields/AreFieldsLoadedClearWrite.al, measured on a local BC of each of the three supported majors.",
    probe: "Corpus PR 2606. Not measured: a write through FieldRef.Value or a RecordRef field after the Clear (the runtime keeps no writer, so they take the same answer).",
    awaiting: Awaiting {
        issues: &[10002],
        cases: &[r#"corpus-pr2606:"AFC Loaded Clear Tests""#],
        since: "2026-12-23",
    },
}
