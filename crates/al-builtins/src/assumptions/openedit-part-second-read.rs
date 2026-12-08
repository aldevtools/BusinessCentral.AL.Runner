OpenEditPartSecondRead => {
    id: "openedit-part-second-read",
    assumed: "The test's own OpenEdit of a top-level ListPlus page with no extension or subscriber, whose only page trigger is OnAfterGetRecord and whose only part is an unlinked ListPart over a temporary table with OnFindRecord, OnNextRecord and OnAfterGetRecord and without OnAfterGetCurrRecord, open on the only row of its view: when the host's first OnAfterGetRecord of the open read calls a procedure of the part that asks one CurrPage.Update(false), and nothing else asks a part's Update before the open ends, the part reads its rows a second time after its open read, as after a host control's OnValidate asked the same (assumption part-refill-from-host-variable): OnAfterGetRecord on the row it stands on, OnFindRecord('=>'), then its window from the row found. The close and the host's moves then read as after a plain open read. Every other route (OpenView, Page.Run, Page.RunModal), host (a Card, OnAfterGetCurrRecord or any other page trigger, more than one row, a second part), ask (Update(true), two or more) and part keeps main's path: one read.",
    tests: "al-runner issue 10489: OpenEdit of the ListPlus host of corpus PR 2007, whose OnAfterGetRecord calls the part's procedure ending with CurrPage.Update(false).",
    probe: "Corpus pull request 2007 (merged as 3825dea, not yet in the pin): tests/al-language/pages/parts/PartRefillFromHostVariable.al, codeunit 69434 \"PAG RH Refill Tests\", OpenEdit_Open_PartReadsTwice (the part's open read, then R30;F(=>)=Y:30;... a second time), with the controls RunModal_LengthTenOnDayThirty_PartShowsNextStart, OpenEdit_CurrHost_Open_PartReadsOnce and RunModal_PlainHost_LengthTenOnDayThirty (one read); measured on a local BC of each of the three supported majors, the same results on each, and asserted (2026-12-07).",
    awaiting: Awaiting {
        issues: &[10489],
        cases: &[
            r#"corpus-pr2007:"PAG RH Refill Tests"/OpenEdit_Open_PartReadsTwice"#,
        ],
        since: "2026-12-08",
    },
}
