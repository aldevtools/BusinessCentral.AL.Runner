ListNewLineCommitSinceNew => {
    id: "list-new-line-commit-since-new",
    assumed: "On a List page's new line that the table field's OnValidate inserted, when a Commit or a rollback ran since New() (so the write log no longer holds the writes before it), and the control's OnValidate then wrote the line exactly once through another record and nothing else before CurrPage.SaveRecord(): the line counts as rewritten, and the save writes Rec over it, as ListNewLineExtraCode.al:443 measures without the Commit (al-vm pages/code_inserted_new_line.rs `inserted_by_table_field`). Every other write sequence after such a Commit keeps the earlier behavior.",
    tests: "No Microsoft test. Main's result on the neighbor tests NewLine_TableFieldInsertsAndCommitsThenControlRewritesTheLine_SaveWritesRecOverTheLine and NewLine_TableFieldCommitsThenInsertsThenControlRewritesTheLine_SaveWritesRecOverTheLine (tests/neighbors/8735-new-line-writes-other-table), not measured on BC.",
    probe: "Corpus issue 1702 (open): a Commit in the table field's OnValidate, after its insert and before it, then the control's rewrite, CurrPage.SaveRecord() and CurrPage.Update(false), on BC 27, 28 and 29.",
}
