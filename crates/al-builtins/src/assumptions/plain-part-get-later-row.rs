PlainPartGetLaterRow => {
    id: "plain-part-get-later-row",
    assumed: "A ListPart or CardPart without OnFindRecord, OnNextRecord and OnAfterGetCurrRecord, over a temporary source without a link or a stored one linked by fields alone, on a ListPlus or Card host that the test's own OpenEdit or OpenView opened, on a row: its OnOpenPage (its own or an extension's) leaves Rec on a row of its view other than the first, not on the blank primary key, without changing Rec's key, order or filters. The part opens on that row: a ListPart reads the rows from it on, the row again and the rows above, as a list whose OnOpenPage left Rec there, without the read of the row after the rows above; a CardPart reads the row. One Update(false) or Update(true) of the part that the host's first OnAfterGetRecord asked, with the part's rows and row kept, makes it read again: the row it stands on when it read another row last, then as it opened. The host's close with no call before it reads that row when the part read another row last. Every other part whose OnOpenPage leaves Rec off the first row of its view is refused, and so are any other Update of such a part at the open and the close after any other call (al-vm pages/open/part_rec_row.rs open_part_on_moved_rec, pages/part_refill_at_open.rs moved_rec_part_asked_at_open).",
    tests: "al-runner issue 10534: the runner read the part once, from its first row.",
    probe: "Corpus pull request 2071 (merged as c9daed8, not yet in the pin): tests/al-language/pages/parts/PartOpenReadsTwiceOpenPage.al, codeunit 69922 \"PAG OP Open Page Tests\", OpenEdit_ListPlus_PlainPartGetDay2 (`open` 2|O2;U(G);P2;...;P21;P2;P1;P2;P2;...;P21;P2;P1;, `close` P2;); measured by the pull request's own CI on each of the three supported majors, the same results on each, and asserted (2026-12-09, run 48283124962). Corpus pull request 2119 (open): tests/al-language/pages/parts/PartOpenOnGetRowShapes.al, codeunit 71988 \"LT OPF Shape Tests\": OpenView_ListPlus_PlainPartGetDay2, OpenEdit_ListPlus_TwoHostRows_PlainPartGetDay2, OpenEdit_ListPlus_UpdateTrue_PlainPartGetDay2, OpenEdit_Card_PlainPartGetDay2, OpenEdit_ListPlus_ExtensionOnOpenPageGetDay2 and OpenEdit_ListPlus_LinkedStoredPartGetDay2 (the same log as 2071's cell), OpenEdit_ListPlus_NoAsk_PlainPartGetDay2 (`open` 2|O2;P2;...;P21;P2;P1;, `close` P2;), OpenEdit_ListPlus_CardPartGetDay2 (`open` 2|O2;U(G);P2;P2;, `close` empty); observed by the pull request's own CI on BC 27.5 and 28.5, the same on both (2026-12-11, run 48684160535), and asserted on 27.5, 28.5 and 29.0 since head c6225b7.",
    awaiting: Awaiting {
        issues: &[10534],
        cases: &[
            r#"corpus-pr2071:"PAG OP Open Page Tests"/OpenEdit_ListPlus_PlainPartGetDay2"#,
            r#"corpus-pr2119:"LT OPF Shape Tests"/OpenView_ListPlus_PlainPartGetDay2"#,
            r#"corpus-pr2119:"LT OPF Shape Tests"/OpenEdit_ListPlus_TwoHostRows_PlainPartGetDay2"#,
            r#"corpus-pr2119:"LT OPF Shape Tests"/OpenEdit_ListPlus_UpdateTrue_PlainPartGetDay2"#,
            r#"corpus-pr2119:"LT OPF Shape Tests"/OpenEdit_ListPlus_NoAsk_PlainPartGetDay2"#,
            r#"corpus-pr2119:"LT OPF Shape Tests"/OpenEdit_Card_PlainPartGetDay2"#,
            r#"corpus-pr2119:"LT OPF Shape Tests"/OpenEdit_ListPlus_CardPartGetDay2"#,
            r#"corpus-pr2119:"LT OPF Shape Tests"/OpenEdit_ListPlus_ExtensionOnOpenPageGetDay2"#,
            r#"corpus-pr2119:"LT OPF Shape Tests"/OpenEdit_ListPlus_LinkedStoredPartGetDay2"#,
        ],
        since: "2026-12-10",
    },
}
