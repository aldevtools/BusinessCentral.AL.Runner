XliffCaptionWithoutUnit => {
    id: "xliff-caption-without-unit",
    assumed: "Four texts that otherwise meet the refusal of a translation file in the language in force, or a page extension's caption that is otherwise ignored (al-vm `pages/caption_translation.rs`, `pages/format.rs`, `translations.rs`). Under language 1031, when no translation file of 1031 has a unit for the text: (1) `Caption` of a TestPage of a page that declares a literal `Caption` and no `CaptionML` and that no page extension extends gives that `Caption`; (2) the caption of a control of such a page whose own `CaptionClass` is a literal `3,<text>`, that declares no `Caption` or `CaptionML`, and whose source field (if any) declares no `Caption`, `CaptionML` or `CaptionClass`, gives `<text>`; (3) `TableCaption` and `RecordRef.Caption` of a table with a `Caption`, no `CaptionML` and no namespace, whose app ships no translation file of 1031, extended by one table extension of another app that declares no caption, give the source `Caption`. Under language 1031 and 1033: (4) `Caption` of a TestPage of a page, also where an error text of that TestPage names it, with a literal `Caption` and no `CaptionML`, extended by one page extension, of another app, that declares a literal `Caption` and no `CaptionML`, gives the extension's `Caption` (under 1031 only when no unit exists for the page's caption). Every other shape, language, reader, request page and page part keeps main's answer",
    tests: "No Microsoft test found.",
    probe: "TlCaptionWithoutUnit.al (corpus PR 2733, codeunit 60360): TableCaption and RecordRef.Caption of a table in an app without a translation file extended by an app whose de-DE file holds no unit, a page caption, a control CaptionClass text and a page extension's own Caption, under 1031. Measured with a standalone app on the 28 series, minor 5, also the page extension caption under 1033.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2733:"TlCaption Without Unit"/TableCaption_ForeignExtensionOfTableWithoutFile"#,
            r#"corpus-pr2733:"TlCaption Without Unit"/RecordRefCaption_ForeignExtensionOfTableWithoutFile"#,
            r#"corpus-pr2733:"TlCaption Without Unit"/PageCaption_NoUnit"#,
            r#"corpus-pr2733:"TlCaption Without Unit"/ControlCaptionClass_NoUnit"#,
            r#"corpus-pr2733:"TlCaption Without Unit"/PageCaption_OwnCaptionOfForeignPageExtension"#,
        ],
        since: "2026-12-24",
    },
}
