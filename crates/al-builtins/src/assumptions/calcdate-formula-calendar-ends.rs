CalcDateFormulaCalendarEnds => {
    id: "calcdate-formula-calendar-ends",
    assumed: "CalcDate with a DateFormula and a date that is not a closing date raises 'The date is not valid.' (code DateInvalid) when the last term of the formula is a step of one day, one week, one month, one quarter or one year, or the formula is `<CM+1D>`, and the result is after 9999-12-31. `<-1D>` from 0001-01-02 raises the same. A result on the last day, and `<-1D>` from 0001-01-03, are returned. Flagged: a run that raises in these two ways. Other step sizes, other formulas past the range, closing dates and the text overload keep their earlier answer or refusal.",
    tests: "No Microsoft test run on BC for this shape here. The reporter of al-runner issue 8084 measured it.",
    probe: "Corpus PR 2002, tests/al-language/types/date-time/CalcDateFormulaOverflow.al, codeunit 82993 \"CalcDate Formula Overflow\": DateFormula_PastLastDay (all six formulas from 9999-12-31), DateFormula_FromMidDecember9999 (from 9999-12-15), DateFormula_OntoLastDay (the controls), LowerEnd_Base00010102_EachStep (`<-1D>` from 0001-01-02, as a DateFormula and as a text).",
    awaiting: Awaiting {
        issues: &[8084],
        cases: &[
            r#"corpus-pr2002:"CalcDate Formula Overflow"/DateFormula_PastLastDay"#,
            r#"corpus-pr2002:"CalcDate Formula Overflow"/DateFormula_FromMidDecember9999"#,
            r#"corpus-pr2002:"CalcDate Formula Overflow"/DateFormula_OntoLastDay"#,
            r#"corpus-pr2002:"CalcDate Formula Overflow"/LowerEnd_Base00010102_EachStep"#,
        ],
        since: "2026-12-13",
    },
}
