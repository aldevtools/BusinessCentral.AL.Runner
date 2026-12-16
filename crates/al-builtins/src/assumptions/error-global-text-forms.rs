ErrorGlobalTextForms => {
    id: "error-global-text-forms",
    assumed: "Error(<global Text variable>) in any shape other than the pinned one (one argument, an unbounded Text, raised in a local TryFunction of a codeunit that is not SingleInstance): GetLastErrorText(true) answers 'Use ERROR with a text constant to improve telemetry details' and GetLastErrorText(false) the rendered message, as for the pinned shape, whoever catches the error (direct asserterror, asserterror of a call, Codeunit.Run, a TryFunction of another procedure). Covered: no, one and two substitution arguments, a bounded Text, a global assigned by an earlier call, a SingleInstance codeunit, a table trigger. A global that was never assigned answers an empty text for both forms. A global Code variable and FieldError keep their refusals.",
    tests: "No Microsoft test and no user report: the probe's local BC runs are the evidence.",
    probe: "Corpus PR 2326, tests/al-language/errors/last-error/GlobalTextErrorForms.al: 18 tests, passing on a local BC of each of the three newest majors (standalone app, 2026-12-16).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2326:"LT GTE Forms""#],
        since: "2026-12-16",
    },
}
