FieldCaptionMl => {
    id: "field-caption-ml",
    assumed: "The caption of a table field that table extensions change with `modify(Field) { Caption = ...; }` or `CaptionML` (al-ir `field_modify.rs`). `Caption` is the ENU entry of `CaptionML`: an extension replaces the languages it sets, whichever of the two properties the table and the extension use, and the other languages stay. Of several extensions of one app that change the caption of a field, the one with the highest object id stands. Under GlobalLanguage 1033, FieldCaption, FieldRef.Caption, the Field table, the error texts that name the field and a page control without a caption of its own show the Caption, else the ENU entry, else the name. A page control over a field with a CaptionML that no extension changes shows its ENU entry too. One extension with a Caption over a Caption is pinned and does not use this entry. A page control over a field whose table, or the extension that declares the field, sets only a CaptionML without an ENU entry shows the name of the control. A TableFilter that Evaluate fills names the field by the same caption, under GlobalLanguage 1031 by the DEU entry if there is one. Not covered: a caption that extensions of several apps change (main's answer: each property is replaced on its own, in the order the apps load, the extensions of each app by object id), the other readers in another session language (the ENU entry is shown; BC shows the DEU entry under 1031), the Field table's column for a CaptionML without an ENU entry (refused), and OptionCaption with OptionCaptionML.",
    tests: "No Microsoft test. Found in the review of the SetFilter error for a range without values (al-runner issue 8213), which names the field.",
    probe: "Corpus PR 2780 (open), table-objects/extensions/TestTableExtFieldModify.al: every combination of Caption and CaptionML with ENU, DEU or both on the table and on one extension, in FieldCaption, FieldRef.Caption, the Field table, two error texts, a TableFilter (also under GlobalLanguage 1031) and a page control (its caption and the error of a value it does not take), and three tables whose extensions' id, name and file orders disagree. Measured on a local BC of the middle supported major; its corpus run measures every supported major.",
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
