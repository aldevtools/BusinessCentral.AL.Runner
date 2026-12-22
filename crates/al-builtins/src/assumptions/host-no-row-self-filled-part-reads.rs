HostNoRowSelfFilledPartReads => {
    id: "host-no-row-self-filled-part-reads",
    assumed: "The part of corpus PR 2072's cell (68773 over a temporary table, its OnOpenPage fills it through its log 68771) reads its rows as on a host that stands on a row, first asked `=>`, when its host shows no row: the log in the cell's mode FirstRow, so the part's OnOpenPage inserted R1, R2, R3 and left Rec on R1 by FindFirst, Rec on the first row of its view. Each on a host of the measured no-row hosts (a Card, Document or ListPlus host over a temporary table with a field HostNo and the part, with no trigger or only an empty OnOpenPage), at any OpenView of the test (no-row-host-unlinked-part-any-open; corpus PR 2187 measures this part and log on a first, second, with the log kept or taken, and third open on the Card, Document, ListPlus and empty-OnOpenPage Card hosts, each reading exactly as corpus PR 2179's part 67229 in the same cell, so the part's code is no deciding fact), the part landing as the host opens with no filter, in the primary key ascending; the pages, the table and the whole log codeunit line for line (any object names), no extension or subscriber (al-vm pages/open/unlinked_part.rs). After the served open the test's calls of no-row-host-unlinked-part-calls run as that entry says, its Close or OK right after the open or after the host's filter; every other call, sync or landing of the part is refused. An open of the part that is not served (another mode, OpenEdit or OpenNew where the host stands on no stored row, the measured OpenEdit switched to view included, or any other host that shows no row) may leave a log that differs from BC's (corpus PR 2187: a one-row open logs F:=>=Yes;R:R1;N:1=0;N:-1=0; before the next open's full read), so a later served open of that log, in the same test method or a later one for as long as the SingleInstance log lives, is refused, the log cleared between or not. Every other part on a host with no row keeps the no-row landing.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2072 (merged into corpus master as e5f2752, not in the pin yet; green on every BC version of its CI run 48528175352), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al: LT OFR Tests :989 HostNoRow_OpenView_PartFirstRow, the host 68779 :480 and the part 68773 :241. Corpus PR 2187 (merged into corpus master as b8189c8, not in the pin yet; green on every BC version of CI run 48979697523 on a8fd808, whose file it merged unchanged), tests/al-language/pages/onopenpage-moves-rec/NoRowHostPartLogs.al: LT NRP Tests :1450 OFR_Card_FirstOpen, :1465 _SecondOpen_NoClear, :1482 _SecondOpen_Clear, :1501 _ThirdOpen, :1522 _OneRowThenFirstRow_NoClear, the same on the Document (:1541), ListPlus (:1632) and empty-OnOpenPage Card (:1723) hosts, and the copy of corpus PR 2179's part in the same cells (:1814 - :2176).",
    awaiting: Awaiting {
        issues: &[10668],
        cases: &[
            r#"corpus-pr2072:"LT OFR Tests"/HostNoRow_OpenView_PartFirstRow"#,
            r#"corpus-pr2187:"LT NRP Tests"/OFR_Card_FirstOpen"#,
            r#"corpus-pr2187:"LT NRP Tests"/OFR_Card_SecondOpen_NoClear"#,
            r#"corpus-pr2187:"LT NRP Tests"/OFR_Doc_ThirdOpen"#,
            r#"corpus-pr2187:"LT NRP Tests"/OFR_ListPlus_SecondOpen_Clear"#,
            r#"corpus-pr2187:"LT NRP Tests"/OFR_CardOpen_FirstOpen"#,
            r#"corpus-pr2151:"LT OFR Tests"/OfrHostNoRow_OpenView_ThenHostFilter"#,
            r#"corpus-pr2231:"LT NCP Tests"/OFR_CardNoRow_HostFilter_Close"#,
        ],
        since: "2026-12-10",
    },
}
