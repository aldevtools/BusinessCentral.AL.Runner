SubscriptionFailureLastError => {
    id: "subscription-failure-last-error",
    assumed: "A codeunit without EventSubscriberInstance = Manual fails BindSubscription and UnbindSubscription in every state; a manual codeunit fails only a BindSubscription of an instance that is bound already. A failure whose Boolean result is used answers false and sets the last error of the statement form (code EventBinding, its text, a call stack), replacing an earlier one; the statement-form UnbindSubscription of a non-manual codeunit raises that error. After either form GetLastErrorText(true) answers the same text, and GetLastErrorObject a NavNCLEventBindingException with that Message, a null InnerException, itself as GetBaseException and Equals to itself. Marked where the statement-form UnbindSubscription raises, where the last error of a false result is read, and where GetLastErrorText(true) or GetLastErrorObject reads the statement form's error.",
    tests: "No Microsoft test. An outside report ran its own repro on a local BC of two supported majors (al-runner issue 12494); a standalone run of 92 cells on a local BC of the middle supported major matches it. A second such run of 12 failures measured GetLastErrorText(true) and the object.",
    probe: "Corpus PR 3061 (open), tests/al-language/events/general/TestEventManualBinding.Codeunit.al (the Boolean form of a failed bind and unbind, the statement-form unbind of a static codeunit), and corpus PR 3062 (open), tests/al-language/datatypes/session/bindsubscription/BleLastErrorTests.al (SingleInstance, manual unbind, table subscriber, TryFunction, Codeunit.Run, GetLastErrorText(true)) and tests/al-language-onprem-dotnet/dotnet/dotnet-interop/GetLastErrorObjectEventBinding.al (the object of the last error).",
    awaiting: Awaiting {
        issues: &[12494],
        cases: &[r#"corpus-pr3061:"Test Event Manual Binding""#, r#"corpus-pr3062:"BLE Last Error Tests""#, r#"corpus-pr3062:"LT Bind Error Object Tests""#],
        since: "2026-12-29",
    },
}
