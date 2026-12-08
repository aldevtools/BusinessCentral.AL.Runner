HostMoveUnlinkedPartsKeep => {
    id: "host-move-unlinked-parts-keep",
    assumed: "TestPage GoToKey() and Filter.SetFilter() of a top-level List or Card host the test opened with OpenView, whose parts are open, untouched by the test but for reads, not waiting for a refresh, find no rows of their own, and are each a CardPart without a SourceTable or link, a ListPart with a SourceTable and no link, or a ListPart with a SourceTable linked by field terms only (no Provider, no SubPageView): no part without a link runs a trigger or its OnAfterGetCurrRecordEvent subscriber, and each keeps its row; a part linked by field terms reads its rows for the host's new row in the order of a Next (OnAfterGetRecord on its rows first to last, the first once more, then OnAfterGetCurrRecord on the first) when the host's old row comes before the new one or has left the view, and in the order of a Previous (last to first, ending on the last row) when the old row comes after it; a GoToKey onto the row the host stands on reads no part. Served when the GoToKey is the host's first call or follows one GoToKey and one First, and when the SetFilter is the host's first call and filters the old row out, or follows one SetFilter and one First and lands before the old row. Every other shape reads every part as before.",
    tests: "No Microsoft test: al-runner issue 10448 (from 10391; the probe's cells on a local Business Central of major 29 minor 1).",
    probe: "tests/al-language/testpage/parts/FirstStayParts.al (open corpus pull request 2005, branch fb-10369-first-stay-parts): cells 10 and 11 (FSP_List_GoToKeyFirst, FSP_Card_GoToKeyFirst: GoToKey on the current row, First, GoToKey on row 2, First) and 12 and 13 (FSP_List_FilterFirst, FSP_Card_FilterFirst: SetFilter to row 2, First, the filter cleared, First), on a List and a Card host with a sourceless CardPart and its subscriber, a ListPart linked by a field and a ListPart without a link, observed on a local Business Central of major 29 minor 1 and passing on local corpus legs of every supported major.",
    awaiting: Awaiting {
        issues: &[10448],
        cases: &[
            r#"corpus-pr2005:"TP FSP First Stay Tests"/FSP_List_GoToKeyFirst"#,
            r#"corpus-pr2005:"TP FSP First Stay Tests"/FSP_Card_GoToKeyFirst"#,
            r#"corpus-pr2005:"TP FSP First Stay Tests"/FSP_List_FilterFirst"#,
            r#"corpus-pr2005:"TP FSP First Stay Tests"/FSP_Card_FilterFirst"#,
        ],
        since: "2026-12-08",
    },
}
