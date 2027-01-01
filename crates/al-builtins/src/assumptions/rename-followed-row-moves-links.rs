RenameFollowedRowMovesLinks => {
    id: "rename-followed-row-moves-links",
    assumed: "When a `Rename` of a database record of another company than the session's, in a program that compiles the Record Link table, changes the primary key of a related row (its relation field is a key field), that row's Record Link rows move to its new RecordId: for a per-company table those whose Company is the row's company, for a `DataPerCompany = false` table every one. The rows of the session's company, of another company and with a blank Company of a per-company row keep the old one. A related row whose key stays keeps its links. A related row of a `TableType = CRM` table keeps them too (not measured).",
    tests: "No Microsoft test. al-runner issue 11499.",
    probe: "Corpus PR 2687 (open), codeunit \"WB7 Rename Cascade Tests\": Links_ParentAndChild_* and ChildRowLinks_*, measured on a local BC on 28 series, minor 5, and on 29.0.",
    awaiting: Awaiting {
        issues: &[11499],
        cases: &[r#"corpus-pr2687:"WB7 Rename Cascade Tests""#],
        since: "2026-12-27",
    },
}
