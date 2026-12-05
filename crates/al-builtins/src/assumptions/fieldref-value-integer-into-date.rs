FieldRefValueIntegerIntoDate => {
    id: "fieldref-value-integer-into-date",
    assumed: "From the major that brought the Evaluate text (the al-version gate FieldRefTextNumberEvaluateErrorFrom28) on a supported major, in an en-US session, FieldRef.Value(X) and FieldRef.Value := X on a Normal Date field of a fresh RecordRef.Open(Table) (the record the Open built, no row inserted, read or written, no field written, nothing copied in, not temporary), X the Integer 0, 1 or 31, typed or in a Variant, raise 'The format of the Date '<X>' does not match your device's date settings.\\\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format 'yyyy-mm-dd'.' (Evaluate:Conversion).",
    tests: "Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/1629 (merged at 778b8fc1, not yet pinned), recordref-fieldref/fieldref-value-convert/FvcTemporalIntoNumberPlaces.al:832-938, the _value and _assign cells of DateField_TypedInteger, DateField_TypedInteger3132, DateField_VariantInteger and DateField_VariantInteger31 (each in a TryFunction on a fresh RecordRef), measured on a local Business Central and on every supported major by the corpus CI; al-runner issue 9264, with the reporter's own measurement of the Integer 1 on a local Business Central.",
    probe: "Pin corpus PR 1629 with the next corpus bump. The bump alone does not end this entry: the four awaited tests also run their _validate cells, which stay refused, so the tests stay not run and the entry stays pending until FieldRef.Validate is served too. Not served, so still refused as before: an Integer of 2 to 30 (not measured); a FlowField or FlowFilter Date field (not measured); any other record state: a record that was inserted, fetched by Get or Find, modified, had a field written, was copied into or opened temporary, a copy RecordRef.GetTable made of a Record (one nothing used too) or of a Variant holding a Record or a RecordRef, a RecordRef.Duplicate, and a table with a Blob field (not measured; the follow-up cells are GetTable of a Record nothing used, directly and through a Variant, and an inserted row, then Value(1)); FieldRef.Validate(X) (measured, not served: its cells share the tests above); a BigInteger 1 or Decimal 1 into the Date field and an Integer 1 into a Time or DateTime field (measured typed only, and the runtime does not tell a typed value from a Variant holding it); Record.Validate with a Variant; another session language or format region, and a major the corpus does not cover.",
    awaiting: Awaiting {
        issues: &[9264],
        cases: &[
            r#"corpus-pr1629:"LT FVR Date Tests"/DateField_TypedInteger"#,
            r#"corpus-pr1629:"LT FVR Date Tests"/DateField_TypedInteger3132"#,
            r#"corpus-pr1629:"LT FVR Date Tests"/DateField_VariantInteger"#,
            r#"corpus-pr1629:"LT FVR Date Tests"/DateField_VariantInteger31"#,
        ],
        since: "2026-12-05",
    },
}
