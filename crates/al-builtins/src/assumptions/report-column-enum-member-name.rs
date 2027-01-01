ReportColumnEnumMemberName => {
    id: "report-column-enum-member-name",
    assumed: "In a Report.SaveAs with ReportFormat::Xml, a column of the report itself that holds an enum value and whose source is not written as a field of the column's own data item (Field or Item.Field) writes the member name, not the caption, and the ordinal where no member has the value. Such sources: a global or local variable, an array element, a procedure result, a ternary, an Enum::Value literal, a field of a global or temporary record, a parenthesized field and a parent data item's field written in a child data item. A blank member name is written as it is, an enum extension member with its name. A column that is a field of its own data item keeps the caption, and writes an empty value, not the ordinal, where the member declares Caption = ''. Format(...) in the column keeps its Text, and Option columns, columns of a report extension and saves of every other format keep what the runner did before.",
    tests: "None of Microsoft's tests; al-runner issue 12813.",
    probe: "Corpus pull request 3236, tests/al-language/reports/runtime/ReportXmlEnumColumn.al; the variable and the parent field also in reports/runtime/ReportLanguageEnumColumns.al (corpus pull request 2793, merged, not pinned yet). Measured on a local BC.",
    awaiting: Awaiting {
        issues: &[12813],
        cases: &[
            r#"corpus-pr3236:"LT RXE Column Tests"/VariableSourcesWriteTheMemberName"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/LiteralSourceWritesTheMemberName"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/OtherRecordFieldsWriteTheMemberName"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/OwnItemFieldWritesTheCaption"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/FormatInTheColumnWritesItsText"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/OptionColumns"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/ReportVariableSaveAsWritesTheMemberName"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/SaveAsWithRecordRefWritesTheMemberName"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/SessionLanguage1031WritesTheSameTexts"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/ParenthesizedTernaryAndProcedureFieldsWriteTheMemberName"#,
            r#"corpus-pr3236:"LT RXE Column Tests"/ParentFieldInAChildDataItemWritesTheMemberName"#,
        ],
        since: "2027-01-01",
    },
}
