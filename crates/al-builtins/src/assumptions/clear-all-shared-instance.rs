ClearAllSharedInstance => {
    id: "clear-all-shared-instance",
    assumed: "ClearAll() resets in place the codeunit instance a global codeunit or Interface variable of the owner shares with another variable, and the global keeps it (al-vm `clear_shared_codeunit/shared_instance.rs`). Every variable that shares the instance reads the declared values and no filters, its temporary table keeps its rows, an Interface global stays assigned, and a codeunit the instance holds is reset in place too. Owners: a codeunit with no TableNo and no Subtype, SingleInstance or not; a report; a page or a table no extension of which declares a codeunit or Interface global. The instance: one no call made yet, one a call made, one with values or temporary rows written; of a codeunit whose globals are of the kinds of clear-all-store-global-kinds. Whatever variable shares it: the owner's own global, a parameter, a codeunit variable or an Interface variable of the caller (the runner does not tell them apart). Only where no older entry serves the cell. Refused: a temporary table a record outside shares; a bound instance; a ClearAll that runs while a routine of the codeunit runs; an owner of another kind; a codeunit with other globals.",
    tests: "al-runner issue 12493: 21 tests of Microsoft's External File Storage - SharePoint Connector test app reach it in codeunit \"Rest Client Impl.\" (`Initialize`).",
    probe: "27 cells of a standalone app on a local BC (issue 12493): a handler with a Text, an Integer, a record and a temporary record, five kinds of owner, never called and called before, shared by the owner's own global, by the caller's codeunit variable and by the caller's Interface variable; lists; Clear of each variable; a handler that holds a second handler.",
    awaiting: Awaiting {
        issues: &[12493],
        cases: &["no-open-probe:ClearAllSharedInstance"],
        since: "2026-12-29",
    },
}
