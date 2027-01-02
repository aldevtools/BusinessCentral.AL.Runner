TempRecordFlowfieldCompany => {
    id: "temp-record-flowfield-company",
    assumed: "A temporary record variable keeps, apart from CurrentCompany(), the company its FlowFields read their source tables in (al-vm companies.rs, flowfield_source_company): CalcFields, SetAutoCalcFields, a filter on a FlowField and a page control read it. ChangeCompany sets it for that variable alone. Whoever takes over the variable's table (Record.Copy and RecordRef.SetTable with ShareTable, RecordRef.GetTable and Duplicate, a page or codeunit run on the record) takes the value it has then. An assignment, and Copy or SetTable without ShareTable, leave the target's value. Clear and ClearAll of a record that reads another company set it, and CurrentCompany(), to the session's company, as GetTable does with the ref's CurrentCompany(). A condition of a CalcFormula on a FlowField of the source table is evaluated in that same company, and in the session's when there is none, also on a TableType = Temporary record after ChangeCompany. Flagged: every FlowField calculated in another company for a temporary record, every CurrentCompany() reset, and every such condition evaluated in the session's company on a record whose CurrentCompany() is another. Not served, main's answer stays: a source table whose rows in the other company this runtime does not know, a company that no longer exists, an element of an array that did not change company itself (BC gives it another element's company at its first use), Clear and Duplicate of a record without a source company, and a filter on a FlowField with such a condition on a TableType = Temporary record after ChangeCompany (issue 13044). A record of a TableType = Temporary table never has a source company: its CalcFields read the session's company.",
    tests: "al-runner issue 11313: an outside reporter's table of results on real BC. Clear, the takers, pages, runs, nested conditions and a deleted company: measured on a local BC with probe cells, then written as the tests of corpus PR 3340.",
    probe: "Corpus PR 3299, tests/al-language/datatypes/record/changecompany/TempFlowFieldOtherCompany.al; corpus PR 3340, TempFlowFieldTakeOver.al, TempFlowFieldObjects.al and TempFlowFieldArrays.al in the same folder.",
    awaiting: Awaiting {
        issues: &[11313, 13044],
        cases: &[
            r#"corpus-pr3299:"TFC Temp FlowField Tests""#,
            r#"corpus-pr3340:"TFT Take Over Tests""#,
            r#"corpus-pr3340:"TFT Object Tests""#,
            r#"corpus-pr3340:"TFT Array Tests""#,
        ],
        since: "2027-01-02",
    },
}
