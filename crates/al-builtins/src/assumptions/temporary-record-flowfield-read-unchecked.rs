TemporaryRecordFlowfieldReadUnchecked => {
    id: "temporary-record-flowfield-read-unchecked",
    assumed: "A FlowField of a temporary record of the session's company is calculated without read permission on its CalcFormula table (an app table of TableType Normal, or User), when the record is of an app table, or is Access Control or Page Data Personalization reading User by Record.CalcFields in codeunit code, under any assigned permission sets: Record.CalcFields and FieldRef.CalcField, and a filter on the FlowField read by Count or FindFirst, when codeunit, table or page code makes the read, with the FlowFields in the conditions of its source rows (al-vm permission_temporary_flowfield.rs). Flagged: a calculation the sets would deny. Every other caller, a page control bound to such a FlowField, and a read the license caps keep the answer they had without this assumption (SetAutoCalcFields never asked).",
    tests: "al-runner issue 11796: the reporter's repro passes on real BC.",
    probe: "Corpus PR 2785, tests/al-language/permissions/temp-flowfield/TffTests.al, and corpus PR 2856 (TffRouteTests.al): all calculation methods, routes, sets and row states of a temporary holder, with stored controls.",
    awaiting: Awaiting {
        issues: &[11796],
        cases: &[
            r#"corpus-pr2785:"LT TFF Tests"/TempMethods"#,
            r#"corpus-pr2785:"LT TFF Tests"/TempSetsAndRows"#,
            r#"corpus-pr2785:"LT TFF Tests"/TempRoutes"#,
            r#"corpus-pr2785:"LT TFF Tests"/PagesAndChain"#,
            r#"corpus-pr2785:"LT TFF Tests"/TempPurchaseHeader"#,
            r#"corpus-pr2785:"LT TFF Tests"/MoreNeighbors"#,
            r#"corpus-pr2785:"LT TFF Tests"/OtherCallers"#,
            r#"corpus-pr2856:"LT TFF Route Tests"/TableAndPageCode"#,
            r#"corpus-pr2856:"LT TFF Route Tests"/SystemTableHolder"#,
        ],
        since: "2026-12-25",
    },
}
