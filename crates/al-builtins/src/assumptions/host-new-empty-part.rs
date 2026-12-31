HostNewEmptyPart => {
    id: "host-new-empty-part",
    assumed: "TestPage.New() on a host page runs no trigger of its part that shows no row (part page, page extensions, event subscribers) and leaves the part owing its round, OnNewRecord and OnAfterGetCurrRecord on the blank line, as often as at the open of the host: six times on a host opened for edit, twice on one opened for view. The host is a Card, Document, ListPlus, List or Worksheet page that is no part. The part is a ListPart without OnFindRecord, linked by one field, const or filter entry or not linked, without a Provider; on a host opened for edit it is not in the FactBoxes and neither its control nor its page says that it takes no line. The round runs before the first of: a SetValue of the key (of any field on a List), an action of the host, a read of a part control. An action of a field-linked part on a Card, Document or ListPlus host opened for edit stores the host first, and a failed insert there is refused. On a Document opened for view a non-key field runs the round twice, and then only host reads and Close go on. Reads of the host and Close run nothing. xRec of a part that showed no row before New() is blank. Every other call on that line keeps what the runner did without this entry.",
    tests: "corpus PR 2952 (\"HNE Tests\", merged, not pinned yet): the NewRunsNoPartTrigger cases and the Key cases of a Document opened for edit and for view. A second corpus pull request adds the call, part property and link validation cases to the same codeunit.",
    probe: "Delete at the corpus bump that pins the \"HNE Tests\" cases, when they pass.",
    awaiting: Awaiting {
        issues: &[12042],
        cases: &[
            r#"corpus-pr2952:"HNE Tests"/HostNew_Card_ViewActRow_NewRunsNoPartTrigger"#,
            r#"corpus-pr2952:"HNE Tests"/HostNew_Document_TypedNew_NewRunsNoPartTrigger"#,
            r#"corpus-pr2952:"HNE Tests"/HostNew_Document_EditRow_Key_KeyRunsPart6Times"#,
        ],
        since: "2026-12-31",
    },
}
