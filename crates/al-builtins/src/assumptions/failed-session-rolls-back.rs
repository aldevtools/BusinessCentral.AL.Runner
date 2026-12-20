FailedSessionRollsBack => {
    id: "failed-session-rolls-back",
    assumed: "Under Disabled test isolation, a session `StartSession` started that fails with an `Error` of a literal text rolls back its writes since its last Commit and keeps what it committed; the starting session sees no error. Served for a call with no Timeout and a Record handed over with no temporary table, filter or mark, whose session wrote with one of Insert, Modify or Delete (one kind only) into one table, made at most one Commit and changed no isolated storage and no number sequence. A failure with an error the platform raised, an error of a Label text, writes of two kinds or to two tables, a ModifyAll or another bulk write, a RecordRef write, more than one Commit, a Timeout, no Record, or a starter that holds a write of its own keeps today's refusal. The majors that measured it are in `al_version::failed_session_rollback_measured`; the oldest major has no reading (its corpus harness refuses StartSession in a test), and a major not measured inherits the nearest measured one.",
    tests: "No Microsoft test: al-runner issue 10993 (an outside reporter's repro). Measured cells BR03 (Insert, Error: no row), BR04 (Insert A, Commit, Insert B, Error: A kept, B gone), BR05 (Modify of a committed row, Error: the starter's value) and BR06 (Delete of a committed row, Error: the row is back) on a local BC of each measured major (`al_version::failed_session_rollback_measured`), the same on both.",
    probe: "Merged corpus pull request 2399 (not pinned yet), tests/al-language/session-system/background-session/BgSessionRollback.al, tests BR03_StartSession_InsertThenError_RowAfterSession, BR04_StartSession_InsertCommitInsertThenError_RowsAfterSession, BR05_StartSession_ModifyThenError_ValueAfterSession and BR06_StartSession_DeleteThenError_RowAfterSession.",
    awaiting: Awaiting {
        issues: &[10993],
        cases: &[r#"corpus-pr2399:"SES BgRollback Tests""#],
        since: "2026-12-20",
    },
}
