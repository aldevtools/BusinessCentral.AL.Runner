TruncateRefusalAnswersFalse => {
    id: "truncate-refusal-answers-false",
    assumed: "A Truncate that BC refuses for a delete event subscriber, a Media or MediaSet field, a filter on a FlowField (also in filter group 2) or a TryFunction whose result is used answers false when its own result is used: rows stay, GetLastErrorText has the refusal text, GetLastErrorCode DB:Ok, and no write transaction starts (a chain of two measured steps: the Codeunit.Run after the refused call is measured with a subscriber, each reason's answer on its own; no cell runs Codeunit.Run after the Media, FlowField or TryFunction reason). Through a Record variable or a RecordRef. A manual OnBeforeDelete or OnAfterDelete subscriber refuses, bound or not, as a statement too. Order of two reasons: temporary, then try function, then subscriber, then Media, then FlowField filter. The subscriber and FlowField texts have the code DB:Ok as a statement too. A FlowField filter with the OnDatabaseDelete event enabled stays refused.",
    tests: "al-runner issue 12332, the reporter's repro on the 27 and 29 series. A standalone app on a local server of the 28 series.",
    probe: "Corpus PR 3113 (open), record/truncate/TestRecordTruncateRefusals.al.",
    awaiting: Awaiting {
        issues: &[12332],
        cases: &[r#"corpus-pr3113:"LT TRF Subscriber Tests""#, r#"corpus-pr3113:"LT TRF Media Tests""#, r#"corpus-pr3113:"LT TRF FlowFilter Tests""#, r#"corpus-pr3113:"LT TRF Try Tests""#, r#"corpus-pr3113:"LT TRF Temporary Tests""#],
        since: "2026-12-30",
    },
}
