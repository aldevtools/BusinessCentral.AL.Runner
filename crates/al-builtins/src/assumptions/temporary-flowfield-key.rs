TemporaryFlowfieldKey => {
    id: "temporary-flowfield-key",
    assumed: "`SetCurrentKey` on a temporary record with a FlowField whose value depends on the row in the key does not take the key: with the answer used it answers false, and `CurrentKey` and the row order stay those of the key before; as a statement it raises `Sorting cannot be done based on the <field> field(s) in the <table> table.` with the code `DB:Ok`, and `<field>` is the FlowField. A Boolean Lookup first with the answer used and a Text Lookup first as a statement are pinned and do not run through this entry. A SORTING of a view (`SetView`) does not run through it either.",
    tests: "No Microsoft test. Found by an outside suite (issue 6924), al-runner issue 11524.",
    probe: "Corpus PR 2687 (open), codeunit WB6 Key FlowField Tests: the cells Temporary_Aggregates_AnswerUsed, Temporary_Sum_Statement, Temporary_DateTimeLookup_Statement and Mixed_Temporary, measured on a local BC on 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[11524],
        cases: &[r#"corpus-pr2687:"WB6 Key FlowField Tests""#],
        since: "2026-12-24",
    },
}
