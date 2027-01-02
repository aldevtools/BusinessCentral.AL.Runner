StoredRecordFlowfieldReadUnchecked => {
    id: "stored-record-flowfield-read-unchecked",
    assumed: "Without read permission on the CalcFormula table, Count and FindFirst of a stored record of an app table of the session's company, in a fresh view with one filter in filter group 0, apply a filter on a FlowField whose one condition is a stored source field equal to field(<stored field>), not negated, over an app table of TableType Normal the license reads directly: an Integer sum from codeunit or table code, and an exist for Count from codeunit code. The decision does not read the rows or the filter's value. With blank Read on Access Control and on User, Record.CalcFields of the FlowField User Name, called by codeunit code only, on a stored Access Control record holding the session user's User Security ID in a buffer no row was read or copied into, is calculated with no read asked on Access Control (al-vm permission_temporary_flowfield.rs). Flagged: a read the sets would deny. Every other method, view, formula, condition, caller, user id and grant, and a read the license gives only indirectly, keeps the answer it had without this assumption.",
    tests: "al-runner issues 12173 and 12174: the reporter's repro.",
    probe: "Corpus PR 2940, tests/al-language/permissions/stored-flowfield/SffTests.al, and corpus PR 2856 (TffRouteTests.al).",
    awaiting: Awaiting {
        issues: &[12173, 12174],
        cases: &[
            r#"corpus-pr2940:"LT SFF Tests"/RecordMethodsAcceptAFlowFieldFilter"#,
            r#"corpus-pr2940:"LT SFF Tests"/ExistFilterAndNoMatchCountWithoutRead"#,
            r#"corpus-pr2940:"LT SFF Tests"/StoredAccessControlReadsUserNameWithoutReadOnUser"#,
            r#"corpus-pr2856:"LT TFF Route Tests"/TableAndPageCode"#,
            r#"corpus-pr2856:"LT TFF Route Tests"/SystemTableHolder"#,
        ],
        since: "2027-01-01",
    },
}
