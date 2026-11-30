UpdateReportLibraryInAssertError => {
    id: "update-report-library-in-asserterror",
    assumed: "Inside the one asserterror that a test method opens around a call of a procedure of a codeunit that declares no Subtype, that procedure runs, in that one call, a Commit, one CurrentTransactionType(Update) set, no database call, and then RunModal of a report variable of a TransactionType = Update report without its request page, under TransactionModel AutoCommit, outside a TryFunction, a Codeunit.Run and a lock: the report enters no transaction world, whether the report itself fails or the procedure raises an error after the run. So the trapped error rolls back the report's writes and keeps what the Commit committed, and the session's type after the asserterror is Update. Every other shape inside an asserterror is refused: the Get path of the library (a read between the set and the run), Run instead of RunModal, the steps one procedure deeper, an asserterror that the library opens (asserterror begin ... end included), the Commit and the set in one call and the run in another, the steps in a procedure of a test codeunit or of a codeunit that declares a Subtype, and a Commit and set before the asserterror.",
    tests: "SCM Inventory Misc. III (137295) ReserveQtyErrorOnProdOrderFromSalesOrder and ReserveQtyErrorOnProdOrderAfterChangeStatus: asserterror Library - Manufacturing.RefreshProdOrder on a filtered Production Order, where report 99001025 Refresh Production Order fails a TestField (al-runner issue 8976).",
    probe: "record/TxTypeUpdateReportAssertError.al of corpus pull request 1725 (open, head 15bf86f3f), cells TxA01 at :226 (the report fails) and TxA03 at :268 (an error after the run) of the filter path, observed on local Business Central containers of major 27 minor 5, 28.5 and 29.0 (all 6 cells give the same result on each). TxA02 and TxA04 (the Get path) and TxA05 (Commit and set before the asserterror) measure the same result and stay refused here.",
    awaiting: Awaiting {
        issues: &[8976],
        cases: &[
            r#"corpus-pr1725:"TxA Update Report AssertError"/TxA01_LibraryInAssertError_FilterPath_ReportFails"#,
            r#"corpus-pr1725:"TxA Update Report AssertError"/TxA03_LibraryInAssertError_FilterPath_ErrorAfterRun"#,
        ],
        since: "2026-11-30",
    },
}
