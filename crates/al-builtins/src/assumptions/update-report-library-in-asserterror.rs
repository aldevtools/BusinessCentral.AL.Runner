UpdateReportLibraryInAssertError => {
    id: "update-report-library-in-asserterror",
    assumed: "Inside one asserterror of a test method, a codeunit procedure that the test method calls runs a Commit, one CurrentTransactionType(Update) set, no database call, and then RunModal of a report variable of a TransactionType = Update report without its request page, under TransactionModel AutoCommit, outside a TryFunction, a Codeunit.Run and a lock: the report enters no transaction world, whether the report itself fails or the procedure raises an error after the run. So the trapped error rolls back the report's writes and keeps what the Commit committed, and the session's type after the asserterror is Update. Every other shape inside an asserterror is refused: the Get path of the library (a read between the set and the run), Run instead of RunModal, the steps one procedure deeper or with the asserterror outside the test method, and a Commit and set before the asserterror.",
    tests: "SCM Inventory Misc. III (137295) ReserveQtyErrorOnProdOrderFromSalesOrder and ReserveQtyErrorOnProdOrderAfterChangeStatus: asserterror Library - Manufacturing.RefreshProdOrder on a filtered Production Order, where report 99001025 Refresh Production Order fails a TestField (al-runner issue 8976).",
    probe: "record/TxTypeUpdateReportAssertError.al on the local corpus branch probe-8976-update-report-asserterror (pull request not yet opened), cells TxA01 (the report fails) and TxA03 (an error after the run) of the filter path, observed on local Business Central containers. TxA02 and TxA04 (the Get path) and TxA05 (Commit and set before the asserterror) measure the same result and stay refused here.",
    awaiting: Awaiting {
        issues: &[8976],
        files: &["tests/al-language/record/TxTypeUpdateReportAssertError.al"],
        since: "2026-11-30",
    },
}
