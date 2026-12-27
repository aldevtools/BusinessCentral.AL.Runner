FlowfieldSumValidateRules => {
    id: "flowfield-sum-validate-rules",
    assumed: "Validate on a Decimal Sum FlowField: the difference is read first and 0 writes no row and checks nothing further. Then each where-condition gives its value: field() the field's value; const() of a Code or Boolean field the constant; filter() and a FlowFilter on a Code or Integer field the lower bound of the lowest permitted interval, else its upper bound, else the error 'Cannot validate FlowField. ...' (code DB:Ok). Then a source key that is not one Integer field raises FlowFieldValidation. The new row has its InitValues and entry number last + 1 (1 in an empty table and for a temporary record, which writes into a temporary source record), the condition fields are validated in field number order, then the summed field, then Insert(true). After an error the FlowField keeps its value from before the call. A negated sum takes current - new also when both are not 0. A Sum FlowField of type Integer, BigInteger or Duration without OnValidate raises the FlowFieldValidation error that the type must be Decimal.",
    tests: "No Microsoft test run on BC for this shape here. An outside reporter's repro of the key check and of the empty source table (al-runner issue 11497).",
    probe: "Corpus PR 2715 (open, SvSumValidateRules.al, codeunits SVO Code to SVO After), 174 cells measured on a local BC, and corpus PR 2687 (open, codeunit WB6 Sum Validate Tests), 28 cells for the empty source table, the key types and a temporary record.",
    awaiting: Awaiting {
        issues: &[11497],
        cases: &[
            r#"corpus-pr2715:"SVO Code""#,
            r#"corpus-pr2715:"SVO Two""#,
            r#"corpus-pr2715:"SVO IntBool""#,
            r#"corpus-pr2715:"SVO Guid""#,
            r#"corpus-pr2715:"SVO Opt""#,
            r#"corpus-pr2715:"SVO Full""#,
            r#"corpus-pr2715:"SVO Auto""#,
            r#"corpus-pr2715:"SVO Edge""#,
            r#"corpus-pr2715:"SVO Edge2""#,
            r#"corpus-pr2715:"SVO After""#,
            r#"corpus-pr2687:"WB6 Sum Validate Tests""#,
        ],
        since: "2026-12-24",
    },
}
