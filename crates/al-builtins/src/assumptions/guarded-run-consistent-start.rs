GuardedRunConsistentStart => {
    id: "guarded-run-consistent-start",
    assumed: "A guarded Codeunit.Run (its result used) that starts while a Consistent(false) mark is held raises DB:TableInConsistent before OnRun, naming the table marked first among those held, and leaves no mark (al-vm `consistent_marks/run_start.rs`): by id or by codeunit variable, with or without a record, with any argument or filters, a codeunit with or without OnRun, inside another guarded run or a TryFunction. A mark is lifted only by Consistent(true) on the variable that set it: after any other release, or a Consistent(false) by another variable, a guarded run raises at its start and a Commit raises. Not served (main's answer): a page background worker, install and upgrade code, a mark that a variable which set it released without lifting it (other than the setter after another variable's Consistent(false) alone), and a start with an uncommitted write (refused).",
    tests: "The neighbor app tests/neighbors/fix-bump4623-guarded of runner PR 10334; no Microsoft test runs through this entry.",
    probe: "corpus PR 2622 (open, commit 6f83f1d668ed): tests/al-language/datatypes/record/consistent/GCMStart.Codeunit.al, codeunit 99772 \"GCM Tests\", measured on a local BC of the 28 series, minor 5. The pinned shapes are clean passes and do not run through this entry: errors/ConsistentGuardedRunRecArg.al, codeunit 99574 \"GRA Tests\".",
    awaiting: Awaiting {
        issues: &[8970],
        cases: &[r#"corpus-pr2622:"GCM Tests""#],
        since: "2026-12-23",
    },
}
