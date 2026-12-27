ReportPageOnInitPlace => {
    id: "report-page-on-init-place",
    assumed: "The OnInit of a report's request page runs once for an instance of the report, right after OnInitReport and before what used the instance first does anything: before SetTableView, UseRequestPage and ObjectId act, and before a run applies the record it was given. It also runs after a CurrReport.Quit in OnInitReport, which stops only the run. An error in one of the two triggers, and an error that ends the RunModal of a report variable, leave the variable with a new instance, whose next use runs both triggers again and whose later uses see that instance. A Report.SaveAs by number to a stream without parameters whose answer is used answers false after an error in one of them, and the error stays the last error.",
    tests: "No Microsoft test. Measured with standalone apps on the 28 series, minor 5. A test takes this entry only where the place can show: the OnInit wrote, committed, raised an error, showed a dialog or ran a subscriber; its code names CurrReport, a data item record or a call that leaves no trace; it read a table before something wrote; or a procedure called between the first use and the run names one of its variables or belongs to a SingleInstance codeunit it uses. It also takes it at every use of a report variable that an error gave a new instance.",
    probe: "Corpus PR 2707, report/ReportHandlerRecordView.al (codeunit \"RHV Report Handler View Tests\"); the cells without a handler are added to it. A method on a report that never runs: report/ReportOnInitNeverRun.al (codeunit \"RNR Tests\") of the same pull request. What a report variable is after an error: report/ReportVariableAfterFailedRun.al and ReportVariableSecondUseAfterError.al of the same pull request.",
    awaiting: Awaiting {
        issues: &[11933, 11885, 12044],
        cases: &[
            r#"corpus-pr2707:"RHV Report Handler View Tests""#,
            r#"corpus-pr2707:"RNR Tests""#,
            r#"corpus-pr2707:"RSG Tests""#,
            r#"corpus-pr2707:"RSH Tests""#,
            r#"corpus-pr2707:"RSU Ext Tests""#,
            r#"corpus-pr2707:"RSU Own Tests""#,
        ],
        since: "2026-12-26",
    },
}
