CaptionClassFieldLanguage => {
    id: "caption-class-field-language",
    assumed: "A table field's non-empty CaptionClass is resolved under the session language and its result wins over the field's Caption and its translation, also after GlobalLanguage changed. The relation, FieldError and TestField error texts name the field by the same text. They name a literal CaptionClass with no comma by that text. A '3,' Boolean control's refused entry says it is not an acceptable Boolean value. An empty result gives the translated Caption in FieldCaption, FieldRef.Caption and those error texts, and the empty text for '3,' on a page control; an empty CaptionClass property gives the translated Caption. CaptionML gives the text of the session language, else DEU under de-CH and de-AT, else ENU, else the field's name. Under de-CH and de-AT the de-DE file gives a field caption, also the implicit one, and a Label. A translated field caption also comes from: the Change unit of another app's single modify of Caption; the unit under the table's id for a same-app extension field. Opening a page translates the texts its source table's CaptionClass expressions give, on every measured page type and way to open it (al-vm pages/caption_runs.rs `caption_open_cell`), when another app's subscriber resolves CaptionClass; a text the session holds raises no event again. A literal text is translated at the open on the pinned Card only, else at the first caption read. The flag is set by a read of a translated caption that no pin has, and by an open whose event for an expression's text reaches a subscriber that leaves something behind (a write to a global, a table row).",
    tests: "No Microsoft test. 211 cells on the 27 series, minor 5, and the 28 and 29 series, equal on all three; the error texts on the 28 series, minor 5. The languages and the page types and ways to open: local probes on the 28 series, minor 5 (619 and 280 cells), not yet corpus cases.",
    probe: "corpus PR 2612 (LtCaptionClassLanguage.al, codeunit 70485; LtCaptionClassErrors.al, codeunit 70490). Still to add to it: the page types, the ways to open and the languages of CaptionML. In no corpus pull request yet: the later local probes of this rule (opens of Cards with other properties, with a text held in another language, with a UI Helper Triggers subscriber, and of expression Cards).",
    awaiting: Awaiting {
        issues: &[11286],
        cases: &[
            r#"corpus-pr2612:"LT CapLang Caption""#,
            r#"corpus-pr2612:"LT CapErr Caption""#,
        ],
        since: "2026-12-23",
    },
}
