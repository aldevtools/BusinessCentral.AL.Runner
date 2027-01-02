ConstLinkedPartKeepsRowsAtHostMove => {
    id: "const-linked-part-keeps-rows-at-host-move",
    assumed: "A part whose SubPageLink has only const(..) and filter(..) terms (no field of the host, no Provider), with or without rows over a stored source, without rows over a temporary one, on a top-level Card or Document host: a move of the host from a stored row to a stored row (Next, Previous, First, Last, GoToKey, GoToRecord, a filter set on the host page) does not read the part again. It runs no trigger, shows the rows it read before and keeps its place, on the two older tested majors also when code added, changed or deleted a row since (al-version host_move_rereads_written_part). Pinned and not assumed: a GoToKey of a host opened for view. Not assumed and as before: on the newest tested major a part whose table was written since its last read, on every major a part that stands on a row of a temporary source, a part on which something was typed and is not saved, a host that stood on no row or on a new row when the part was read, another host page type.",
    tests: "None of Microsoft's tests; al-runner issue 11746.",
    probe: "Corpus pull request 2915, codeunit PG ELR Tests: ConstList_*, ConstCard_*, DocConst_*, FilterList_*, ConstRow_*, and ConstTemp_* with *_HostMoves_PartReadsNothing (no write) and *_RowInserted_*, *_RowModified_* and *_RowDeleted_* (after a write, guarded by version).",
    awaiting: Awaiting {
        issues: &[11746],
        cases: &[r#"corpus-pr2915:"PG ELR Tests""#],
        since: "2026-12-26",
    },
}
