FieldRefOtherTypeValue => {
    id: "fieldref-other-type-value",
    assumed: "Under GlobalLanguage 1033, a value of another type than the field's, given to `FieldRef.Value`, `FieldRef.Validate`, `FieldRef.SetRange` or `FieldRef.SetFilter`, typed or in a Variant, or in a Variant to `Record.Validate`, `Record.SetRange` or `Record.SetFilter`, converts by one table of the value's type and the field's type (al-builtins `fieldref_convert`): the same value or error for every call.",
    tests: "No Microsoft test found.",
    probe: "TODO",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"no-open-probe:FieldRefOtherTypeValue"#,
        ],
        since: "2026-12-26",
    },
}
