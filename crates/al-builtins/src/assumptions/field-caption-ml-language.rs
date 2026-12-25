FieldCaptionMlLanguage => {
    id: "field-caption-ml-language",
    assumed: "FieldCaption and FieldRef.Caption of a table field with CaptionML give the entry of the language in force, else its ENU entry.",
    tests: "No Microsoft test found.",
    probe: "Corpus pull request 2829 (open), tests/al-language/datatypes/report/saveas/ReportLanguageColumnSources.al, the CaptionML_Session tests. Corpus pull request 2793 (merged, not in the pin yet), tests/al-language/reports/runtime/ReportLanguageEnumColumns.al, column `Cap`.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2829:"LT RLF Caption Tests"/CaptionML_Session_1033"#,
            r#"corpus-pr2829:"LT RLF Caption Tests"/CaptionML_Session_1031"#,
            r#"corpus-pr2829:"LT RLF Caption Tests"/CaptionML_Session_2067"#,
            r#"corpus-pr2829:"LT RLF Caption Tests"/CaptionML_Session_1036"#,
            r#"corpus-pr2829:"LT RLF Caption Tests"/CaptionML_Session_1043"#,
            r#"corpus-pr2829:"LT RLF Caption Tests"/CaptionML_Session_1030"#,
            r#"corpus-pr2829:"LT RLF Caption Tests"/CaptionML_Session_1034"#,
            r#"corpus-pr2793:"LT RLE Tests"/EnumColumn_SessionOnly_1031_CaptionsDEU"#,
        ],
        since: "2026-12-25",
    },
}
