ReportRunModalRaised => {
    id: "report-run-modal-raised",
    assumed: "A RunModal on a report variable that raises an error leaves a new instance in the variable, as Run does after every end: the next use runs OnInitReport again, and the globals, the temporary record, the table view, Language and UseRequestPage that the variable had are gone (UseRequestPage() reads true again for a report that does not set the property). It does not matter which code raised: OnInitReport, OnPreReport, a data item trigger, OnPostReport, a trigger of the request page, the request page handler or a missing handler; nor whether asserterror or a TryFunction caught it. For a report with SaveValues the new instance reads the stored values at its next use. A variable that is a parameter by value shares the new instance with the variable of its caller. Another variable that was assigned the instance before keeps it with its values. After a RunModal that ended normally, by CurrReport.Quit or by Cancel the variable keeps everything. Every test that uses the new instance carries this id, also a later test of the codeunit, until Clear. Not changed: the bare RunModal() in a procedure of the report keeps its instance, and a second start after it runs in the runner where BC raises 'The object has been run. Use the function CLEAR(Report).'; a second start of the new instance of a variable that was assigned before runs in the runner where BC raises the same; after a Run of a parameter by value that raised, the caller keeps the old instance (BC gives it a new one), and its next start raises that error in the runner; a parameter by value handed on by var to the procedure that calls RunModal leaves the outer caller's variable as it was.",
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
