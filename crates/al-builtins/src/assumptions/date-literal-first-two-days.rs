DateLiteralFirstTwoDays => {
    id: "date-literal-first-two-days",
    assumed: "The Date literals 00010101D and 00010102D raise 'The date is not valid.' (code DateInvalid) when the literal is evaluated, before the statement that holds it goes on: the right side of `:=` and an argument of a call other than Format (a procedure with a Date parameter, CalcDate with either overload) raise, so a CalcDate written with one raises before it calculates. As an operand, in a comparison and in Format the literal keeps its earlier answer, which raises there too. 00010103D is a valid date. Flagged: a run that lowers one of the two literals in those positions. Evaluation order against other operands of the same expression is not measured.",
    tests: "No Microsoft test run on BC for this shape here. The reporter of al-runner issue 10798 measured it.",
    probe: "Corpus PR 2002, tests/al-language/types/date-time/CalcDateFormulaOverflow.al, codeunit 82993 \"CalcDate Formula Overflow\": LowerEnd_Base00010101_EachStep and LowerEnd_Base00010102_EachStep (literal assign, literal parameter, literal calcdate formula, literal calcdate text; literal format stays main), LowerEnd_Base00010103_EachStep (the control 00010103D).",
    awaiting: Awaiting {
        issues: &[10798],
        cases: &[
            r#"corpus-pr2002:"CalcDate Formula Overflow"/LowerEnd_Base00010101_EachStep"#,
            r#"corpus-pr2002:"CalcDate Formula Overflow"/LowerEnd_Base00010102_EachStep"#,
            r#"corpus-pr2002:"CalcDate Formula Overflow"/LowerEnd_Base00010103_EachStep"#,
        ],
        since: "2026-12-13",
    },
}
