AutorollbackCommitErrorCode => {
    id: "autorollback-commit-error-code",
    assumed: "The error of a Commit that TransactionModel AutoRollback refuses (\"Tests cannot call the Commit function if TransactionModel property is set to AutoRollback.\") has the code TestExplicitCommitNotAllowed, which GetLastErrorCode answers. Marked where GetLastErrorCode reads it; a test that reads only its text stays clean. The Commit raises it before any other check of the transaction, so a duplicate-key Insert whose error is still deferred does not change it.",
    tests: "al-runner issue 10317 (the Commit cells of the reporter's TransactionModel table).",
    probe: "Corpus pull request 1955 (open, CI green): tests/al-language/record/duplicate-insert/Y7407DuplicateInsertBuffer.al:514-540 (the Commit after a deferred duplicate raises this text and code, and no row stays), the same on BC 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[10317],
        cases: &[r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_DupThenCommit"#],
        since: "2026-12-04",
    },
}
