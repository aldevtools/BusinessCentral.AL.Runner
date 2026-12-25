TaskCancelRolledBack => {
    id: "task-cancel-rolled-back",
    assumed: "A rollback takes a `TaskScheduler.CancelTask` back: a task that was committed before exists again. `TaskExists` answers true, its Scheduled Task row is there, and a later `CancelTask` removes it. Used only where the program asks for such a task by its id after the rollback (`TaskExists`, `CancelTask`, `SetTaskReady`). A cancellation that was committed and that the test runner's isolation takes back is not covered: it keeps main's answer.",
    tests: "No Microsoft test. InstallCompany_CancelRolledBack_RestoresInstalledTask and InstallDatabase_CancelRolledBack_RestoresInstalledTask of TestTaskInstallLifetime.al (corpus PR 1566): cancel, an error caught by asserterror, then TaskExists and the row. K05 and K05c of BgSessionMatrix.al (corpus PR 2471): the failed session's cancellation leaves the task, and K05c, the next test of that file that touches tasks, cancels it.",
    probe: "Corpus pull request 1566 (merged, not pinned yet), tests/al-language-onprem-dotnet/install-upgrade/task-lifetime/TestTaskInstallLifetime.al, and corpus pull request 2471 (merged, not pinned yet), tests/al-language/session-system/background-session/BgSessionMatrix.al.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr1566:"INST Task Lifetime Tests""#, r#"corpus-pr2471:"SES BgMx Tests""#],
        since: "2026-12-24",
    },
}
