TemporaryFlowfieldKey => {
    id: "temporary-flowfield-key",
    assumed: "`SetCurrentKey` on a temporary record with a FlowField whose value depends on the row in the key does not take the key: with the answer used it answers false, and `CurrentKey` and the row order stay those of the key before; as a statement it raises `Sorting cannot be done based on the <fields> field(s) in the <table> table.` with the code `DB:Ok`, where `<fields>` are the FlowFields of the key in key order, joined by `,`, and no stored field. This holds for every calculation method, positive and negated, for a record marked temporary, a `TableType = Temporary` table and a page with `SourceTableTemporary`. The SORTING of `SetView`, `RecordRef.SetView` and `SourceTableView` raises the same error. A Boolean Lookup first with the answer used and a Text Lookup first as a statement (also from a view) are pinned and do not run through this entry.",
    tests: "No Microsoft test. Found by an outside suite (issue 6924), al-runner issue 11524.",
    probe: "Corpus PR 2687 (open), codeunit WB6 Key FlowField Tests: the cells Temporary_Aggregates_AnswerUsed, Temporary_Sum_Statement, Temporary_DateTimeLookup_Statement, Mixed_Temporary, the Temporary_*_UsedAndStatement and Temporary_*ThenId_* cells, Temporary_OtherMethods, Temporary_SeveralFlowFields, Temporary_TableTypeAndPage and Temporary_ViewSorting, measured on a local BC on 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[11524],
        cases: &[r#"corpus-pr2687:"WB6 Key FlowField Tests""#],
        since: "2026-12-24",
    },
}
