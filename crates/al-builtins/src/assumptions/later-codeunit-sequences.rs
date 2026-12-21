LaterCodeunitSequences => {
    id: "later-codeunit-sequences",
    assumed: "Runner codeunit 130450 (TestIsolation = Codeunit) after a test codeunit whose tests took numbers from a number sequence, restarted it or deleted it, then a rollback inside the run (an asserterror): the codeunits that run after it see a sequence the codeunit's own OnRun made (not in the state the OnRun started from) as OnRun left it, whatever its tests did to it (Next, Restart, Delete; own sequences). A sequence of the state the OnRun started from (older, such as one the install code made), untouched by the OnRun, keeps the numbers its tests took before a Restart or Delete, and that step and what came after it are undone; a Delete is seen as a Restart is (al-vm `baseline.rs` `carry_numbers_taken`). Every NumberSequence call of a later codeunit on such a sequence passes through this entry (`Baseline::later_codeunit_sequences`, marked by `Session::restore_baseline`). Not covered, and kept as main answers: a sequence restarted and deleted, an older sequence the OnRun changed, a sequence made by an earlier codeunit under Disabled isolation, Range, Insert of a deleted name by the later codeunit, TestIsolation = Function, CompanyWide = false.",
    tests: "No Microsoft test.",
    probe: "Branch probe-numseq-later-codeunit of the corpus repo (head 848238011), tests/al-language/codeunits/run-onrun/SeqLaterCodeunitCodeunit.al, cells O1-O4, N1-N3, M1, U1 read by the codeunit NSQ Reader (Current and Next); measured on a local BC of each of the three supported majors with the same values. Open corpus pull request 2429 (draft), codeunits 96350-96374; the reader is \"NSQ Reader\" (96372, A_Current and B_Next). The shape of the own sequences is also measured by corpus pull request 2065 (merged, not yet pinned), tests/al-language/codeunits/run-onrun/SeqRestartRollback.al, \"LT SRB Reader\" A_LaterCodeunitCurrent.",
    awaiting: Awaiting {
        issues: &[10496],
        cases: &[r#"corpus-pr2429:"NSQ Reader""#],
        since: "2026-12-21",
    },
}
