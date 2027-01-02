TruncateRefusalAnswersFalse => {
    id: "truncate-refusal-answers-false",
    assumed: "A Truncate that BC refuses for a delete event subscriber, a Media or MediaSet field, a filter on a FlowField (also in filter group 2) or a TryFunction whose result is used answers false when its own result is used: rows stay, GetLastErrorText has the refusal text, GetLastErrorCode DB:Ok, and no write transaction starts (Codeunit.Run after the refused call is measured for the subscriber, Media, FlowField and TryFunction reasons). Through a Record variable or a RecordRef. A manual OnBeforeDelete or OnAfterDelete subscriber refuses, bound or not, as a statement too. Order when more than one reason holds, as a statement and with the result used: temporary, then used TryFunction, then delete subscriber (static or manual), then Media or MediaSet, then FlowField filter (cells: LT TRF Pair Tests, and the two-reason tests of LT TRF Media, FlowFilter, Try and Temporary Tests). The subscriber and FlowField texts have the code DB:Ok as a statement too. A FlowField filter with the OnDatabaseDelete event enabled stays refused.",
    tests: "al-runner issue 12332, the reporter's repro on the 27 and 29 series. A standalone app on a local server of the 28 series.",
    probe: "Corpus PR 3113 (open), record/truncate/TestRecordTruncateRefusals.al.",
    awaiting: Awaiting {
        issues: &[12332],
        cases: &[r#"corpus-pr3113:"LT TRF Subscriber Tests""#, r#"corpus-pr3113:"LT TRF Media Tests""#, r#"corpus-pr3113:"LT TRF FlowFilter Tests""#, r#"corpus-pr3113:"LT TRF Try Tests""#, r#"corpus-pr3113:"LT TRF Temporary Tests""#, r#"corpus-pr3113:"LT TRF Pair Tests""#],
        since: "2026-12-30",
    },
}
