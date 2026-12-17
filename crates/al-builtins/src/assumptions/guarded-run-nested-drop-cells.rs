GuardedRunNestedDropCells => {
    id: "guarded-run-nested-drop-cells",
    assumed: "A guarded Codeunit.Run nested in another guarded run, which fails with code Dialog and has marked tables with Consistent(false) since it started (each mark held by the variable that set it, a database record other than the nested run's argument), returns No and drops its marks, whatever CommitBehavior (Ignore, Error or none) the procedure that holds the call has, when the outer run began with no CommitBehavior scope, no Commit ran since the nested run started, it is the first nested drop of the outer run, and the nested run has no argument or a database record argument with no filter that it left as it was and that did not set, release or lift a mark; a record argument whose table a mark names is served when that table is the one mark. The outer run then ends with code Dialog (Error with a text or without) or normally, with no mark before or after, no Commit since it started and no run around it, when its codeunit is SingleInstance with a TableNo and the caller ran it with a database record argument that has no filter. Any other end of the outer run refuses.",
    tests: "The neighbor app tests/neighbors/fix-6924-clearall-nested-consistent (the cells of GRN Tests and one test per refused neighbor). Reported by an ISV suite on al-runner issue 6924 (the posting preview run of a document check codeunit).",
    probe: "Corpus PR 2340 (merged, pin pending), tests/al-language/datatypes/record/consistent/GRNMode.Codeunit.al, test codeunit 82143 \"GRN Tests\": 36 cells Nested_<Behavior>_<Nested>_<OuterEnd> identical on each BC major of the corpus CI. Not measured: a Commit or write in the outer codeunit before or after the nested call, a nested run that ends normally while holding a mark, a caller that does not Commit, an outer run with no argument or a temporary one, an outer codeunit that is not SingleInstance, a nested run that marks through its record argument.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2340:"GRN Tests""#],
        since: "2026-12-17",
    },
}
