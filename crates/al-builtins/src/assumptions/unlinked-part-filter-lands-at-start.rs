UnlinkedPartFilterLandsAtStart => {
    id: "unlinked-part-filter-lands-at-start",
    assumed: "After the test's Filter.SetFilter on the key field, its first call on the host or its parts since the open, the unlinked ListPart 68789 of corpus PR 2107 (over a temporary table, OnOpenPage inserts R1, R2, R3 through its log and leaves Rec on R1; OnFindRecord, OnNextRecord and OnAfterGetRecord call the log) reads the new view from OnFindRecord('-') with no step back of OnNextRecord(-1): on the Card host with no trigger and no row, and on the Document host whose OnOpenPage inserts the row it stands on. Each host over a temporary table and opened with the test's OpenView; the hosts and the part (layout, triggers, globals and procedures), the table and the whole log codeunit line for line as the cells' (any object names); the part's Rec in the primary key ascending, its one filter the test's in filter group 0 on the key field, 'R2..R3' as SetFilter sets it (another text that leaves R2 and R3, such as '>R1', 'R2|R3' or 'R2..', is not measured), the new view holding exactly R2 and R3; no extension or subscriber (al-vm pages/open/unlinked_part.rs). On a host with no row whose part was read at the open, every other landing of the part is refused; every other filter landing of a list part keeps OnFindRecord('=><') and the step back.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2107 (merged into corpus master as 330f396, not in the pin yet; the same on every BC version of its observe run 48557260180 and assert run 48591039393), tests/al-language/pages/onopenpage-moves-rec/NoRowHostNeighbors.al: LT NRH Tests :569 CardHostNoRow_OpenView_SelfFilledPart_ThenSetFilter and :666 DocHostRow_OpenView_SelfFilledPart_ThenSetFilter (`call_log` `F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;`, `after` `R2`).",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenSetFilter"#,
            r#"corpus-pr2107:"LT NRH Tests"/DocHostRow_OpenView_SelfFilledPart_ThenSetFilter"#,
        ],
        since: "2026-12-11",
    },
}
