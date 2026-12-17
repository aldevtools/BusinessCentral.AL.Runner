OpenNewReadOnlyList => {
    id: "open-new-read-only-list",
    assumed: "A TestPage the test opens with OpenNew, on a top-level List with Editable = false (SourceTable, own OnNewRecord and OnOpenPage as its only triggers, no property but PageType, SourceTable, ApplicationArea, UsageCategory and Editable, no page extension, no part, no host, not modal, not a lookup, no subscriber of OnNewRecordEvent or OnAfterGetCurrRecordEvent): OnNewRecord does not run, whether or not it raises Error(..), and the open raises nothing. Only the open and Close are measured; every other call on the page after it is refused. Every other shape keeps main's answer, which runs OnNewRecord: another page type, a page with other properties or triggers, a part or host, a modal run. Measured on a local Business Central of every supported major by the probe, the same on each.",
    tests: "No Microsoft test: al-runner issue 6924.",
    probe: "Corpus pull request 2359 (open), tests/al-language/pages/newrecord-error/NreOpenModes.al: ListRO_OpenNew_Rows_Quiet, ListRO_OpenNew_Rows_Raise. Still to measure: a Card with Editable = false, a read-only List over a view with no row, and any call on the page after the open other than Close.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2359:"NRE Open Tests"/ListRO_OpenNew_Rows_Quiet"#, r#"corpus-pr2359:"NRE Open Tests"/ListRO_OpenNew_Rows_Raise"#],
        since: "2026-12-17",
    },
}
