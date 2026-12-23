UnlinkedPartFilterLandsAtStartMore => {
    id: "unlinked-part-filter-lands-at-start-more",
    assumed: "After the test's Filter.SetFilter on the unlinked ListPart of corpus PR 2151 with its log 68582 (the part 68583 over a temporary table, OnOpenPage inserts R1, R2, R3 through its log and leaves Rec on R1; OnFindRecord, OnNextRecord and OnAfterGetRecord call the log; or the part 68591, the same with an OnAfterGetCurrRecord, which then reads the shown row again and runs its OnAfterGetCurrRecord), the part reads the new view from OnFindRecord('-') with no step back of OnNextRecord(-1): after a served open on a host with no row (the calls before it as no-row-host-unlinked-part-calls lists them; the part 68591: the filter alone), and on the Document host whose OnOpenPage inserts the row it stands on, alone or after a First on the part. The filter of any value on any field, the part's one filter in filter group 0 or none, the new view not empty and of R1, R2, R3 in order (corpus PR 2179 measures that the value makes no difference); the pages, the table and the whole log codeunit line for line (any object names), no extension or subscriber (al-vm pages/open/unlinked_part.rs). Every other filter landing of a list part keeps OnFindRecord('=><') and the step back.",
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
