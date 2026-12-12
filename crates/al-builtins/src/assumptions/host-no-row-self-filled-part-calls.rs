HostNoRowSelfFilledPartCalls => {
    id: "host-no-row-self-filled-part-calls",
    assumed: "After the served open of corpus PR 2072's cell (assumption host-no-row-self-filled-part-reads: the Card host 68779 with no trigger and no row, its unlinked self-filled ListPart 68773, the log in mode FirstRow, the part on R1), the test's first call on the host or its parts answers as corpus PR 2151 measured it: the part's Filter.SetFilter(\"No.\", 'R2..R3') or ('R2') reads the new view from OnFindRecord('-') with no step back and shows R2; its Filter.SetCurrentKey(\"No.\") reads the whole view again from '-' and shows R1; its Filter.Ascending(false) reads it from '-' in descending order, R3 down, and shows R3; the host's Filter.SetFilter(\"No.\", 'H') reads nothing in the part, which stays on R1 (the host's one filter, in filter group 0: another field, another text or a cleared filter is not measured). After each, and alone, the part's First answers Yes, reads nothing and leaves the row shown. The filters as SetFilter sets them (another text is not measured); the pages, table and log line for line as the cell's (al-vm pages/open/unlinked_part.rs). Calls that only read the host or the part take no step. Every other call after that open, a second call after one of these but First, and every sync or landing of the part no cell measures are refused.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2151 (merged into corpus master as 6bf578b, not in the pin yet; its round 3 asserted these cells at a8a1b2c0, CI run 48792215340), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al: LT OFR Tests :1293 OfrHostNoRow_OpenView_ThenSetFilterRange, :1326 _ThenSetFilterOne, :1359 _ThenSetCurrentKey, :1392 _ThenDescending, :1425 _ThenHostFilter, :1458 _ThenFirst.",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2151:"LT OFR Tests"/OfrHostNoRow_OpenView_ThenSetFilterRange"#,
            r#"corpus-pr2151:"LT OFR Tests"/OfrHostNoRow_OpenView_ThenSetFilterOne"#,
            r#"corpus-pr2151:"LT OFR Tests"/OfrHostNoRow_OpenView_ThenSetCurrentKey"#,
            r#"corpus-pr2151:"LT OFR Tests"/OfrHostNoRow_OpenView_ThenDescending"#,
            r#"corpus-pr2151:"LT OFR Tests"/OfrHostNoRow_OpenView_ThenHostFilter"#,
            r#"corpus-pr2151:"LT OFR Tests"/OfrHostNoRow_OpenView_ThenFirst"#,
        ],
        since: "2026-12-11",
    },
}
