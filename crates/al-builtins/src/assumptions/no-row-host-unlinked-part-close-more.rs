NoRowHostUnlinkedPartCloseMore => {
    id: "no-row-host-unlinked-part-close-more",
    assumed: "After a served open on a host that shows no row (no-row-host-unlinked-part-any-open), the host's Close, or its OK and the Invoke of that action, runs the part's OnAfterGetRecord on the row it stands on exactly when OnAfterGetRecord ran for another row last, as no-row-host-unlinked-part-close says for the parts of corpus PR 2182, after these calls (each answering as no-row-host-unlinked-part-calls and the parts' own call assumptions say): on the self-filled unlinked parts of no-row-host-unlinked-part-close-kinds, the part's Filter.SetFilter of any value then First, SetCurrentKey then First, Ascending(false) then First, the host's Filter.SetFilter then First, and Next then the part's filter; on the part of corpus PR 2151 with an OnAfterGetCurrRecord (68591 with its log 68582), the part's Filter.SetFilter of any value on any field; on the stored part 68793 over R1, R2, R3 with the log 68788, 68582 or 67228, each start of First, Next, Last, Previous, GoToKey, the part's filter, First. On every host of the no-row hosts (corpus PR 2182 measures the rule on the Card, Document, ListPlus and empty-OnOpenPage Card hosts; corpus PR 2179 Next then the part's filter on each of them; corpus PR 2238 these parts and calls on the Card host). The pages, the table and the whole log codeunit line for line (any object names), no extension or subscriber (al-vm pages/open/unlinked_part.rs). The end of the test after these calls, and the Close after other calls, keep main's path and read nothing.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2238 (open, ready for review, not merged; observed at cdf8fef, CI run 49175678617, the 98 cells of codeunit 82109 the same on every BC version of it; asserted at 182f8586: CI run 49182197455 green on every BC version, codeunit 82109 98 of 98 tests on each; the lines are 182f8586's), tests/al-language/pages/onopenpage-moves-rec/NoRowHostCloseMoreCalls.al: LT NCQ Tests, the Close cells on the Card host with no row, each with its OK cell next: the self-filled parts OFR :1569 - :1889, NRH :1953 - :2273, NRX :2337 - :2657, NRC :2721 - :3041 (the filter 'R2..R3' then First `R:R2;`, 'R2' then First `''`, SetCurrentKey then First `R:R1;`, Ascending(false) then First `R:R3;`, the host's filter then First `''`, Next then the filter `R:R2;`); the stored parts NRH :3105 - :3591, NRX :3707 - :4193, NRC :4309 - :4795 (First `''`, then Next `R:R2;`, Last `R:R3;`, Previous, GoToKey, the filter and First `R:R2;`); the part with an OnAfterGetCurrRecord :4911 - :5063 (no call, the filter 'R2..R3', 'R1|R2', on Name, each `''`). Next then the part's filter on the other hosts: corpus PR 2179 (merged as df927f4), NoRowHostCalls.al:1961, :2089, :2217, :2345 (`pre_close` `R:R2;`).",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2238:"LT NCQ Tests"/OFR_CardNoRow_PartFilterMovesThenFirst_Close"#,
            r#"corpus-pr2238:"LT NCQ Tests"/NRH_CardNoRow_CurrentKeyThenFirst_Close"#,
            r#"corpus-pr2238:"LT NCQ Tests"/NRX_CardNoRow_DescendingThenFirst_OK"#,
            r#"corpus-pr2238:"LT NCQ Tests"/NRC_CardNoRow_NextThenPartFilter_Close"#,
            r#"corpus-pr2238:"LT NCQ Tests"/NRHStored_CardNoRow_Sequence3_Close"#,
            r#"corpus-pr2238:"LT NCQ Tests"/NRCStored_CardNoRow_Sequence5_OK"#,
            r#"corpus-pr2238:"LT NCQ Tests"/NRXCur_CardNoRow_PartFilterMoves_Close"#,
        ],
        since: "2026-12-14",
    },
}
