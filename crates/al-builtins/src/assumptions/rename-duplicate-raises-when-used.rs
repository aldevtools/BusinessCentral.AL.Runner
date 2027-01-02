RenameDuplicateRaisesWhenUsed => {
    id: "rename-duplicate-raises-when-used",
    assumed: "A Rename that repeats the values of a unique key in another row raises the unique index error also when its result is used, through a Record and through a RecordRef: an enabled unique key on a temporary or a stored record, a disabled one on a temporary record only. The code of OnRename does not change that. Insert and Modify with the result used answer false there.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: temporary records with a disabled and with an enabled unique key, Record and RecordRef; stored records of the app's own and of another app's table with an enabled unique key, through a Record and through a RecordRef from Open and from GetTable, the result used and not; a table whose OnRename ends in an Insert with and without a used result.",
    probe: "Corpus PR 2778.",
    awaiting: Awaiting {
        issues: &[11153],
        cases: &[r#"corpus-pr2778:"LT DKS Temporary Writes""#, r#"corpus-pr2778:"LT DKS Disabled Unique Shapes""#, r#"corpus-pr2778:"LT DKS Stored Ref Rename""#],
        since: "2026-12-25",
    },
}
