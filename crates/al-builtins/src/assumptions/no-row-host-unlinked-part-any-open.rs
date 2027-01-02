NoRowHostUnlinkedPartAnyOpen => {
    id: "no-row-host-unlinked-part-any-open",
    assumed: "An unlinked ListPart of a measured kind reads its rows on a host that shows no row as on a host that stands on a row, whichever measured host it stands on and whichever open of the host it is: a Card, Document or ListPlus host over a temporary table with a field HostNo and the part, with no trigger or only an empty OnOpenPage, opened with the test's own OpenView (a first open of the page objects in the session, each open of OpenView, Close, OpenView with or without the log cleared between, a third open, an open after an earlier one that read the part, called it or was an OpenEdit switched to view, in any test codeunit). The parts: corpus PR 2179's self-filled part 67229 with its log 67228 (R1, R2, R3 and FindFirst; with the log's OneRow R1 alone and no find, F:=>=Yes;R:R1;N:1=0;N:-1=0;) and its stored part 67230 over R1, R2, R3 (from '=><'), and the parts of corpus PRs 2072, 2107 and 2151 (their own assumptions), all line for line with their table and log (any object names), the part landing as the host opens with no filter in the primary key ascending (al-vm pages/open/unlinked_part.rs). An open of such a part that is not served (another mode, OpenEdit or OpenNew where the host stands on no stored row, or any other host that shows no row) may leave a log that differs from BC's (corpus PR 2187: a OneRow open logs F:=>=Yes;R:R1;N:1=0;N:-1=0; before the FirstRow open's full read), so a later served open of that log, and every later call, landing, Close or OK that would run the part code of a host still open on it, is refused, in the same test method or a later one for as long as the SingleInstance log lives, the log cleared between or not. That holds after the OpenEdit switched to view too, although BC reads the later open as always: the runner's View action logs nothing where BC logs F:==Yes;R:R1; (NoRowHostCalls.al:1990). Corpus PR 2187 measures the 2072 part on each of these opens and hosts: it reads exactly as part 67229 in the same cell, so the part's code is no deciding fact. Every other part, host, route (OpenEdit, OpenNew, Trap, RunModal), host with a row, row or key keeps main's no-row landing.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2179 (merged into corpus master as df927f4, not in the pin yet; its round 3 green on every BC version of CI run 48949382109), tests/al-language/pages/onopenpage-moves-rec/NoRowHostCalls.al: LT NRC Tests :1887 - :1990 (Card), :2015 - :2118 (Document), :2143 - :2246 (ListPlus), :2271 - :2374 (Card with an empty OnOpenPage), :2399 - :2507 (the stored part), :2533 CardNoRow_FirstOpenOneRowMode; NoRowHostAcrossCodeunits.al :191 and :239 (the first open in either of two test codeunits). Corpus PR 2187 (merged into corpus master as b8189c8, not in the pin yet; green on every BC version of CI run 48979697523 on a8fd808, whose file it merged unchanged), NoRowHostPartLogs.al: LT NRP Tests :1450 - :1795 (PR 2072's part on the four hosts and five histories) against :1814 - :2176 (a copy of part 67229 in the same cells), :1522 (a OneRow open, then a FirstRow open of the same log).",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_SingleOpenView"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_OpenCloseOpen_NoClear"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_ThirdOpen"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_EarlierOpenReadsPart"#,
            r#"corpus-pr2179:"LT NRC Tests"/DocNoRow_SingleOpenView"#,
            r#"corpus-pr2179:"LT NRC Tests"/ListPlusNoRow_SingleOpenView"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardOpenNoRow_SingleOpenView"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardStored_SingleOpenView"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_FirstOpenOneRowMode"#,
            r#"corpus-pr2187:"LT NRP Tests"/OFR_Card_ThirdOpen"#,
            r#"corpus-pr2187:"LT NRP Tests"/NRC_Card_ThirdOpen"#,
        ],
        since: "2026-12-12",
    },
}
