CalcDateFormulaCalendarEnds => {
    id: "calcdate-formula-calendar-ends",
    assumed: "CalcDate (text or DateFormula, with a date that is not a closing date and is not Today) raises 'The date is not valid.' (code DateInvalid) when a term of a formula of one or two terms, applied in order, gives a day before 0001-01-02 or after 9999-12-31. The terms are a step in any unit (`<+2D>`, `<-1M>`), a start edge (`<-CW>`, `<-CM>`, `<-CQ>`, `<-CY>`) and a weekday term (`<WDn>`, `<-WDn>`); a term in the middle counts (`<1D-1D>` from 9999-12-31, `<-1D+1D>` from 0001-01-02), and a result of 0001-01-01 raises. A day from 0001-01-02 to 9999-12-31 is returned. Flagged: a run that raises in this way, except the cells the merged corpus cases pin (a text formula of `<1D>`, `<1W>`, `<1M>`, `<1Y>`, `<-1Y>`, `<+9999Y>`, `<CM+1D>`, `<-1D>` and `<-2D>` from 0001-01-02, and the DateFormula `<+1Y>`). Not served, refused: a closing date as the base (apart from `<+1D>` from C9999-12-31), CalcDate without a date, three or more terms, a step number above 9999, an end edge (`<CW>`) past 9999-12-31, and the letter-first terms.",
    tests: "No Microsoft test run on BC for this shape here. The reporter of al-runner issue 8084 measured it (observe-only probe, corpus PR 2234).",
    probe: "Corpus PR 2234, tests/al-language/types/date-time/CalcDateWeekdayAndFirstDays.al, codeunit 82997 \"CalcDate WD And First Days\" (observe-only: both overloads, weekday terms at 9999-12-31, every unit before 0001-01-02, `<1D-1D>` and `<-1D+1D>`, 0001-01-01 as a result), and corpus PR 2002, tests/al-language/types/date-time/CalcDateFormulaOverflow.al, codeunit 82993 \"CalcDate Formula Overflow\": DateFormula_PastLastDay, DateFormula_FromMidDecember9999, DateFormula_OntoLastDay and LowerEnd_Base00010102_EachStep (`<-1D>` from 0001-01-02, as a DateFormula and as a text).",
    awaiting: Awaiting {
        issues: &[8084],
        cases: &[
            r#"corpus-pr2234:"CalcDate WD And First Days""#,
            r#"corpus-pr2002:"CalcDate Formula Overflow"/DateFormula_PastLastDay"#,
            r#"corpus-pr2002:"CalcDate Formula Overflow"/DateFormula_FromMidDecember9999"#,
            r#"corpus-pr2002:"CalcDate Formula Overflow"/DateFormula_OntoLastDay"#,
            r#"corpus-pr2002:"CalcDate Formula Overflow"/LowerEnd_Base00010102_EachStep"#,
        ],
        since: "2026-12-13",
    },
}
