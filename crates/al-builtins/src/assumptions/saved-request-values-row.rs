SavedRequestValuesRow => {
    id: "saved-request-values-row",
    assumed: "A confirmed save of the SaveValues request page of a run (Run, RunModal, Report.Run*) writes the Object Options row and commits before the report runs, so the row and the values stand after the run fails. A save over a standing row keeps its SystemId and every other column. Marked where no pinned case measures the save: a SaveAsXml, SaveAsPdf or SaveAsExcel of the handler; an OK over a standing row; an OK after a procedure or SetTableView on the report variable; stored values other than Text, Boolean and data item records, or without a Text; values of a reportextension that changes the run. Also the OK close of a run whose run-changing reportextension binds its own variables. The static Report.RunModal(Id) of a report that stores one Text is marked only over a standing row. After the row is deleted, a static run with a record argument shows blank values. A run of a report that SubstituteReport put in writes no row.",
    tests: "A standalone app on the 28 series, minor 5 (BC on Linux), translated into corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2464 (open, not yet pinned), objects/report/properties/savevalues/SRRSavedRowTests.Codeunit.al. Al-runner issue 8815.",
    probe: "Pin corpus PR 2464 with the next corpus bump. Still to measure: a SaveAs* whose report then fails; the Print action; a save under TransactionModel::AutoRollback, where BC writes the row and the runner does not; a run SubstituteReport swapped, where BC writes the row under the substitute.",
    awaiting: Awaiting {
        issues: &[8815],
        cases: &[r#"corpus-pr2464:"SRR Saved Row Tests""#],
        since: "2026-12-22",
    },
}
