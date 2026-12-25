FieldCaptionMlLanguage => {
    id: "field-caption-ml-language",
    assumed: "FieldCaption and FieldRef.Caption of a table field with CaptionML give the entry of the language in force, else its ENU entry.",
    tests: "No Microsoft test found.",
    probe: "Corpus pull request 2793 (open), tests/al-language/reports/runtime/ReportLanguageEnumColumns.al, column `Cap`.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2793:"LT RLE Tests"/EnumColumn_SessionOnly_1031_CaptionsDEU"#,
        ],
        since: "2026-12-25",
    },
}
