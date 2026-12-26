TestPageFieldAsDateTimeOfTime => {
    id: "testpage-field-as-date-time-of-time",
    assumed: "TestField AsDateTime() of a control that holds a Time (al-vm pages/control_as.rs): a blank Time is 0DT; 000000T is refused (BC formats its DateTime as year 0, not implemented); any other is that time on 0001-01-02 in the session's time zone, which in the runner is always UTC. Measured in UTC for blank, 000000T, 000000.001T, 102030T and 235959.999T; other times follow the same rule. Request page controls are answered by the same rule and have no cell.",
    tests: "No Microsoft test: al-runner issue 11458.",
    probe: "Corpus pull request 2860 (open), tests/al-language/datatypes/testfield/data-type/TestPageAsDateTimeDayEnds.al, codeunit \"LT ADS Time Tests\", and corpus pull request 2502 (merged, not yet pinned), same folder, the same values on every supported major. Not measured: the times between the samples; a session time zone other than UTC (no session that can set one can open a TestPage); request page controls.",
    awaiting: Awaiting {
        issues: &[11458],
        cases: &[r#"corpus-pr2860:"LT ADS Time Tests""#, r#"corpus-pr2502:"LT ASC Var Tests""#, r#"corpus-pr2502:"LT ASC Field Tests""#],
        since: "2026-12-26",
    },
}
