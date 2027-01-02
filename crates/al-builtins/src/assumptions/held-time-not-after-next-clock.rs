HeldTimeNotAfterNextClock => {
    id: "held-time-not-after-next-clock",
    assumed: "A test codeunit that starts with the single instances of the test codeunit before it starts its clock no earlier than the clock of that one stood at its end, when a global declared DateTime of such a single instance holds a time between the two and both clocks are on one day. Marked at the first use of that single instance. Every other held value (a Variant that holds a DateTime, a Date, a Time, a text, an array, a record, a time later than the earlier clock) and a day that changed between the two leave the clock where it was.",
    tests: "No Microsoft test: al-runner issue 11097.",
    probe: "Corpus pull request 2655 (merged, not pinned yet), testing/requiredtestisolation/CarryClock.al: the held time and CurrentDateTime in the next test codeunit, under RequiredTestIsolation Disabled, Codeunit and Function and under the plain runner.",
    awaiting: Awaiting {
        issues: &[11097],
        cases: &[r#"corpus-pr2655:"CCK Hub Dis B"/B1_Read"#, r#"corpus-pr2655:"CCK Hub Cu B"/B1_Read"#, r#"corpus-pr2655:"CCK Hub Fn B"/B1_Read"#, r#"corpus-pr2655:"CCK Run Cu B"/B1_Read"#, r#"corpus-pr2655:"CCK Run Dis B"/B1_Read"#],
        since: "2027-01-02",
    },
}
