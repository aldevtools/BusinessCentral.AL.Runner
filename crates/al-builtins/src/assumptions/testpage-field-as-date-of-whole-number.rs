TestPageFieldAsDateOfWholeNumber => {
    id: "testpage-field-as-date-of-whole-number",
    assumed: "TestField AsDate() of a control that holds a whole number (al-vm pages/control_as.rs): 0 is 0D; 1 and 2 are 0001-01-02; 737 to 7304850 are 0001-01-01 plus (number / 2 rounded up) - 367 days, an even number as the closing date of that day; every other Int32 raises DateInvalid, and a BigInteger outside the Int32 range AL:Overflow. Measured on sampled numbers: every one from -10 to 70, 730 to 805 and 7304845 to 7304856, others between and above; the numbers between the samples follow the same rule. Measured for Integer and BigInteger controls bound to page variables; field-bound controls at 0, 1, 5, 1000 and -5 (corpus pull request 2502), other numbers by the same rule. An Option control is answered at the ordinals 0 and 1 and an Enum control at 0 and 5 (corpus pull request 2502), their other ordinals stay refused. Request page controls are answered by the same rule and have no cell.",
    tests: "No Microsoft test: al-runner issue 11458.",
    probe: "Corpus pull request 2860 (open), tests/al-language/datatypes/testfield/data-type/TestPageAsDateSeries.al, codeunit \"LT ADS Series Tests\", the same values on every supported major. Not measured: the numbers between the samples; other Option and Enum ordinals (refused); request page controls.",
    awaiting: Awaiting {
        issues: &[11458],
        cases: &[r#"corpus-pr2860:"LT ADS Series Tests""#, r#"corpus-pr2502:"LT ASC Var Tests""#, r#"corpus-pr2502:"LT ASC Field Tests""#],
        since: "2026-12-26",
    },
}
