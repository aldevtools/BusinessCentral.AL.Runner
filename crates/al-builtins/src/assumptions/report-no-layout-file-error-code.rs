ReportNoLayoutFileErrorCode => {
    id: "report-no-layout-file-error-code",
    assumed: "Report.SaveAs (result used) as Pdf, Html, Word or Excel of a report with a `DefaultLayout` property and no layout file leaves the last error code ReportNoLayout (al-vm `report_save/errors.rs`, `ErrorId::NoValidLayout`). Its text is pinned. Marked only where a test reads the code.",
    tests: "al-runner issue 6924: tests of an outside suite save reports of this shape.",
    probe: "Corpus pull request 2670 (open). Its cells are in the test codeunit \"RX Row Default Tests\", measured in a standalone app on the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2670:"RX Row Default Tests""#],
        since: "2026-12-24",
    },
}
