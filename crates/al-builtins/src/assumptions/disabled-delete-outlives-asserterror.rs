DisabledDeleteOutlivesAsserterror => {
    id: "disabled-delete-outlives-asserterror",
    assumed: "In a test of a codeunit under RequiredTestIsolation = Disabled that BC's test runner hub runs, a `NumberSequence.Delete` made before the test's transaction reached a table stands after an asserterror rolled the transaction back: the sequence is missing in the rest of the test and in the later tests of the codeunit. The shape (al-vm `sequence_start/tx_changes.rs` `disabled_step_fate`): TransactionModel AutoCommit; the test before it wrote a row (a `CompanyName` call that a subscriber of any app makes inside that write counts with the write) and called Commit(); one sequence of the session company, not inserted by the codeunit's tests, that the transaction deletes once and changes no other way (the calls before the Delete are free, as nothing they do outlives it); only `Exists` calls on it after the Delete; no Page or TestPage call; a Record write after the Delete; then an asserterror of an `Error` with a literal text. Under Codeunit isolation the same steps bring the sequence back (`later-codeunit-sequences`). Not served, so main's refusal of the later calls on the sequence stays: a Restart, a Delete and Insert, no write before the asserterror, a write or read before the Delete, a sequence made with CompanySpecific = false, another error or another rollback, a test runner codeunit with TestIsolation = Disabled.",
    tests: "No Microsoft test. Measured by the corpus pull request's CI on the middle and the newest supported major, the same on both; on the oldest the codeunit runs under Codeunit isolation and the cell is left out.",
    probe: "Corpus pull request 2429 (merged, not pinned yet), tests/al-language/codeunits/run-onrun/SeqLaterCodeunitCodeunit.al, cell X3 (codeunit 96368), read by its own B_Act and C_Report.",
    awaiting: Awaiting {
        issues: &[10496],
        cases: &[r#"corpus-pr2429:"NSQ X3"/B_Act"#, r#"corpus-pr2429:"NSQ X3"/C_Report"#],
        since: "2026-12-23",
    },
}
