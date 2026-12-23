LoadFieldsWritten => {
    id: "load-fields-written",
    assumed: "AreFieldsLoaded of a stored field answers true, system fields included, after AL code writes a Record variable or calculates a field of it: an assignment or FieldRef.Value (also of the default value), Validate, TransferFields, Insert, Modify (also a failed one), SetPosition, CalcFields (a FlowField or a Blob, also through FieldRef.CalcField) or CalcSums. This holds on a variable that fetched a row and was then Cleared, also after a later Init, in a copy, a RecordRef.GetTable of it and an Insert or Modify event subscriber; and on a variable that never fetched one, also after a later Init. Clear alone, Init alone, SetRange, SetAutoCalcFields, GetTable and a failed Get leave a Cleared variable answering false. The pinned cases of a never fetched record carry no mark.",
    tests: "No Microsoft test. al-runner issue 10002 (reporter's repro on BC). Corpus PR 2606 (open): tests/al-language/record/load-fields/AreFieldsLoadedClearWrite.al.",
    probe: "Corpus PR 2606.",
    awaiting: Awaiting {
        issues: &[10002],
        cases: &[r#"corpus-pr2606:"AFC Loaded Clear Tests""#],
        since: "2026-12-23",
    },
}
