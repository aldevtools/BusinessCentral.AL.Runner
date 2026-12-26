XmlportAssignTriggerThenValidate => {
    id: "xmlport-assign-trigger-then-validate",
    assumed: "XmlPort import, Format = Xml, of a field element or field attribute right below its table element, into a field of type Text, Code, Integer, BigInteger, Decimal, Boolean, Date, Time, DateTime, Duration, DateFormula, Guid, Option or Enum whose validation can be seen (an OnValidate trigger, a checked TableRelation, a subscriber to its validate events): the value is assigned, OnAfterAssignField runs, then the field is validated with the value the trigger left, and xRec already holds that value. In every row. Skip, Break and BreakUnbound in the trigger do not stop the validation, Quit and Error do. The field is not validated when the node says FieldValidate = No, when it says nothing and the port says DefaultFieldsValidation = false, and on a table element with UseTemporary = true. A blank attribute runs neither the trigger nor the validation, a blank element runs both. A TableRelation that a table extension sets is checked like the table's own (corpus:\"LT P194 Rel Src Test\"/P194_ModifyRelation_Validate). Kept as main answers it: another Format, a field node inside a text element, a field element or another table element, a field with validate triggers of a table extension or a TableRelation with a filter from another field, the other field types, a row in which OnAfterInitRecord or a text element's trigger asked for Skip, Break or BreakUnbound, AutoUpdate of an existing row. Break in OnAfterAssignField before the last node of the row leaves out the rest of the row in BC; the import refuses there (al-runner issue 10969).",
    tests: "No Microsoft test is known to need it.",
    probe: "Corpus PR 2909 (open), tests/al-language/xmlports/import/XpAfterAssignValidatedField.al: 860 tests, every value measured on a local BC of the middle supported major, the other majors by its CI. 837 of them pass here; the 23 that this import refuses are \"XP AAV Row Tests\" (Break before the last field of a row, al-runner issue 10969, and AutoUpdate of an existing row). Corpus PR 2281 (merged, not pinned), tests/al-language/xmlports/import/XpDefaultNsMatrix.al, the cells D_T3_* and D_TL3_*: the same order with prefixed ports, on every supported major.",
    awaiting: Awaiting {
        issues: &[11634, 11623, 10969],
        cases: &[
            r#"corpus-pr2909:"XP AAV Types Tests""#,
            r#"corpus-pr2909:"XP AAV Port Tests""#,
        ],
        since: "2026-12-26",
    },
}
