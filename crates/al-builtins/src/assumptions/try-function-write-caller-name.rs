TryFunctionWriteCallerName => {
    id: "try-function-write-caller-name",
    assumed: "The text of a TryFunctionWrite error (\"Call to the function '<write>' is not allowed inside the call to '<name>' when it is used as a TryFunction.\") names the caller of the routine that uses the result of the TryFunction, at any depth, in a test and below a [RequestPageHandler]. The routine that uses it is a procedure, an event subscriber or a [MessageHandler]. Its caller, by name: a procedure, also of another codeunit and also the handler or the test's helper that raised the Message; the publisher procedure for a subscriber, of an isolated event too; OnRun of a Codeunit.Run without a used result; the OnValidate of a table field as '<field> - OnValidate'. Any other trigger as the caller, a trigger or another handler as the routine that uses the result, and the OnRun of a Codeunit.Run whose result is used, are not measured: a read of the text is refused. Pinned, so not through this entry: a helper of the test method (corpus:\"LT CU Try Tests\"/TryInsertThenError_IfNotForm), and the test method itself.",
    tests: "None: no Microsoft test is known that reads this text.",
    probe: "Corpus PR 2523 (open), tests/al-language/reports/transaction-type/ReportHandlerTryNames.al, codeunit \"RPT HTN Tests\", S1 to S9, and corpus PR 2514 (open), tests/al-language/reports/transaction-type/ReportHandlerReachedWrites.al, codeunit \"RPT HRW Tests\", T1 to T3, T5 and T6, all alike on every supported major in their CI.",
    awaiting: Awaiting {
        issues: &[11124],
        cases: &[r#"corpus-pr2523:"RPT HTN Tests""#, r#"corpus-pr2514:"RPT HRW Tests""#],
        since: "2026-12-23",
    },
}
