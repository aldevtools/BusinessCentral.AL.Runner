PartRefillWalkAndFirstRow => {
    id: "part-refill-walk-and-first-row",
    assumed: "A ListPart without page extension that its host's control OnValidate refilled (al-vm pages/part_refill_from_host.rs), on a host opened by Page.RunModal(Id, Rec). Previous on the top row held, when the refill's step back stopped at a window of rows above: the part reads the window above (OnNextRecord(-1) and each row, a load of rows), holds it above the rows it held, answers true and stands on the row just above; Next and Previous inside the rows then held read nothing. A window that reaches the first row of the view before a load of rows answers false, as on a list; a load of rows is held and answers true, whether or not rows lie above it (the read stops at the load). Not after a host move or on an extended host. Refused after such a read: a second window, and every move but Next and Previous inside the rows held. Previous on the first row of the view, after a refill that filled no window and stepped back to that row, answers false and reads nothing; this also after OpenEdit.",
    tests: "No Microsoft test.",
    probe: "Corpus pull request 2926 (merged, not yet in the pin): tests/al-language/pages/parts/PartRefreshWaitsThenMoves.al, codeunit 77693 \"PAG RFW Moves Tests\", on each of the three supported majors: Plain_RunModal_UpdateOnly_WalkPastTopRow and _Refill_WalkPastTopRow (39 and 30 Previous from day 100, over a window of 20 rows read once), Plain_RunModal_RefillFewerRows_ThenPrevious and its OpenEdit cell (four rows, Previous on the first). Not measured: a walk that stops on the top row held, a second window, exactly a load of rows above (the read is the same there), OpenView, a part with an extension.",
    awaiting: Awaiting {
        issues: &[12767],
        cases: &[r#"corpus-pr2926:"PAG RFW Moves Tests"/Plain_RunModal_UpdateOnly_WalkPastTopRow"#, r#"corpus-pr2926:"PAG RFW Moves Tests"/Plain_RunModal_Refill_WalkPastTopRow"#, r#"corpus-pr2926:"PAG RFW Moves Tests"/Plain_RunModal_RefillFewerRows_ThenPrevious"#, r#"corpus-pr2926:"PAG RFW Moves Tests"/Plain_OpenEdit_RefillFewerRows_ThenPrevious"#],
        since: "2026-12-31",
    },
}
