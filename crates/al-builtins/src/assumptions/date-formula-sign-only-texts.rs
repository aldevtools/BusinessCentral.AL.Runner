DateFormulaSignOnlyTexts => {
    id: "date-formula-sign-only-texts",
    assumed: "Evaluate into a DateFormula without a format number, or with format number 9 and the result used, and CalcDate of a Text formula with a base date, of exactly the texts - + <-> <+> ' - ' -- +- -<> '- ' ' +' <- -> '< - >' ++ -+ <>- under 1033 and 1031, raise that the formula should include a number, with one outer pair of angle brackets left out of the text shown; with the result used Evaluate gives false, keeps the value and leaves that error. Under 1031 the texts 1D and -1D without a format number and in CalcDate raise that the formula must include a time unit, and 1D with format number 9 and the result used is read as English",
    tests: "No Microsoft test found.",
    probe: "P132DateFormula.al P132_Evaluate_SignOnly_ResultUsed, P132_Evaluate_SignOnly_Statement, P132_CalcDate_SignOnly and their German forms (corpus PR 3166, content ce1fa2c355), measured on the 28 series.",
    awaiting: Awaiting {
        issues: &[12763],
        cases: &[
            r#"corpus-pr3166:"LT P132 DateFormula"/P132_Evaluate_SignOnly_ResultUsed"#,
            r#"corpus-pr3166:"LT P132 DateFormula"/P132_Evaluate_SignOnly_Statement"#,
            r#"corpus-pr3166:"LT P132 DateFormula"/P132_CalcDate_SignOnly"#,
            r#"corpus-pr3166:"LT P132 DateFormula"/P132_German_Evaluate_SignOnly_ResultUsed"#,
            r#"corpus-pr3166:"LT P132 DateFormula"/P132_German_Evaluate_SignOnly_Statement"#,
            r#"corpus-pr3166:"LT P132 DateFormula"/P132_German_CalcDate_SignOnly"#,
        ],
        since: "2026-12-31",
    },
}
