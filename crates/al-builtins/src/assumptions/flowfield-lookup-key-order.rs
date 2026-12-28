FlowfieldLookupKeyOrder => {
    id: "flowfield-lookup-key-order",
    assumed: "A key of SetCurrentKey that holds Lookup FlowFields of a Text, Code, Decimal, Boolean, Integer, Date or DateTime field (and otherwise stored fields), in any place, on a record that is not temporary, orders the rows by the looked up values, a row with no lookup row as the type's default, ties by the rest of the key and the primary key, every place as a stored key orders it (a Code field stored as a number by its number; also a key that is pinned otherwise, where that order differs from the plain order at any place). A key with another FlowField kind keeps the plain order at every place. A lookup that reads a Code field with SQLDataType Integer, BigInteger or Variant, or a FlowField declared with one, is not measured and keeps the refusal (issue 12277). SetAscending(field, false) reverses that field only. Every place in the key is measured for Integer and DateTime lookups. For Text, Code, Decimal, Boolean and Date a later place combines two measured steps: the order of the type, measured with the lookup first, and the place in the key, measured with Integer and DateTime. On such a record Validate, Modify, SetAutoCalcFields, Copy, RecordRef.Copy, RecordRef.GetTable and RecordRef.SetTable keep the key. After Modify the lookup value stays in the buffer as read and Next goes from the buffer. A trigger of a Validate or Modify may call Delete, Reset, SetCurrentKey or Next; its other calls run or refuse as outside it. Validate of a DateTime lookup FlowField raises FlowFieldValidation, and the error of a Decimal lookup has that code. Under a key whose lookups are all Code, these also run and the key stays: FieldCaption, FieldName, TestField, GetRangeMin, GetRangeMax, FilterGroup without an argument, GetPosition, SetPosition, RecordId, Get, GetBySystemId, Find without an argument or with =, =>, > or <, CalcSums, Mark, MarkedOnly, Rename, Delete and DeleteAll without their trigger, ModifyAll without the trigger, and TransferFields without the primary key fields. Under any other lookup key they stay refused. RecordRef.GetBySystemId that finds a row reads the looked up values into the ref under a lookup key of each of those seven types, and Next goes on from the row, forward and backward; measured on a local BC of the 28 series with the lookup first in the key, on a ref keyed by GetTable (Code, Text, Integer) or by SetView (all seven). Guid, Time, Option, Enum, BigInteger and Duration lookups stay refused. On such a key a range filter (two different ends, <, <=, >, >=) on a Code lookup FlowField is refused when a looked up value holds a character beyond ASCII: BC includes a letter with a diacritic that the runner's bounds leave out (issue 12244).",
    tests: "al-runner issues 10545, 10546, 10555 and 6924.",
    probe: "Corpus PR 2491 (merged, newer than the pin), KeyLookupFlowFieldMixed.al (Integer and DateTime, every place in the key), and corpus PR 2957, KeyLookupFlowFieldCodeFilter.al (Code[20] with a filter on it, loops with writes, Copy, RecordRef), and corpus PR 2964 (the order of Text and Code lookup values). Corpus PR 2964 also holds the cursor after Modify, the trigger calls, SetAscending, the transfer routes and the Validate errors (KeyLookupFlowFieldWrites.al). Corpus PR 2988 holds the record methods under a Code lookup key with a filter on it (KeyLookupFlowFieldCodeFilter.al).",
    awaiting: Awaiting {
        issues: &[10545, 10546, 10555, 6924],
        cases: &[
            r#"corpus-pr2491:"LT FKO Tests""#,
            r#"corpus-pr2957:"REC CKF Tests""#,
            r#"corpus-pr2988:"REC CKF Tests""#,
            r#"corpus-pr2964:"REC KLP Code Tests""#,
            r#"corpus-pr2964:"REC KLP Text Tests""#,
            r#"corpus-pr2964:"REC KLW Order Tests""#,
            r#"corpus-pr2964:"REC KLW Cursor Tests""#,
            r#"corpus-pr2964:"REC KLW SetAscending Tests""#,
            r#"corpus-pr2964:"REC KLW Transfer Tests""#,
        ],
        since: "2026-12-27",
    },
}
