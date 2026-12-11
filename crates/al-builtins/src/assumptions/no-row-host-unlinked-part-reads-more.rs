NoRowHostUnlinkedPartReadsMore => {
    id: "no-row-host-unlinked-part-reads-more",
    assumed: "The unlinked ListParts of corpus PR 2151's cells read their rows as on a host that stands on a row when their host shows no row, with their own log codeunit 68582: the part 68583 over a temporary table whose OnOpenPage inserts R1, R2, R3 through its log and leaves Rec on R1 by FindFirst, on a Document, a ListPlus or a Card host with no trigger, or a Card host whose only trigger is an empty OnOpenPage, at the first open of the host's object and the part's in the session (on the Card hosts also at the variable's second open, after a first OpenView the test closed with no other call in the same test method); on a Document or a ListPlus host whose only trigger is an empty OnOpenPage, at such a second open; the part 68591, the same with an OnAfterGetCurrRecord, on the Card host with no trigger at such a second open (the open ends F:==Yes;R:R1;C:R1;); the part 68584 over the stored table, with no OnOpenPage and an OnNewRecord, on a Card host with no trigger, the store holding R1, R2, R3 or no row at the first open, or R1 alone or R01 to R60 at a second open (one window of twenty rows, R01 shown). A first open is the first of the page object in the runner's session, which runs one test codeunit. Each host over a temporary table and opened with the test's OpenView; the hosts and the parts (layout, triggers, globals and procedures), the table and the whole log codeunit line for line as the cells' (any object names); the part landing as the host opens, its Rec in the primary key ascending with no filter, the part's view holding exactly those rows, the self-filled part's Rec on R1; no extension or subscriber (al-vm pages/open/unlinked_part.rs). Every other part on a host with no row keeps the no-row landing, and so does an open of a host whose object, or whose part's, was opened before in the session other than by the test's OpenView and Close just before. After a served second open of the Card host with no trigger the test's filter on the part, or First and then the filter (the part 68591: the filter), are let through; after every other served open no call on the part is. Every other call on the part but a value read, every other landing of the part, and every call after a write to the store are refused.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2151 (open; cells (1) to (4) asserted at 0b30e9ca, the same on every BC version of its observe run 48764202694), tests/al-language/pages/onopenpage-moves-rec/NoRowHostNeighborsMore.al: LT NRX Tests :1580, :1596, :1612, :1628, :1644 and :1662 FirstOpen_*, :1729 DocHostOpenPageNoRow_OpenView_SelfFilledPart, :1747 ListPlusHostOpenPageNoRow_OpenView_SelfFilledPart, :1765 CardHostOpenPageNoRow_OpenView_SelfFilledPart, :1784 CardHostNoRow_OpenView_StoredPartOneRow, :1804 CardHostNoRow_OpenView_StoredPartSixtyRows, and the opens of :1865 - :1941.",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2151:"LT NRX Tests"/FirstOpen_DocHostNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2151:"LT NRX Tests"/FirstOpen_ListPlusHostNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2151:"LT NRX Tests"/FirstOpen_CardHostNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2151:"LT NRX Tests"/FirstOpen_CardHostOpenPageNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2151:"LT NRX Tests"/FirstOpen_CardHostNoRow_OpenView_StoredPartRows"#,
            r#"corpus-pr2151:"LT NRX Tests"/FirstOpen_CardHostNoRow_OpenView_StoredPartEmpty"#,
            r#"corpus-pr2151:"LT NRX Tests"/DocHostOpenPageNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2151:"LT NRX Tests"/ListPlusHostOpenPageNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2151:"LT NRX Tests"/CardHostOpenPageNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2151:"LT NRX Tests"/CardHostNoRow_OpenView_StoredPartOneRow"#,
            r#"corpus-pr2151:"LT NRX Tests"/CardHostNoRow_OpenView_StoredPartSixtyRows"#,
        ],
        since: "2026-12-11",
    },
}
