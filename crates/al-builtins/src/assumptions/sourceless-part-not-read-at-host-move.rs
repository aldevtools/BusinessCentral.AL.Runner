SourcelessPartNotReadAtHostMove => {
    id: "sourceless-part-not-read-at-host-move",
    assumed: "When a TestPage host moves and stands on a row after it (GoToKey, GoToRecord, First, Next, Last, Previous, FindFirstField, FindNextField, FindPreviousField, or a filter that keeps a row), a part without a source table is not read: its OnAfterGetRecord and OnAfterGetCurrRecord do not run and its variables keep their values. Not covered: a GoToRecord that returns false after a drilldown over marked rows; it still reads the part.",
    tests: "No Microsoft test. Al-runner issue 11548.",
    probe: "Corpus PR 2693 (aldevtools/BusinessCentral.AL.Language.Tests), testpage/parts/NoSrcPartHostMove.al: Document, Card and ListPlus hosts, GoToKey, GoToRecord, Next and First after an open with View or Edit. A standalone app on the 28 series, minor 5, also measured Card, Document, ListPlus, List, Worksheet, NavigatePage, StandardDialog and no-PageType hosts with each of these, with a GoToKey and a GoToRecord that stay on the row, and with a filter that leaves no row (there OnAfterGetCurrRecord runs). Corpus PR 2698 holds the other cells: testpage/parts/NoSrcPartHostRows.al the List and Worksheet hosts, Last, Previous and the host filter of Card and Document hosts, and two GoToKey calls; testpage/parts/NoSrcPartHostMatrix.al the NavigatePage, StandardDialog and no-PageType hosts, Find*Field, the stayed moves and the filter that keeps a row or leaves none.",
    awaiting: Awaiting {
        issues: &[11548],
        cases: &[r#"corpus-pr2693:"LT GKM Tests""#, r#"corpus-pr2698:"LT SLH Tests""#, r#"corpus-pr2698:"LT SLH Matrix Tests""#],
        since: "2026-12-24",
    },
}
