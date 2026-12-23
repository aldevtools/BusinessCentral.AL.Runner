ModuleInfoReadAfterFailedLookup => {
    id: "module-info-read-after-failed-lookup",
    assumed: "A member read of a `ModuleInfo` that a `GetModuleInfo` with an id that is not installed left behind, in the boolean or the statement form, also in a variable that held a module before and in every copy of it, raises 'Unexpected CLR exception thrown.: System.NullReferenceException: Object reference not set to an instance of an object.', which neither `asserterror`, a TryFunction nor `Codeunit.Run` catches (al-builtins moduleinfo.rs). The statement form is measured inside a TryFunction only.",
    tests: "Outside reporter (al-runner issue 10271, SShadowS): the error on a local BC, through the test runner and through Codeunit.Run from a web-service session.",
    probe: "Corpus master, merged but not pinned (corpus PR 1945, tests/al-language/session-system/ModuleInfoEmpty.al): the reading shapes are the procedures from :831, not tests because the error cannot be caught; the header states what a local BC of each major answered.",
    awaiting: Awaiting {
        issues: &[10271],
        cases: &[r#"corpus-pr1945:"LT MIE ModuleInfo Empty Tests""#],
        since: "2026-12-23",
    },
}
