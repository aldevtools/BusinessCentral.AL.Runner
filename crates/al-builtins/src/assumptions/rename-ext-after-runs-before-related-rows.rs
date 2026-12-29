RenameExtAfterRunsBeforeRelatedRows => {
    id: "rename-ext-after-runs-before-related-rows",
    assumed: "Only a `Rename` of a database record of another company than the session's, in a program that compiles the Record Link table. There a table extension's `OnAfterRename` runs after the renamed row is written and its record links moved, and before the related rows are rewritten: inside it the new key is stored and a related row still holds the old value. A pass is marked, before the trigger runs, when the renamed table has such a trigger and some table has a relation to it, whether or not a row follows. A trigger that writes the renamed table or a table with a relation to it is refused: what it leaves is not measured. The other after triggers of a table extension are not measured and run as before.",
    tests: "No Microsoft test. al-runner issue 12232.",
    probe: "Corpus PR 2687 (open), codeunit \"WB7 Rename Cascade Tests\": Triggers_* and ExtOnAfterRename_Stored_*, measured on a local BC on 28 series, minor 5, and on 29.0.",
    awaiting: Awaiting {
        issues: &[12232],
        cases: &[r#"corpus-pr2687:"WB7 Rename Cascade Tests""#],
        since: "2026-12-27",
    },
}
