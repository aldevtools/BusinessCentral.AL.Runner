CloseReadOtherRoutes => {
    id: "close-read-other-routes",
    assumed: "After Previous on the top row a list or a ListPart holds after its open read stepped back, the read Close makes of the cursor row comes before the close triggers (pinned: corpus:\"LT PnF Find List Moves\"/WD_DayCloseList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_Close and the tests after it), also where no pinned test has the place of the close code together with the way the page closes or with the state Previous left (al-vm pages/held_above_close.rs `assume_close_route_not_pinned`): a host behind TestPage.Trap with one close trigger, of the host or of the part, alone; OK invoked on a host behind TestPage.Trap; TestPage.Close() in a ModalPageHandler; OK invoked on a list with one close trigger; and on a host or its part the state on the first row, where Close reads nothing, or after a read-on.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 99999, tests/al-language/testpage/PnF06FindListMoves.al: every place of the close code by each of these ways, and Previous to day 1, First and Next after the step-up on a host, a host's page extension and a part. Not measured: the first row after a read-on on a part.",
    awaiting: Awaiting {
        issues: &[10469],
        cases: &[r#"corpus-pr99999:"LT PnF Find List Moves"/WD_DayQueryHost_Trap_PreviousFromTheTopRowHeld_Close"#, r#"corpus-pr99999:"LT PnF Find List Moves"/WD_DayCloseHost_Trap_PreviousFromTheTopRowHeld_Ok"#, r#"corpus-pr99999:"LT PnF Find List Moves"/WD_DayCloseHost_RunModal_ThenFirst_Ok"#, r#"corpus-pr99999:"LT PnF Find List Moves"/WD_DayExtHost_RunModal_ThenPreviousToDayOne_Ok"#, r#"corpus-pr99999:"LT PnF Find List Moves"/WD_DayQueryList_OpenView_PreviousFromTheTopRowHeld_Ok"#],
        since: "2026-12-26",
    },
}
