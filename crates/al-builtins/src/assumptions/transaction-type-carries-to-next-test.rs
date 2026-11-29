TransactionTypeCarriesToNextTest => {
    id: "transaction-type-carries-to-next-test",
    assumed: "The type a test method that did not run to its end left (refused before or while it ran, a failure not trusted, a step of the test runner around it), when its reach can set the type or is not fully known, is the type the next test method of the codeunit starts with, as for a test that ran to its end (pinned: session-system/TxTypeNextTestMethod.al:22-145). Reading it is refused until a set that takes effect, but for a read that a local of the procedure saves and one set back after it uses, nothing else and no other read of the type in the procedure, each a statement of the procedure's own body (Microsoft's Library - Manufacturing.RefreshProdOrder): the read runs and is marked, and the set back, where a set takes effect (after a Commit, before any database call, with no rollback since the read; refused anywhere else), leaves the type not known again; and a write there runs at the type the runner holds and is marked (it rests on that test having left a type that writes; a later failure of the test is not trusted).",
    tests: "Microsoft's Tests-SCM tests that run Library - Manufacturing.RefreshProdOrder (it saves the type and sets it back) after a test method that did not run to its end. The outside reporter's repro (al-runner issue 8606).",
    probe: "Not written yet (requested 2026-11-29): a test method that sets Browse after a Commit and then fails, and the next test method reads the type at its start, saves it and sets it back after a Commit. The type after a test that ran to its end is pinned (corpus pull request 1488, TxTypeNextTestMethod.al TxN01 to TxN12).",
    awaiting: Awaiting {
        issues: &[8606],
        files: &["tests/al-language/session-system/TxTypeNextTestMethod.al::TxN13_StartsWithTheTypeAFailedTestLeft"],
        since: "2026-11-29",
    },
}
