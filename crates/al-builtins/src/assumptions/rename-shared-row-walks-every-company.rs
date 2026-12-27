RenameSharedRowWalksEveryCompany => {
    id: "rename-shared-row-walks-every-company",
    assumed: "`Rename` of a row of a `DataPerCompany = false` table also rewrites the rows that relate to it in every other company's per-company tables, by the same relation arms as in the record's own company, whether the record is in the session's company or in another one. Other companies are walked in name order; what is observable of that order is not measured. A row that follows where the related table has a subscriber to its modify or rename events, or a table extension of the renamed table has `OnAfterRename`, is refused (issues 12231, 12232). A key that does not convert to the related field while another company has rows is refused.",
    tests: "No Microsoft test. al-runner issue 11499.",
    probe: "Corpus PR 2687 (open), codeunit \"WB7 Rename Cascade Tests\": SharedParent_ChangeCompany_*, SharedParent_Plain_*, SharedParent_RecordRefOpen_ChildrenBoth and SharedParentKeyChild_*, measured on a local BC on 28 series, minor 5, and on 29.0.",
    awaiting: Awaiting {
        issues: &[11499],
        cases: &[r#"corpus-pr2687:"WB7 Rename Cascade Tests""#],
        since: "2026-12-27",
    },
}
