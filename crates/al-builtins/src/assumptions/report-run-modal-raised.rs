ReportRunModalRaised => {
    id: "report-run-modal-raised",
    assumed: "A RunModal on a report variable that raises an error leaves a new instance in the variable, as Run does after every end: the next use runs OnInitReport again, and the globals, the temporary record, the table view, Language and UseRequestPage that the variable had are gone (UseRequestPage() reads true again for a report that does not set the property). It does not matter which code raised: OnInitReport, OnPreReport, a data item trigger, OnPostReport, a trigger of the request page, the request page handler or a missing handler; nor whether asserterror or a TryFunction caught it. For a report with SaveValues the new instance reads the stored values at its next use. A variable that is a parameter by value shares the new instance with the variable of its caller. Another variable that was assigned the instance before keeps it with its values. After a RunModal that ended normally, by CurrReport.Quit or by Cancel the variable keeps everything. Not changed: the bare RunModal() in a procedure of the report keeps its instance; a second start of the variable that kept the old instance, or of the report after such a bare RunModal(), runs in the runner and raises 'The object has been run. Use the function CLEAR(Report).' on BC; a parameter by value handed on by var to the procedure that calls RunModal leaves the outer caller's variable as it was.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 3103 (open): codeunit \"Test Report RunModal Raised\".",
    awaiting: Awaiting {
        issues: &[8094],
        cases: &[
            r#"corpus-pr3103:"Test Report RunModal Raised""#,
        ],
        since: "2026-12-31",
    },
}
