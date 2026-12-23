NoRowHostUnlinkedPartReads => {
    id: "no-row-host-unlinked-part-reads",
    assumed: "The unlinked ListParts of corpus PR 2107's cells read their rows as on a host that stands on a row when their host shows no row, with their log 68788: the part 68789 over a temporary table whose OnOpenPage inserts R1, R2, R3 through its log and leaves Rec on R1 by FindFirst (Rec on the first row of its view); the part 68793 over the stored table, with no OnOpenPage and an OnNewRecord, the store holding R1, R2, R3, no row (OnFindRecord answers No, then OnNewRecord runs and the part shows no row), R1 alone or R01 to R60 (corpus PR 2151 measures these with its own log; the log is no deciding fact for the stored part's rows). First, Next and Last on the part after the open answer as on a host with a row. Each on a host of the measured no-row hosts (a Card, Document or ListPlus host over a temporary table with a field HostNo and the part, with no trigger or only an empty OnOpenPage), at any OpenView of the test (no-row-host-unlinked-part-any-open), the part landing as the host opens with no filter, in the primary key ascending; the pages, the table and the whole log codeunit line for line (any object names), no extension or subscriber (al-vm pages/open/unlinked_part.rs). After the served open the test's calls of no-row-host-unlinked-part-calls run as that entry says, its Close or OK right after the open or after the host's filter; every other call, sync or landing of the part is refused. Every other part on a host with no row keeps the no-row landing.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2107 (merged into corpus master as 330f396, not in the pin yet; the same on every BC version of its observe run 48557260180 and assert run 48591039393), tests/al-language/pages/onopenpage-moves-rec/NoRowHostNeighbors.al: LT NRH Tests :400 DocHostNoRow_OpenView_SelfFilledPart, :418 ListPlusHostNoRow_OpenView_SelfFilledPart, :436 CardHostNoRow_OpenView_SelfFilledPart, :491 CardHostNoRow_OpenView_StoredPartRows, :511 CardHostNoRow_OpenView_StoredPartEmpty, :550 CardHostOpenPageNoRow_OpenView_SelfFilledPart, :594, :618 and :642 CardHostNoRow_OpenView_SelfFilledPart_Then{First,Next,Last}.",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2107:"LT NRH Tests"/DocHostNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2107:"LT NRH Tests"/ListPlusHostNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_StoredPartRows"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_StoredPartEmpty"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostOpenPageNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenFirst"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenNext"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenLast"#,
        ],
        since: "2026-12-11",
    },
}
