EvaluateTimeSeparatedForms => {
    id: "evaluate-time-separated-forms",
    assumed: "Evaluate of a clock text into a Time, or of the same text after a date into a DateTime, with format number 0, for the texts the other readers leave out (al-builtins `evaluate/separated_time.rs`). Hours, minutes and seconds take up to two digits each, then up to three digits of a second fraction. A field ends after its second digit or at one of `. - , ; :` or a blank; `..`, two blanks and '. ' separate too ('12.34', '123.4' is 12:03:04, '1.234' is 01:23:04). 'AM', 'PM', 'A' or 'P' may follow in any casing, with or without blanks, with an hour from 0 to 12. Rejected: a separator before or after the time, more than three fraction digits, a field out of range, an hour above 12 with AM or PM, 'PM' before the time. PM with an hour above 12 after a date raises 'The date is not valid.' in the statement form, also for '13:00 PM'; every other rejection raises the type's own error. A clock text alone into a DateTime is not covered. Texts main already reads are not touched, and every other text stays refused.",
    tests: "No Microsoft test. Al-runner issue 12218, an outside report.",
    probe: "Corpus PR 2990 (open): datatypes/system/evaluate/FMEvalTimeForms.al, and corpus PR 2963 (open): FMEvalTimeDotted.al. Session language 1033 and six other session languages (the same reading; the region was not varied), measured on a local service tier of the 28 series.",
    awaiting: Awaiting {
        issues: &[12218],
        cases: &[r#"corpus-pr2963:"PKF Evaluate Time Dotted""#, r#"corpus-pr2990:"PKF Evaluate Time Forms""#],
        since: "2026-12-27",
    },
}
