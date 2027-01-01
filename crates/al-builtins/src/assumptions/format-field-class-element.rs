FormatFieldClassElement => {
    id: "format-field-class-element",
    assumed: "`Format` with a string that holds `<Number>`, `<Number,N>` or `<Text,N>` raises the invalid-format error on a value declared FieldClass: a variable, a literal or `FieldRef.Class`, directly or through a Variant. `<Text>` raises it too (pinned). A user Option and the Field table's Class column are not declared FieldClass.",
    tests: "None outside the corpus; al-runner issue 12910.",
    probe: "FormatOptionFieldClass.al (corpus PR 3231): the elements on a FieldClass variable, literal and FieldRef.Class, directly and through a Variant; measured on one local BC version.",
    awaiting: Awaiting {
        issues: &[12910],
        cases: &[
            r#"corpus-pr3231:"FormatOptionFieldClass Tests"/FieldClassInVariantNumberElement"#,
            r#"corpus-pr3231:"FormatOptionFieldClass Tests"/FieldRefClassInVariantNumberElement"#,
            r#"corpus-pr3231:"FormatFillerElement Moments"/ElementCodesWithAWidthRaiseOnFieldClass"#,
        ],
        since: "2027-01-01",
    },
}
