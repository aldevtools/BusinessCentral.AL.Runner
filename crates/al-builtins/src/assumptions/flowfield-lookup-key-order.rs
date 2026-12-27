FlowfieldLookupKeyOrder => {
    id: "flowfield-lookup-key-order",
    assumed: "A key of SetCurrentKey that holds Lookup FlowFields of a Text, Code, Decimal, Boolean, Integer, Date or DateTime field (and otherwise stored fields), in any place, on a record that is not temporary, orders the rows by the looked up values, a row with no lookup row as the type's default, ties by the rest of the key and the primary key, a Code value as a stored Code key orders it. Every place in the key is measured for Integer and DateTime lookups. For Text, Code, Decimal, Boolean and Date a later place combines two measured steps: the order of the type, measured with the lookup first, and the place in the key, measured with Integer and DateTime. The Code cells do not tell the order of a stored Code key from plain text order, so Code values that the two orders sort differently are refused. On such a record Validate, Modify (of a row whose fields that the lookups read stay as stored), SetAutoCalcFields, Copy and RecordRef.GetTable run. Guid, Time, Option, Enum, BigInteger and Duration lookups stay refused.",
    tests: "al-runner issues 10545, 10546, 10555 and 6924.",
    probe: "Corpus PR 2491 (merged, newer than the pin), KeyLookupFlowFieldMixed.al (Integer and DateTime, every place in the key), and corpus PR 2957, KeyLookupFlowFieldCodeFilter.al (Code[20] with a filter on it, loops with writes, Copy, RecordRef).",
    awaiting: Awaiting {
        issues: &[10545, 10546, 10555, 6924],
        cases: &[
            r#"corpus-pr2491:"LT FKO Tests""#,
            r#"corpus-pr2957:"REC CKF Tests""#,
        ],
        since: "2026-12-27",
    },
}
