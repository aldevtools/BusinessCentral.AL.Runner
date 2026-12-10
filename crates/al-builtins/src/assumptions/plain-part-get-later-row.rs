PlainPartGetLaterRow => {
    id: "plain-part-get-later-row",
    assumed: "The test's own OpenEdit of the ListPlus host of the measured cell, line for line with the probe's objects (the host page, its one plain ListPart, both tables and every procedure their code calls; al-vm part_open_pins.rs GET_PART), with one stored host row: the part's OnOpenPage fills its temporary rows and leaves Rec on a row other than the first with Get, and the host's first OnAfterGetRecord calls the part's procedure that asks CurrPage.Update(false). The part opens on the row Rec stands on: it reads the rows from that row on, the row again, the rows above, then the row once more, as a list whose OnOpenPage left Rec there. It then reads a second time the same way, without the last read of the row, and the host's close with no call before it reads that row. Every other part whose OnOpenPage leaves Rec off the first row of its view is refused, and so is the close after any other call.",
    tests: "al-runner issue 10534: the runner read the part once, from its first row.",
    probe: "Corpus pull request 2071 (merged as c9daed8, not yet in the pin): tests/al-language/pages/parts/PartOpenReadsTwiceOpenPage.al, codeunit 69922 \"PAG OP Open Page Tests\", OpenEdit_ListPlus_PlainPartGetDay2 (`open` 2|O2;U(G);P2;...;P21;P2;P1;P2;P2;...;P21;P2;P1;, `close` P2;); measured by the pull request's own CI on each of the three supported majors, the same results on each, and asserted (2026-12-09, run 48283124962).",
    awaiting: Awaiting {
        issues: &[10534],
        cases: &[r#"corpus-pr2071:"PAG OP Open Page Tests"/OpenEdit_ListPlus_PlainPartGetDay2"#],
        since: "2026-12-10",
    },
}
