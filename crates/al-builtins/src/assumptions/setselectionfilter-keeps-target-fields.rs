SetselectionfilterKeepsTargetFields => {
    id: "setselectionfilter-keeps-target-fields",
    assumed: "Page.SetSelectionFilter(Target) on a page a test client stands on a row of (a List or Card page, a TestPage GoToKey row, or a Page variable that never ran with the blank row) leaves the fields, the FlowFields and the RecordId of Target as they were, whether Target was empty, assigned, read by Get (with or without CalcFields), filtered, read by FindFirst, marked, or is the page's own Rec; only its filters (to the primary key of the selected row, or of the blank row) and its marks change. A later FindSet loads the selected row; Find('=') on a buffer that is not the selected row returns false. A test is flagged only by a read of a field that still holds the kept value while the selected row holds another; Target.FindSet or any read of the row before such a read leaves it clean (RecordId and Format of the record are not flagged). Several selected rows, Worksheet and ListPlus pages, a Page variable that was run, and tables with a Code or Text key are not measured and keep main's answer.",
    tests: "None of Microsoft's tests; al-runner issue 10913 (a false pass: the runner handed the selected row's fields to the target).",
    probe: "Corpus pull request 2353, tests/al-language/datatypes/page/setselectionfilter/LTSSBNoRead.al (codeunit 70932 \"LT SSB Buffer\", 22 cells): the same values on every BC version the probe ran on.",
    awaiting: Awaiting {
        issues: &[10913],
        cases: &[r#"corpus-pr2353:"LT SSB Buffer""#],
        since: "2026-12-17",
    },
}
