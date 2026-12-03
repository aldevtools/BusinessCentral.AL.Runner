XliffLabelCutShapes => {
    id: "xliff-label-cut-shapes",
    assumed: "Under GlobalLanguage 1030, a translated Label with MaxLength whose da-DK target has more characters than MaxLength reads the first MaxLength UTF-16 units of the target in these shapes: a global Label of a codeunit of subtype Normal whose unit has no maxwidth or a maxwidth other than MaxLength, with every character in the BMP (a value-class generalization: no maxwidth, a smaller, an equal and a larger one are all measured with the same answer); the same Label whose unit's maxwidth equals MaxLength and whose target holds a character outside the BMP (the cut keeps half of a surrogate pair); and, with maxwidth equal to MaxLength and every character in the BMP, a local Label of a procedure with no access modifier and no attributes declared in a codeunit of subtype Normal, a global Label of a table with no TableType, and a global Label of a page of PageType Card with no SourceTable. Every other shape keeps main's answer (the whole target): a local, table or page Label with another maxwidth or a character outside the BMP, a target outside the BMP whose unit's maxwidth is not MaxLength, a target of no more characters than MaxLength, a codeunit of another subtype, a local Label of a trigger or of a procedure with a modifier or an attribute, a table with a TableType, a page of another PageType or with a SourceTable, an extension object, and any other language.",
    tests: "No Microsoft test reads these shapes.",
    probe: "corpus PR 1880 (stacked on corpus PR 1862, commit e01d88c0, tests/al-language/localization/app-xliff/LabelMaxLengthShapesDa.al and Translations/AL Language Coverage Tests.da-DK.xlf), measured by its CI on every supported major, the same results on each. Objects at lines 27-101; under 1030: no maxwidth, maxwidth 3 and maxwidth 10 with MaxLength 6 and `Abcdefgh` read `Abcdef` (lines 139-200); a local, a table and a page Label with MaxLength 3, maxwidth 3 and `Abcdef` read `Abc` (lines 202-263); `Ab` + U+1F600 + `cd` with MaxLength 3 reads units 65,98,55357, StrLen 3 (lines 265-290); under 1033 every Label reads its source.",
    awaiting: Awaiting {
        issues: &[10099],
        cases: &[
            r#"corpus-pr1880:"LOC LabelMax Tests"/LabelMaxLength_UnitWithoutMaxWidth"#,
            r#"corpus-pr1880:"LOC LabelMax Tests"/LabelMaxLength_MaxWidthSmallerThanMaxLength"#,
            r#"corpus-pr1880:"LOC LabelMax Tests"/LabelMaxLength_MaxWidthLargerThanMaxLength"#,
            r#"corpus-pr1880:"LOC LabelMax Tests"/LabelMaxLength_LocalLabel"#,
            r#"corpus-pr1880:"LOC LabelMax Tests"/LabelMaxLength_TableLabel"#,
            r#"corpus-pr1880:"LOC LabelMax Tests"/LabelMaxLength_PageLabel"#,
            r#"corpus-pr1880:"LOC LabelMax Tests"/LabelMaxLength_NonBmpTarget"#,
        ],
        since: "2026-12-03",
    },
}
