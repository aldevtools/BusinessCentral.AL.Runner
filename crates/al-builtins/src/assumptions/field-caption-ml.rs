FieldCaptionMl => {
    id: "field-caption-ml",
    assumed: "The caption of a table field that table extensions change with `modify(Field) { Caption = ...; }` or `CaptionML` (al-ir `field_modify.rs`). `Caption` is the ENU entry of `CaptionML`: an extension replaces the languages it sets, whichever of the two properties the table and the extension use, and the other languages stay. A field without a caption has its name as the ENU entry. Several extensions of one app apply by object id, so the highest id stands for each language. Under GlobalLanguage 1033, FieldCaption, FieldRef.Caption, the Field table, the error texts that name the field and a page control without a caption of its own show the Caption, else the ENU entry, else the name. A page control over a field with a CaptionML that no extension changes shows its ENU entry too. One extension with a Caption over a Caption is pinned, and one over no caption is handled alike; both do not use this entry. A page control over a field whose CaptionML has no ENU entry shows the name of the control, whether the table or an extension declares the field, and also when an extension changes the entry. A TableFilter that Evaluate fills names the field by the same caption, under GlobalLanguage 1031 by the DEU entry if there is one. Not covered: a CaptionML of the control itself (it is not read, main's answer: the name of the field, or the merged caption where an extension changes it), a caption that extensions of several apps change (main's answer: each property is replaced on its own, in the order the apps load, the extensions of each app by object id), the other readers in another session language (the ENU entry is shown; BC shows the DEU entry under 1031), the Field table's column for a CaptionML without an ENU entry (refused), and OptionCaption with OptionCaptionML.",
    tests: "No Microsoft test. Found in the review of the SetFilter error for a range without values (al-runner issue 8213), which names the field.",
    probe: "Corpus PR 2780 (open), table-objects/extensions/TestTableExtFieldModify.al: 19 fields that combine nothing, Caption, or CaptionML with ENU, DEU or both on the table with one of them on one extension (not every pair), and five fields that an extension declares, in FieldCaption, FieldRef.Caption, the Field table, two error texts, a TableFilter (also under GlobalLanguage 1031) and a page control (its caption and the error of a value it does not take), and three tables whose extensions' id, name and file orders disagree, with ENU and DEU entries. Measured on a local BC of the middle supported major; its corpus run measures every supported major.",
    awaiting: Awaiting {
        issues: &[8213],
        cases: &[
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionAndCaptionML_FieldCaption"#,
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionAndCaptionML_FieldTable"#,
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionAndCaptionML_ErrorTexts"#,
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionAndCaptionML_PageControl"#,
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionAndCaptionML_PageErrorText"#,
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionAndCaptionML_TableFilter"#,
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionAndCaptionML_TableFilterGerman"#,
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionOfSeveralExtensions_TwoA"#,
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionOfSeveralExtensions_TwoB"#,
            r#"corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionOfSeveralExtensions_Three"#,
        ],
        since: "2026-12-25",
    },
}
