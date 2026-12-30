TableDefinitionIgnoresGlobalFilterGroupOne => {
    id: "table-definition-ignores-global-filter-group-one",
    assumed: "Record.FieldNo, TableName, TableCaption, FieldName and FieldCaption answer the same while another variable of the table holds filters in filter group 1: on a fresh variable, on the setter and on a reader in any group and state (own filters, positioned, a key, marks, temporary, by var), after the filter was taken back, and for every setter measured in corpus PR 2363 (SetRange, SetFilter, SetView, FieldRef and RecordRef setters, a temporary RecordRef, a page that sets the filter in OnOpenPage, a page extension). Measured filter field types: Integer, BigInteger, Decimal, Date, Time, DateTime, Boolean, Option, Enum, Text, Code and Guid, a FlowField and a FlowFilter, on a primary key field (keys of one, two, three, four and eight fields, the first, a middle or the last key field) or outside it, on a field of a table extension, with up to ten filters at once. Measured tables: with or without triggers of their own, with event subscribers, with none, one, two, three or six table extensions of one app and extensions of one, two or three apps (the cells of the keys file K3*, K8*, K4*, N2*, N3*, N6*, XM* and X2*); the answers are the same inside the triggers and subscribers. No number of extensions, apps, key fields or filtered fields changed an answer, so none is counted. A table of 1, 2, 3 and 5 table extensions of one app or of several apps that also holds a trigger (its own or an extension's) or an event subscriber answers the same, and no trigger or subscriber runs. A filter on any other type (Duration, Byte, Char, DateFormula) keeps the refusal. A temporary Record that sets a range of more than one value in group 1 keeps the refusal at the set.",
    tests: "No Microsoft test: al-runner issue 9809.",
    probe: "Corpus pull requests 2363 (merged, FieldNoGlobalFilterMatrix*.al and FieldNoGlobalFilterMatrixKeys.al) and 2378 (open, the further cells of counts, apps, key lengths, filtered fields, triggers and subscribers in FieldNoGlobalFilterMatrixKeys.al): identical answers on a local Business Central. Earlier: corpus pull requests 1751 (merged, FieldNoGlobalFilter.al) and 1781 (open, FieldNoGlobalFilterForms.al).",
    awaiting: Awaiting {
        issues: &[9809],
        cases: &[
            r#"corpus-pr1781:"REC FNF Forms""#,
            r#"corpus-pr2363:"REC FNK Tests""#,
            r#"corpus-pr2378:"REC FNK Count Tests""#,
            r#"corpus-pr2378:"REC FNK CT Tests""#,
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
