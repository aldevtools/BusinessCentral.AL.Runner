PartViewKeptAtHostMove => {
    id: "part-view-kept-at-host-move",
    assumed: "A TestPage GoToRecord of a Card host onto the row it stands on, when that row is not the first of the view and the view is not of exactly two rows, shows the part what the two-row view shows (al-vm pages/part_kept_view.rs `goto_walk_reads_parts`): BC reads the first row's OnAfterGetRecord once more and walks the host's rows from the first to that row, the part following each; so does the first GoToRecord from the first row to a later one. Only on the probe's card and logging card with OnAfterGetCurrRecord and their temporary part, line for line, on the trapped route, with the host's view in its primary key, ascending, without MarkedOnly, after the host's field and no other call.",
    tests: "No Microsoft test run on BC for this shape here; the probe measures it on every version CI pins.",
    probe: "Corpus PR 2673 (merged, not yet in the runner's pin), tests/al-language/pages/parts/PartRefillCurrRec.al (codeunit 91152 \"PG PRC Tests\"): the GoToRecordAgain_ cells on views of 1, 2, 3 and 25 rows.",
    awaiting: Awaiting {
        issues: &[10255],
        cases: &[r#"corpus-pr2673:"PG PRC Tests""#],
        since: "2026-12-24",
    },
}
