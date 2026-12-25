RenameDuplicateRaisesWhenUsed => {
    id: "rename-duplicate-raises-when-used",
    assumed: "A Rename that repeats the values of a unique key in another row raises the unique index error whether or not its result is used, through a Record and through a RecordRef, on a temporary and on a stored record. Insert and Modify answer false there.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: temporary records with a disabled and with an enabled unique key, Record and RecordRef; a stored record of another app's table with an enabled unique key, through a Record.",
    probe: "Corpus PR 2778.",
    awaiting: Awaiting {
        issues: &[11153],
        cases: &[r#"corpus-pr2778:"LT DKS Temporary Writes""#, r#"corpus-pr2778:"LT DKS Disabled Unique Shapes""#],
        since: "2026-12-25",
    },
}
