AutorollbackEndDropsDeferredDuplicate => {
    id: "autorollback-end-drops-deferred-duplicate",
    assumed: "A test method with TransactionModel AutoRollback, run under TestIsolation Codeunit or Function, that ends without an error while the error of a duplicate-key Insert is still deferred (also after a Commit that CommitBehavior Ignore ignored) passes: the runner rolls the test back, the duplicate's error is never raised, and the next test does not find the row. Not covered, and refused as before: an AutoRollback test that ends while the deferred error is of a value its SQL column cannot hold, and TestIsolation Disabled.",
    tests: "al-runner issue 10317: the reporter's R1_AutoRollback passes on Business Central 28.4 (two runs).",
    probe: "Corpus pull request 1955 (open, CI green): tests/al-language/record/duplicate-insert/Y7407DuplicateInsertBuffer.al:456-484 (the test passes, the next test finds no row) and :572-602 (the same after an ignored Commit), and tests/al-language-isolation-probe/src/IsolProbeFixture.Codeunit.al:190-208 (T14, T15) under Test Runner - Isol. Codeunit and Isol. Function; the same on the three BC majors the corpus CI runs.",
    awaiting: Awaiting {
        issues: &[10317],
        cases: &[r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_DupAtEnd_TestPasses"#, r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_DupAtEnd_NextTestFindsNoRow"#, r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_DupThenIgnoredCommitAtEnd_TestPasses"#, r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_DupThenIgnoredCommitAtEnd_NextTestFindsNoRow"#, r#"corpus-pr1955:"Isol Probe Fixture"/T14_AutoRollbackEndsWithDeferredDuplicateInsert"#, r#"corpus-pr1955:"Isol Probe Fixture"/T15_RowOfT14IsGone"#],
        since: "2026-12-04",
    },
}
