UnlinkedPartFilterLandsAtStartMore => {
    id: "unlinked-part-filter-lands-at-start-more",
    assumed: "After the test's Filter.SetFilter on the unlinked ListPart of corpus PR 2151 (the part 68583 over a temporary table, OnOpenPage inserts R1, R2, R3 through its log 68582 and leaves Rec on R1; OnFindRecord, OnNextRecord and OnAfterGetRecord call the log; or the part 68591, the same with an OnAfterGetCurrRecord), as the test's first call on the host or its parts since the host variable's second open, right after the test method's own statements OpenView, Close and the log's Clear on that variable, with no other statement between, or as its second after a First on the part, the part reads the new view from OnFindRecord('-') with no step back of OnNextRecord(-1) (the part with OnAfterGetCurrRecord then reads R2 again and runs its OnAfterGetCurrRecord): on the Card host with no trigger and no row, and on the Document host whose OnOpenPage inserts the row it stands on. The filter is 'R2..R3' on No. or 'bravo|charlie' on Name, as SetFilter sets it (another text that leaves R2 and R3, such as '>R1', 'R2|R3' or 'R2..', is not measured). Each host over a temporary table and opened with the test's OpenView; the hosts and the parts (layout, triggers, globals and procedures), the table and the whole log codeunit line for line as the cells' (any object names); the part's Rec in the primary key ascending, its one filter the test's in filter group 0 on that field, the new view holding exactly R2 and R3; no extension or subscriber (al-vm pages/open/unlinked_part.rs). On a host with no row whose part was read at the open, every other landing of the part is refused; every other filter landing of a list part keeps OnFindRecord('=><') and the step back.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2151 (merged into corpus master as 6bf578b, not in the pin yet; cells (1) to (4) asserted at 0b30e9ca, the same on every BC version of its observe run 48764202694), tests/al-language/pages/onopenpage-moves-rec/NoRowHostNeighborsMore.al: LT NRX Tests :1865 and :1965 *_ThenSetFilter, :1889 and :1989 *_ThenFirstThenSetFilter, :1917 and :2017 *_ThenSetFilterName, :1941 and :2041 *_CurrRecordPart_ThenSetFilter (`call_log` `F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;`, with OnAfterGetCurrRecord `F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;R:R2;F:==Yes;R:R2;C:R2;`, `after` `R2`).",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2151:"LT NRX Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenSetFilter"#,
            r#"corpus-pr2151:"LT NRX Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenFirstThenSetFilter"#,
            r#"corpus-pr2151:"LT NRX Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenSetFilterName"#,
            r#"corpus-pr2151:"LT NRX Tests"/CardHostNoRow_OpenView_CurrRecordPart_ThenSetFilter"#,
            r#"corpus-pr2151:"LT NRX Tests"/DocHostRow_OpenView_SelfFilledPart_ThenSetFilter"#,
            r#"corpus-pr2151:"LT NRX Tests"/DocHostRow_OpenView_SelfFilledPart_ThenFirstThenSetFilter"#,
            r#"corpus-pr2151:"LT NRX Tests"/DocHostRow_OpenView_SelfFilledPart_ThenSetFilterName"#,
            r#"corpus-pr2151:"LT NRX Tests"/DocHostRow_OpenView_CurrRecordPart_ThenSetFilter"#,
        ],
        since: "2026-12-11",
    },
}
