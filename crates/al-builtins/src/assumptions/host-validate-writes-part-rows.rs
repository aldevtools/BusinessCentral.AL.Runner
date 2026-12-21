HostValidateWritesPartRows => {
    id: "host-validate-writes-part-rows",
    assumed: "After a SetValue of a field of a top-level Card, ListPlus or Worksheet host whose validate ran a Record Insert, Modify, Delete, Rename or ModifyAll (also a ModifyAll over no row) on the table its one visible ListPart shows, and returned without an error and without CurrPage.SaveRecord, the part reloads inside the SetValue: it reads its rows where it stands, then from its first row, and stands on the row it stood on again (on its first row when the validate deleted that row). A validate that raised an error, that wrote another table or only read the part's table, or a Commit in the validate, reloads nothing (main's path). When the validate called CurrPage.Update first, only the read from the first row is added, with the part on the first row of two. The part declares OnAfterGetRecord and OnAfterGetCurrRecord, no OnFindRecord or OnNextRecord, no extension and no subscriber, shows a stored table, and stands on a stored row it holds no edit on, with a view of two rows (or one row left after the delete). The first read of the reloaded part after the SetValue saves nothing and is not refused. Flagged: every reload. A host with two parts, a Document host, and any other view keep main's path.",
    tests: "No Microsoft test run on BC for this shape here. The reporter of al-runner issue 11038 gives the repro on real BC 28.4 (cells A, C and D of the issue).",
    probe: "Corpus branch p1220-probe-part-reload (no pull request yet), tests/al-language/pages/parts/HostValidateWritesPartRowsMatrix.al, local BC 27.5, 28.5 and 29.0 identical: A_AlwaysPart_NoReadBefore :626, C_AlwaysPart_ReadBefore :675, Pos1 :785, Pos2 :815, Src1 :845, Src3 :962, Src4 :990, Src5 :1018, Err1 :1046, Upd1 :1077, Upd2 :1103, LP2 :1221, WS1 :1245, WS2 :1271, controls O1 :734 and O2 :758.",
    awaiting: Awaiting {
        issues: &[11038],
        cases: &["no-open-probe:HostValidateWritesPartRowsMatrix"],
        since: "2026-12-21",
    },
}
