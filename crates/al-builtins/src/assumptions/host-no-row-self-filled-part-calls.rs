HostNoRowSelfFilledPartCalls => {
    id: "host-no-row-self-filled-part-calls",
    assumed: "After a served open of corpus PR 2072's part (host-no-row-self-filled-part-reads), the landings corpus PR 2151 measures after that cell's open: the part's Filter.SetFilter reads the new view from OnFindRecord('-') with no step back; its SetCurrentKey on the primary key reads the whole view again from '-' (R1); its Ascending(false) reads it from '-' downwards (R3); the host's Filter.SetFilter reads nothing in the part, which keeps R1; after each, and alone, the part's First answers Yes and reads nothing. Their other values, fields and orders after the open run under no-row-host-unlinked-part-calls, which also lists the calls let through after the open; every other call after it is refused (al-vm pages/open/unlinked_part.rs).",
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
