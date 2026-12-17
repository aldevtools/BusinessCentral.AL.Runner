CarriedClockNotBehind => {
    id: "carried-clock-not-behind",
    assumed: "A test codeunit that starts from the data an earlier codeunit left starts its clock no earlier than the clock of the earlier codeunit's session, so no value it reads from the carried data is after its own CurrentDateTime or Today: a row's SystemCreatedAt, a time held in a table row, in IsolatedStorage or in a SingleInstance codeunit, the time after the earlier codeunit's last Sleep, Today. Sleep moves the clock by at least its duration. Served on the two carries the probe measured: the hub with RequiredTestIsolation = Disabled, and the OnRun carry under runner 130450 (Codeunit isolation or Disabled). A test runner codeunit of our own with TestIsolation = Disabled (the corpus CI runner is fixed to 130450), the hub with Codeunit or Function isolation, a real midnight crossing (only 'Today is not before the earlier Today' is measured) and every other baseline keep main's clock.",
    tests: "No Microsoft test. Corpus pull request 2364, CarryClock.al: on the local BC of three majors (the hub cells on the two newest) every value that reaches the reading codeunit is not after its clock, in every cell of the five pairs; the CI run of the pull request is the evidence. The case DLW_G1B_AfterDisabledA of the corpus bump 1210 (LgnDisabledLoginWrites.al:470-493) is the stamp shape on the hub.",
    probe: "tests/al-language/codeunits/run-onrun/CarryClock.al (corpus pull request 2364): codeunit A sleeps, inserts a row, stores a time in a table row, IsolatedStorage and a SingleInstance codeunit, and sleeps again; codeunit B reads them and compares each with its CurrentDateTime and Today. Pairs: hub Disabled, hub Codeunit, hub Function, runner 130450 OnRun carry with Codeunit isolation and with Disabled.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2364:"CCK Hub Dis B""#, r#"corpus-pr2364:"CCK Run Cu B""#, r#"corpus-pr2364:"CCK Run Dis B""#],
        since: "2026-12-17",
    },
}
