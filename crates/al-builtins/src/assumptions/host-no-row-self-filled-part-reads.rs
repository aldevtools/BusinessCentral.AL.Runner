HostNoRowSelfFilledPartReads => {
    id: "host-no-row-self-filled-part-reads",
    assumed: "The part of corpus PR 2072's cell reads its rows as on a host that stands on a row when its host shows no row: the Card host with no trigger over a temporary table, opened with the test's OpenView as the variable's second open, after a first OpenView the test closed with no other call in the same test method (:995-998), and its unlinked ListPart over a temporary table (both pages' layout, triggers, globals and procedures), the part's table and the whole log codeunit its triggers call (its SingleInstance, globals and procedures with their signatures), all line for line as the cell's (any object names); the log in the cell's mode FirstRow, so the part's OnOpenPage inserted R1, R2, R3 and left Rec on R1 by FindFirst; the part landing as the host opens, Rec on the first row of its view in the primary key ascending, no filter, no extension or subscriber (al-vm pages/open/unlinked_part.rs). Every other part on a host with no row, the host's first or third open, a reopen after other calls or after an OpenEdit switched to view, keep the no-row landing. After the served open, the test's first calls corpus PR 2151 measured run under host-no-row-self-filled-part-calls; every other call of the test on the host or the part but a value read, every other landing of the part, and every call after a write to the store are refused.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2072 (merged into corpus master as e5f2752, not in the pin yet; green on every BC version of its CI run 48528175352), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al: LT OFR Tests :989 HostNoRow_OpenView_PartFirstRow, the host 68779 :480 and the part 68773 :241.",
    awaiting: Awaiting {
        issues: &[10668],
        cases: &[r#"corpus-pr2072:"LT OFR Tests"/HostNoRow_OpenView_PartFirstRow"#],
        since: "2026-12-10",
    },
}
