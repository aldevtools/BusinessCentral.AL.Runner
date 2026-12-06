PartRefillFromHostVariable => {
    id: "part-refill-from-host-variable",
    assumed: "A ListPart over a temporary table with OnFindRecord, OnNextRecord and OnAfterGetRecord and without OnAfterGetCurrRecord, whose CurrPage.Update(false) the OnValidate of a page-variable control of its ListPlus host asked for, reads its rows again after that OnValidate: OnAfterGetRecord on the row it stands on, OnFindRecord('=>'), then the rows from the one found as its open read reads them (on down to 20 rows, the first row again, back up with OnNextRecord(-1) to 20 rows before it). After it, Next, Previous and First of the part move in the rows it read and ask the page nothing, and OK reads the row it stands on. Served on the probe's host and part shape only, opened by OpenEdit or run by Page.RunModal(Id, Rec) under a ModalPageHandler, with no other test call before but the control's SetValue and value reads of the part.",
    tests: "al-runner issue 10401: Base Application's Work Center Load (page 99000887) lines part (page 99000888) after View by is set to Year.",
    probe: "Corpus pull request 2007 (open): tests/al-language/pages/parts/PartRefillFromHostVariable.al, codeunit 69434 \"PAG RH Refill Tests\": the part's reads after the host control's SetValue on day 30 and 31 of 60 (short windows) and day 100 of 200 (full windows), set twice, the host without OnAfterGetRecord, opened by OpenEdit, the moves after it and what OK reads; measured on a local BC of each of the three supported majors, the same results on each, and asserted (2026-12-06).",
    awaiting: Awaiting {
        issues: &[10401],
        cases: &[
            r#"corpus-pr2007:"PAG RH Refill Tests"/RunModal_LengthTenOnDayThirty_PartShowsNextStart"#,
            r#"corpus-pr2007:"PAG RH Refill Tests"/RunModal_LengthTenThenOne_PartShowsDayOfStart"#,
            r#"corpus-pr2007:"PAG RH Refill Tests"/RunModal_LengthTenThenNext"#,
            r#"corpus-pr2007:"PAG RH Refill Tests"/RunModal_LengthTenThenFirst"#,
            r#"corpus-pr2007:"PAG RH Refill Tests"/RunModal_LengthTwoOnDayHundredOf120_FewRowsAfterFullWindowBefore"#,
            r#"corpus-pr2007:"PAG RH Refill Tests"/RunModal_FullWindows_ThenFirst"#,
            r#"corpus-pr2007:"PAG RH Refill Tests"/OpenEdit_LengthTenOnDayThirty_PartShowsNextStart"#,
        ],
        since: "2026-12-06",
    },
}
