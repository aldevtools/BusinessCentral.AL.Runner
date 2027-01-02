TempRecordFlowfieldCompany => {
    id: "temp-record-flowfield-company",
    assumed: "A temporary record variable keeps, apart from CurrentCompany(), the company its FlowFields read their source tables in (al-vm companies.rs, flowfield_source_company). ChangeCompany sets it for that variable alone. Whoever takes over the variable's table (Record.Copy and RecordRef.SetTable with ShareTable, RecordRef.GetTable and Duplicate, a page, report, xmlport or codeunit run on the record) takes the value it has then. An assignment, and Copy or SetTable without ShareTable, leave the target's value. Clear and ClearAll set it to the session's company. Flagged: every FlowField calculated in another company for a temporary record. Not served, the session's company is read as before: a source table whose rows in the other company this runtime does not know, and an element of an array that did not change company itself (BC gives it another element's company at its first use). A record of a TableType = Temporary table always reads the session's company.",
    tests: "al-runner issue 11313: an outside reporter's table of results on real BC.",
    probe: "Corpus PR 3299, tests/al-language/datatypes/record/changecompany/TempFlowFieldOtherCompany.al.",
    awaiting: Awaiting {
        issues: &[11313],
        cases: &[r#"corpus-pr3299:"TFC Temp FlowField Tests""#],
        since: "2027-01-02",
    },
}
