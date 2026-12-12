UnlinkedPartFilterLandsAtStart => {
    id: "unlinked-part-filter-lands-at-start",
    assumed: "After the test's Filter.SetFilter on the unlinked ListPart 68789 of corpus PR 2107 with its log 68788 (over a temporary table, OnOpenPage inserts R1, R2, R3 through its log and leaves Rec on R1; OnFindRecord, OnNextRecord and OnAfterGetRecord call the log), the part reads the new view from OnFindRecord('-') with no step back of OnNextRecord(-1): after a served open on a host with no row (the calls before it as no-row-host-unlinked-part-calls lists them), and on the Document host whose OnOpenPage inserts the row it stands on, alone or after a First on the part. The filter of any value on any field, the part's one filter in filter group 0 or none, the new view not empty and of R1, R2, R3 in order (corpus PR 2179 measures that the value makes no difference); the pages, the table and the whole log codeunit line for line (any object names), no extension or subscriber (al-vm pages/open/unlinked_part.rs). Every other filter landing of a list part keeps OnFindRecord('=><') and the step back.",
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
