SourcelessPartNotReadAtHostMove => {
    id: "sourceless-part-not-read-at-host-move",
    assumed: "When a TestPage host moves to a record, or a filter is set on it, a part without a source table is not read: its OnAfterGetRecord and OnAfterGetCurrRecord do not run and its variables keep their values.",
    tests: "No Microsoft test. Al-runner issue 11548.",
    probe: "Corpus PR 2693 (aldevtools/BusinessCentral.AL.Language.Tests), testpage/parts/NoSrcPartHostMove.al: Document, Card and ListPlus hosts, GoToKey, GoToRecord, Next and First after an open with View or Edit. A standalone app on the 28 series, minor 5, also measured Card, Document, List and Worksheet hosts with GoToKey, GoToRecord, First, Next, Last, Previous and a host filter. Corpus PR 2698 (testpage/parts/NoSrcPartHostRows.al) holds the List, Worksheet, Last, Previous, host filter and two-GoToKey cells.",
    awaiting: Awaiting {
        issues: &[11548],
        cases: &[r#"corpus-pr2693:"LT GKM Tests""#, r#"corpus-pr2698:"LT SLH Tests""#],
        since: "2026-12-24",
    },
}
