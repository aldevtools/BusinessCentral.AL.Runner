HostNoRowSelfFilledPartReads => {
    id: "host-no-row-self-filled-part-reads",
    assumed: "The part of corpus PR 2072's cell (68773 over a temporary table, its OnOpenPage fills it through its log 68771) reads its rows as on a host that stands on a row when its host shows no row: the log in the cell's mode FirstRow, so the part's OnOpenPage inserted R1, R2, R3 and left Rec on R1 by FindFirst, Rec on the first row of its view. Each on a host of the measured no-row hosts (a Card, Document or ListPlus host over a temporary table with a field HostNo and the part, with no trigger or only an empty OnOpenPage), at any OpenView of the test (no-row-host-unlinked-part-any-open), the part landing as the host opens with no filter, in the primary key ascending; the pages, the table and the whole log codeunit line for line (any object names), no extension or subscriber (al-vm pages/open/unlinked_part.rs). After the served open the test's calls of no-row-host-unlinked-part-calls run as that entry says, its Close or OK right after the open or after the host's filter; every other call, sync or landing of the part is refused. Every other part on a host with no row keeps the no-row landing.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2072 (merged into corpus master as e5f2752, not in the pin yet; green on every BC version of its CI run 48528175352), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al: LT OFR Tests :989 HostNoRow_OpenView_PartFirstRow, the host 68779 :480 and the part 68773 :241.",
    awaiting: Awaiting {
        issues: &[10668],
        cases: &[r#"corpus-pr2072:"LT OFR Tests"/HostNoRow_OpenView_PartFirstRow"#],
        since: "2026-12-10",
    },
}
