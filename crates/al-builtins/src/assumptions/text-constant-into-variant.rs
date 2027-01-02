TextConstantIntoVariant => {
    id: "text-constant-into-variant",
    assumed: "In a procedure with no attribute or only `[Test]`, of a codeunit with `Subtype = Test`, with or without parentheses around the name, these go into a Variant as a TextConstant. Label with a text and no property: global, into a named return value, an element of a local one-dimension array of Variant, an argument of a procedure whose only attribute is `[IntegrationEvent]`, an argument of a local procedure of the same object with no attribute, and `exit(..)`. Global TextConst with one ENU text: such a local procedure argument. Global TextConst with ENU and DAN texts: all those places but the named return, and a local Variant. Local or global Label or one-ENU TextConst into a local Variant from a helper or in parentheses. A Label, and a name in parentheses, was a Text before: every reader gets that Text, and only `IsText`, `IsTextConstant` and a read in a language that changes the text flag the test. A read by a builtin of a held ENU and DAN TextConst takes the text of the language in force then. An operator on such a name in parentheses takes the text of the assignment; an operator on a bare one is refused. Language 1030 reads the DAN text of an ENU and DAN TextConst, both texts not empty, from the variable itself and from a Variant that holds it.",
    tests: "No Microsoft test that the runner reaches. al-runner issue 11944.",
    probe: "Types tests in corpus PR 3238: tests/al-language/types/variant/LabelInVariantParen.al and TextConstVariantLanguage.al. The procedures with no attribute: corpus PR 3302, LabelInVariantParen.al.",
    awaiting: Awaiting {
        issues: &[11944],
        cases: &[r#"corpus-pr3238:"Label In Variant Paren Tests""#, r#"corpus-pr3238:"TextConst Variant Lang Tests""#],
        since: "2027-01-01",
    },
}
