ListNextOntoLastHeldRowReadsOn => {
    id: "list-next-onto-last-held-row-reads-on",
    assumed: "Next onto the last row a list holds after its open read stepped back from a full first window over 20 rows above it (a list with OnFindRecord, OnNextRecord and OnAfterGetRecord but no OnAfterGetCurrRecord, opened by OpenView on a row with a full window below it): the client reads the row above it and that row again, then reads on with OnNextRecord(1), reading each row, until that answers 0 or it has read a window of 20 new rows; the cursor stands on the row the Next moved to, and the Next steps before and after it over the rows held read nothing (al-vm pages/held_above.rs `next_onto_last_row_held`). Close then reads the cursor row on BC; that read is not modeled. Refused: the same Next on a ListPart, and Next onto the last row held a second time.",
    tests: "No Microsoft test. Found by the probe asked for in the review of al-runner PR 9967: before it, Next onto the last row held read nothing here.",
    probe: "Corpus PR 1899 (open), measured on a local OnPrem w1 BC of the newest supported major and asserted. testpage/PnF06FindListMoves.al writer WD, codeunit 73874: a list over days 1 to 60 and 1 to 100 opened on day 30, Next step by step over 21 rows (WD_DayList_OpensOnDayThirtyOfSixty_NextStepByStep, WD_DayList_OpensOnDayThirtyOfHundred_NextStepByStep), and First after 19 Next (WD_DayList_NineteenNextThenFirst_FromTheLastRowHeld). Not measured: a part, a second read-on, Previous after the read-on, the rows of a table.",
    awaiting: Awaiting {
        issues: &[9957],
        cases: &[r#"corpus-pr1899:"LT PnF Find List Moves"/WD_DayList_OpensOnDayThirtyOfSixty_NextStepByStep"#, r#"corpus-pr1899:"LT PnF Find List Moves"/WD_DayList_OpensOnDayThirtyOfHundred_NextStepByStep"#, r#"corpus-pr1899:"LT PnF Find List Moves"/WD_DayList_NineteenNextThenFirst_FromTheLastRowHeld"#],
        since: "2026-12-03",
    },
}
