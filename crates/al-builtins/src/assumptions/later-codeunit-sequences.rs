LaterCodeunitSequences => {
    id: "later-codeunit-sequences",
    assumed: "Runner codeunit 130450 (TestIsolation = Codeunit) after a test codeunit whose OnRun made a number sequence (own) and whose tests took numbers from it, restarted it or deleted it, then a rollback inside the run (an asserterror): the codeunits that run after it see that sequence as the OnRun left it, whatever its tests did to it (Next, Restart, Delete; al-vm `baseline.rs` `carry_numbers_taken`, cells N1-N3). Every NumberSequence call of a later codeunit on such a sequence passes through this entry (`Baseline::later_codeunit_sequences`, marked by `Session::restore_baseline`). Not covered, and kept as main answers: every sequence the install code made (older), including a Delete after numbers were taken (cells O3, O4, M1: the codeunit's own later tests are refused on it), a sequence restarted and deleted, a sequence the OnRun changed, a sequence made by an earlier codeunit under Disabled isolation, Range, Insert of a deleted name by the later codeunit, TestIsolation = Function, CompanyWide = false.",
    tests: "No Microsoft test.",
    probe: "Branch probe-numseq-later-codeunit of the corpus repo (head 848238011), tests/al-language/codeunits/run-onrun/SeqLaterCodeunitCodeunit.al, cells N1-N3 (and O1-O4, M1, U1, which this entry does not serve) read by the codeunit NSQ Reader (Current and Next); measured on a local BC of each of the three supported majors with the same values. Open corpus pull request 2429 (draft), codeunits 96350-96374; the reader is \"NSQ Reader\" (96372, A_Current and B_Next). The shape of the own sequences is also measured by corpus pull request 2065 (merged, not yet pinned), tests/al-language/codeunits/run-onrun/SeqRestartRollback.al, \"LT SRB Reader\" A_LaterCodeunitCurrent.",
    awaiting: Awaiting {
        issues: &[10496],
        cases: &[r#"corpus-pr2429:"NSQ Reader""#],
        since: "2026-12-21",
    },
}
