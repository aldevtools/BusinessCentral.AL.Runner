AutorollbackCommitErrorCode => {
    id: "autorollback-commit-error-code",
    assumed: "The error of a Commit that TransactionModel AutoRollback refuses (\"Tests cannot call the Commit function if TransactionModel property is set to AutoRollback.\") has the code TestExplicitCommitNotAllowed, which GetLastErrorCode answers: with nothing written, after a plain Insert, with a duplicate-key Insert error still deferred, with the error of a Date outside the SQL datetime range still deferred, with the Commit in a callee, in a CommitBehavior Error callee, in a TryFunction and in Codeunit.Run (both return false). Marked where GetLastErrorCode reads it; a test that reads only its text stays clean.",
    tests: "al-runner issue 10317 (the Commit cells of the reporter's TransactionModel table).",
    probe: "Corpus pull request 1955 (open): tests/al-language/record/duplicate-insert/Y7407DuplicateInsertBuffer.al:517-542 (the Commit after a deferred duplicate raises this text and code, and no row stays) and :545-682 (the same text and code with nothing written, after a plain Insert, from a callee, from a CommitBehavior Error callee, with a year-1700 Date deferred, in a TryFunction and in Codeunit.Run), the same on the three BC majors the corpus CI runs, in a local observation (2026-12-05).",
    awaiting: Awaiting {
        issues: &[10317],
        cases: &[
            r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_DupThenCommit"#,
            r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_NothingWrittenThenCommit"#,
            r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_PlainInsertThenCommit"#,
            r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_PlainInsertThenCommitInCallee"#,
            r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_PlainInsertThenCommitUnderErrorBehavior"#,
            r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_SqlRangeDateThenCommit"#,
            r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_CommitInTryFunction"#,
            r#"corpus-pr1955:"LT DB Duplicate Buffer"/TxAutoRollback_CommitInCodeunitRun"#,
        ],
        since: "2026-12-04",
    },
}
