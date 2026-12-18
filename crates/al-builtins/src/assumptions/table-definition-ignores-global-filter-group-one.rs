TableDefinitionIgnoresGlobalFilterGroupOne => {
    id: "table-definition-ignores-global-filter-group-one",
    assumed: "Record.FieldNo, TableName, TableCaption, FieldName and FieldCaption answer the same while another variable of the table holds filters in filter group 1: on a fresh variable, on the setter and on a reader in any group and state (own filters, positioned, a key, marks, temporary, by var), after the filter was taken back, and for every setter measured in corpus PR 2363 (SetRange, SetFilter, SetView, FieldRef and RecordRef setters, a temporary RecordRef, a page that sets the filter in OnOpenPage, a page extension). Measured filter field types: Integer, BigInteger, Decimal, Date, Time, DateTime, Boolean, Option, Enum, Text, Code and Guid, a FlowField and a FlowFilter, on a primary key field (one field, or either field of a two-field key) or outside it, on a field of a table extension. Measured tables: with or without triggers of their own, with event subscribers, with none or one table extension (a field or a trigger); the answers are the same inside the triggers and subscribers. The answers read the table's definition, which an extension only adds to, so a table with more extensions is served too (the cells hold 0 and 1). A filter on any other type (Duration, Byte, Char, DateFormula) keeps the refusal. A temporary Record that sets a range of more than one value in group 1 keeps the refusal at the set.",
    tests: "No Microsoft test: al-runner issue 9809.",
    probe: "Corpus pull request 2363 (open, FieldNoGlobalFilterMatrix*.al, 112 cells, and FieldNoGlobalFilterMatrixKeys.al, 26 cells, measured locally on the latest minor of each major and not pushed yet): identical answers on a local Business Central of each of the three majors the corpus covers. Earlier: corpus pull requests 1751 (merged, FieldNoGlobalFilter.al) and 1781 (open, FieldNoGlobalFilterForms.al).",
    awaiting: Awaiting {
        issues: &[9809],
        cases: &[
            r#"corpus-pr1781:"REC FNF Forms""#,
            r#"corpus-pr2363:"REC FNK Tests""#,
            r#"corpus-pr2363:"REC FNM Pages""#,
            r#"corpus-pr2363:"REC FNM Readers""#,
            r#"corpus-pr2363:"REC FNM Setters""#,
            r#"corpus-pr2363:"REC FNM Takeback""#,
            r#"corpus-pr2363:"REC FNM Temp RecRef""#,
            r#"corpus-pr2363:"REC FNM Types""#,
        ],
        since: "2026-11-30",
    },
}
