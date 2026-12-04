NewLineFailedStepBlank => {
    id: "new-line-failed-step-blank",
    assumed: "When the OnValidate of a control bound to a page variable raises an error, as the test's first write on a page it opened with OpenEdit, on the untouched new-row line over an empty view: the TestPage shows blank controls, Next answers No and Close closes; a later control OnValidate that ends without CurrPage.Update reads no rows and the page stays blank; the refresh of a CurrPage.Update(true) or Update(false) reads the view as without the failed step. Only on a top-level Worksheet or List page over a database table, without a part, whose code reads line for line as the probe's (pages 73682 and 73683, table 73680 and the log codeunit, under any object names, as in new-line-saverecord-found-row); every value read before the failing write succeeded. Measured on a local Business Central by the probe. Refused: every other TestPage method on the page after the failed step.",
    tests: "No Microsoft test: al-runner issue 8523.",
    probe: "Corpus pull request 1470 (merged, not pinned yet), tests/al-language/pages/failed-update/StaleUpdateNewLine.al:514 (Worksheet, an OnValidate that only errors), :618 (Update(true) after it), :826 (no second step), :1296 (List).",
    awaiting: Awaiting {
        issues: &[8523],
        cases: &[r#"corpus-pr1470:"LT FU NewLine Tests""#],
        since: "2026-12-04",
    },
}
