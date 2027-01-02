NoRowHostUnlinkedPartReadsMore => {
    id: "no-row-host-unlinked-part-reads-more",
    assumed: "The unlinked ListParts of corpus PR 2151's cells read their rows as on a host that stands on a row when their host shows no row, with their own log codeunit 68582: the part 68583 over a temporary table whose OnOpenPage inserts R1, R2, R3 through its log and leaves Rec on R1 by FindFirst (Rec on the first row of its view); the part 68591, the same with an OnAfterGetCurrRecord (the open ends F:==Yes;R:R1;C:R1;); the part 68584 over the stored table, with no OnOpenPage and an OnNewRecord, the store holding R1, R2, R3, no row, R1 alone or R01 to R60 (one window of twenty rows, R01 shown). Each on a host of the measured no-row hosts (a Card, Document or ListPlus host over a temporary table with a field HostNo and the part, with no trigger or only an empty OnOpenPage), at any OpenView of the test (no-row-host-unlinked-part-any-open), the part landing as the host opens with no filter, in the primary key ascending; the pages, the table and the whole log codeunit line for line (any object names), no extension or subscriber (al-vm pages/open/unlinked_part.rs). After the served open the test's calls of no-row-host-unlinked-part-calls run as that entry says, its Close or OK right after the open or after the host's filter; every other call, sync or landing of the part is refused. Every other part on a host with no row keeps the no-row landing.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2151 (merged into corpus master as 6bf578b, not in the pin yet; cells (1) to (4) asserted at 0b30e9ca, the same on every BC version of its observe run 48764202694), tests/al-language/pages/onopenpage-moves-rec/NoRowHostNeighborsMore.al: LT NRX Tests :1580, :1596, :1612, :1628, :1644 and :1662 FirstOpen_*, :1729 DocHostOpenPageNoRow_OpenView_SelfFilledPart, :1747 ListPlusHostOpenPageNoRow_OpenView_SelfFilledPart, :1765 CardHostOpenPageNoRow_OpenView_SelfFilledPart, :1784 CardHostNoRow_OpenView_StoredPartOneRow, :1804 CardHostNoRow_OpenView_StoredPartSixtyRows, and the opens of :1865 - :1941.",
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
