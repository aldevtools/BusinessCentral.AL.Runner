NoRowHostUnlinkedPartCloseKinds => {
    id: "no-row-host-unlinked-part-close-kinds",
    assumed: "The self-filled unlinked parts of corpus PRs 2072 (68773 with its log 68771 in mode FirstRow), 2107 (68789 with 68788), 2151 (68583 with 68582) and 2179 (67229 with 67228), after a served open on a host that shows no row (no-row-host-unlinked-part-any-open) and then the part's Filter.SetFilter of any value on any field, First, Next, Last, Previous on the first row, SetCurrentKey then Last, Ascending(false), the host's Filter.SetFilter, or First then the part's filter (each answering as no-row-host-unlinked-part-calls and the parts' own call assumptions say): the host's Close, or its OK and the Invoke of that action, runs the part's OnAfterGetRecord on the row it stands on exactly when OnAfterGetRecord ran for another row last, as no-row-host-unlinked-part-close says for the parts of corpus PR 2182. So does the end of the test method that leaves the host open, a local TestPage, after the part's filter, First, Next, Last, or First then the part's filter. On every host of the no-row hosts (corpus PR 2182 measures the rule on the Card, Document, ListPlus and empty-OnOpenPage Card hosts; corpus PR 2231 these parts on the Card host). The pages, the table and the whole log codeunit line for line (any object names), no extension or subscriber (al-vm pages/open/unlinked_part.rs). After no call they read nothing, as on main's path, which they keep. After the further calls of no-row-host-unlinked-part-close-more (corpus PR 2238), on these parts, the part with an OnAfterGetCurrRecord (68591) and the stored parts, the Close and OK read as it says; after other calls the Close, OK and end of the test keep main's path and read nothing.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2231 (merged into corpus master as 27139c2, not in the pin yet, with 71be826's file unchanged; asserted at 71be826: CI run 49162274772 green on every BC version, codeunit 84201 320 of 320 tests on each; the lines are 71be826's), tests/al-language/pages/onopenpage-moves-rec/NoRowHostClosePartKinds.al: LT NCP Tests, the Close and OK cells on the Card host with no row, OFR :1472 - :2146, NRH :2880 - :3554, NRX :4288 - :4962, NRC :5696 - :6370 (no call `''`, as on main's path; the filter 'R2..R3' `R:R2;`, 'R1|R2' `R:R1;`, on Name `R:R2;`; First `''`; Next `R:R2;`; Last `R:R3;`; Previous `''`; SetCurrentKey then Last `''`; Ascending(false) `R:R3;`; the host's filter `''`; First then the filter `R:R2;`; the OK as the Close), and the end-of-test pairs Scope_..._A and _B, OFR :7104 - :7269, NRH :7452 - :7617, NRX :7800 - :7965, NRC :8148 - :8313 (`A:end;` then the Close's log).",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2231:"LT NCP Tests"/OFR_CardNoRow_PartFilterMoves_Close"#,
            r#"corpus-pr2231:"LT NCP Tests"/OFR_CardNoRow_First_Close"#,
            r#"corpus-pr2231:"LT NCP Tests"/NRH_CardNoRow_Next_Close"#,
            r#"corpus-pr2231:"LT NCP Tests"/NRH_CardNoRow_PartFilterStays_OK"#,
            r#"corpus-pr2231:"LT NCP Tests"/NRX_CardNoRow_Descending_Close"#,
            r#"corpus-pr2231:"LT NCP Tests"/NRX_CardNoRow_FirstThenPartFilter_Close"#,
            r#"corpus-pr2231:"LT NCP Tests"/NRC_CardNoRow_SetCurrentKeyThenLast_Close"#,
            r#"corpus-pr2231:"LT NCP Tests"/NRC_CardNoRow_HostFilter_OK"#,
            r#"corpus-pr2231:"LT NCP Tests"/Scope_NRH_CardNoRow_PartFilterMoves_B"#,
        ],
        since: "2026-12-13",
    },
}
