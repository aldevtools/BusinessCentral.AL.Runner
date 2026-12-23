ModuleInfoReadAfterFailedLookup => {
    id: "module-info-read-after-failed-lookup",
    assumed: "A member read of a `ModuleInfo` that a `GetModuleInfo` with an id that is not installed left behind, in the boolean or the statement form, also in a variable that held a module before and in every copy of it, raises 'Unexpected CLR exception thrown.: System.NullReferenceException: Object reference not set to an instance of an object.', which neither `asserterror`, a TryFunction nor `Codeunit.Run` catches (al-builtins moduleinfo.rs). The statement form leaves that state also when a TryFunction, `asserterror` or a guarded `Codeunit.Run` traps its error. At other boundaries: a session `StartSession` started with no Timeout ends with it as with an Error literal, the starting session goes on with no last error and what the session wrote since its last Commit is gone (bgsession.rs); a page background task (RunPageBackgroundTask with and without completion triggers, EnqueueBackgroundTask) passes it to the test and raises no OnPageBackgroundTaskError; an isolated event does not contain it, so the publisher fails and later subscribers do not run; a test that fails by it under AutoCommit leaves a number sequence as one that fails by Error.",
    tests: "Outside reporter (al-runner issue 10271, SShadowS): the error on a local BC, through the test runner and through Codeunit.Run from a web-service session.",
    probe: "Corpus master, merged but not pinned (corpus PR 1945, tests/al-language/session-system/ModuleInfoEmpty.al): the reading shapes are the procedures from :831, not tests because the error cannot be caught; the header states what a local BC of each major answered.",
    awaiting: Awaiting {
        issues: &[10271],
        cases: &[r#"corpus-pr1945:"LT MIE ModuleInfo Empty Tests""#],
        since: "2026-12-23",
    },
}
