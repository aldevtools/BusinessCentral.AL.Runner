SourcelessPartNotReadAtHostMove => {
    id: "sourceless-part-not-read-at-host-move",
    assumed: "When a TestPage host moves and stands on a row after it (GoToKey, GoToRecord, First, Next, Last, Previous, FindFirstField, FindNextField, FindPreviousField, or a filter that keeps a row), a part without a source table is not read: its OnAfterGetRecord and OnAfterGetCurrRecord do not run and its variables keep their values.",
    tests: "No Microsoft test. Al-runner issue 11548.",
    probe: "Corpus PR 2693 (aldevtools/BusinessCentral.AL.Language.Tests), testpage/parts/NoSrcPartHostMove.al: Document, Card and ListPlus hosts, GoToKey, GoToRecord, Next and First after an open with View or Edit. A standalone app on the 28 series, minor 5, also measured Card, Document, ListPlus, List, Worksheet, NavigatePage, StandardDialog and no-PageType hosts with each of these, with a GoToKey and a GoToRecord that stay on the row, and with a filter that leaves no row (there OnAfterGetCurrRecord runs). Corpus PR 2698 (testpage/parts/NoSrcPartHostRows.al) holds the List, Worksheet, NavigatePage, StandardDialog, no-PageType, Last, Previous, Find*Field, stayed, host filter and two-GoToKey cells.",
    awaiting: Awaiting {
        issues: &[11548],
        cases: &[r#"corpus-pr2693:"LT GKM Tests""#, r#"corpus-pr2698:"LT SLH Tests""#],
        since: "2026-12-24",
    },
}
