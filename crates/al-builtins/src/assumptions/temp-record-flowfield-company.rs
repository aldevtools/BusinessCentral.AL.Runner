TempRecordFlowfieldCompany => {
    id: "temp-record-flowfield-company",
    assumed: "A temporary record variable keeps, apart from CurrentCompany(), the company its FlowFields read their source tables in (al-vm companies.rs, flowfield_source_company): CalcFields, SetAutoCalcFields, a filter on a FlowField and a page control read it. ChangeCompany sets it for that variable alone. Whoever takes over the variable's table (Record.Copy and RecordRef.SetTable with ShareTable, RecordRef.GetTable and Duplicate, a page, report, xmlport or codeunit run on the record) takes the value it has then. An assignment, and Copy or SetTable without ShareTable, leave the target's value. Clear and ClearAll of a record that reads another company set it, and CurrentCompany(), to the session's company, as GetTable does with the ref's CurrentCompany(). Flagged: every FlowField calculated in another company for a temporary record, and every CurrentCompany() reset. Not served, main's answer stays: a source table whose rows in the other company this runtime does not know, a company that no longer exists, an element of an array that did not change company itself (BC gives it another element's company at its first use), and Clear and Duplicate of a record without a source company. A record of a TableType = Temporary table never has one: its CalcFields read the session's company.",
    tests: "al-runner issue 11313: an outside reporter's table of results on real BC. Clear, the takers, pages and a deleted company: measured on BC with probe cells that are a local corpus branch, no pull request yet.",
    probe: "Corpus PR 3299, tests/al-language/datatypes/record/changecompany/TempFlowFieldOtherCompany.al.",
    awaiting: Awaiting {
        issues: &[11313],
        cases: &[r#"corpus-pr3299:"TFC Temp FlowField Tests""#],
        since: "2027-01-02",
    },
}
