NoRowHostUnlinkedPartClose => {
    id: "no-row-host-unlinked-part-close",
    assumed: "The unlinked parts of corpus PR 2182 with their log 84181 (the self-filled part 84182, as 67229 of corpus PR 2179, and the stored part 84183 over R1, R2, R3, as 67230) read on a host that shows no row as on a host that stands on a row, at any OpenView of the test, and the test's calls after that open answer as corpus PR 2179 measures them (no-row-host-unlinked-part-any-open, no-row-host-unlinked-part-calls): the self-filled part after the call cells of NoRowHostCalls.al, the call sequence, one call (the part's filter, First, Next, Last, Previous on the first row, GoToKey, SetCurrentKey then Last, Ascending(false), the host's filter) and two (the part's filter then Next or Last; Next or Last then the filter); the stored part after the call sequence and one call. The host's Close, or its OK and the Invoke of that action, after any start of those lists, runs the part's OnAfterGetRecord on the row it stands on exactly when OnAfterGetRecord ran for another row last: the last row of the view after the part's latest filter, SetCurrentKey or Ascending(false), or the first after the open alone (First, Next, Last, Previous, GoToKey and the host's filter read nothing). So does the end of the test method that leaves the host open, a local TestPage, after the part's filter or no call; after other calls the end of the test keeps main's path and reads nothing. The pages, the table and the whole log codeunit line for line (any object names), no extension or subscriber (al-vm pages/open/unlinked_part.rs). A Close or OK after a write to the store is refused; other parts keep main's Close and OK (no-row-host-unlinked-part-calls).",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2182 (merged into corpus master as 692b33c, not in the pin yet; green on every BC version of CI run 49151498862 on 6b64b34, 102 of 102 tests, whose file it merged unchanged), tests/al-language/pages/onopenpage-moves-rec/NoRowHostClose.al: LT NCL Tests :1506 - :1899 (the call cells), :1924 - :2350 (the call sequence after a served and a first open on every host), :2396 - :4050 (one call, then Close or OK, on every host), :4075 - :4156 (two calls); LT NCL Scope Tests :4224 (B1, the end of the test after the part's filter, `A1:end;R:R2;`) and :4247 (B2, after no call). The cells that decide the rule: :2465 First and :2585 SetCurrentKey then Last (`''`), :4075 the filter then Next (`''`) against :4102 Next then the filter (`R:R2;`), :4156 Last then the filter 'R1|R2' (`R:R1;`), :1667 the filter 'R2' then First (`''`).",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2182:"LT NCL Tests"/CardNoRow_ThenPartFilterR2Only_Close"#,
            r#"corpus-pr2182:"LT NCL Tests"/CardNoRow_ThenCallSequence_Close"#,
            r#"corpus-pr2182:"LT NCL Tests"/CardStored_ThenCallSequence_Close"#,
            r#"corpus-pr2182:"LT NCL Tests"/CardNoRow_First_Close"#,
            r#"corpus-pr2182:"LT NCL Tests"/CardNoRow_SetCurrentKeyThenLast_Close"#,
            r#"corpus-pr2182:"LT NCL Tests"/CardNoRow_Next_OK"#,
            r#"corpus-pr2182:"LT NCL Tests"/CardNoRow_FilterThenNext_Close"#,
            r#"corpus-pr2182:"LT NCL Tests"/CardNoRow_NextThenFilter_Close"#,
            r#"corpus-pr2182:"LT NCL Tests"/CardNoRow_LastThenFilterStays_Close"#,
            r#"corpus-pr2182:"LT NCL Scope Tests"/B1_LogAfterA1"#,
            r#"corpus-pr2182:"LT NCL Scope Tests"/B2_LogAfterA2"#,
        ],
        since: "2026-12-12",
    },
}
