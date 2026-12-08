OnopenpageFirstRowFindForward => {
    id: "onopenpage-first-row-find-forward",
    assumed: "A page that declares OnFindRecord, whose own OnOpenPage left Rec on the first row of its view, is asked `=>` (not `=><`) by the first OnFindRecord of its open (al-vm pages/open/first_row_which.rs `onopenpage_left_rec_on_the_first_row`). Flagged: only the measured shapes, each with every fact the cells have: a List of its own opened by OpenView, OpenEdit, a trapped static Page.Run(Id) or a static Page.RunModal(Id) whose result is not used, or an unlinked ListPart at its first fill in a plain Card over a temporary source opened with OpenView; the page unextended, with no subscriber, declaring OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord; a source in its primary key, ascending, with no mark, and either no filter (temporary or database source) or, on a temporary source, one SetRange of both ends on its one-field primary key; OnOpenPage moved Rec (by FindFirst or Get, which the runner does not tell apart). Every other shape with Rec on the first row keeps `=><`, main's answer.",
    tests: "No Microsoft test. The probe's CI on every BC version the corpus CI runs (corpus PR 2044, head 39bf4a58, 7 of 7 passing; observe round a8951f16 for the Get, filtered and database cells, asserted at fd6bf6fe): `F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;` in every first-row cell, `F:=>=Yes;R:R2;...` in the filtered one.",
    probe: "Corpus PR 2044 (branch fb-10481-open-first-row-which), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al at fd6bf6fe, codeunit 68775 \"LT OFR Tests\": :336 List_OpenView_FirstRow, :366 List_OpenEdit_FirstRow, :383 List_Run_FirstRow, :402 List_RunModal_FirstRow, :421 Host_OpenView_PartFirstRow, :440 List_OpenView_GetFirstRow, :450 List_OpenView_FilteredFirstRow, :460 RealList_OpenView_FirstRow; controls :346 List_OpenView_SecondRow and :356 List_OpenView_NoFind. Not measured: the first open of the page in the session (every cell opens the page once before; the runner does not tell the two apart).",
    awaiting: Awaiting {
        issues: &[10481],
        cases: &[
            r#"corpus-pr2044:"LT OFR Tests"/List_OpenView_FirstRow"#,
            r#"corpus-pr2044:"LT OFR Tests"/List_OpenEdit_FirstRow"#,
            r#"corpus-pr2044:"LT OFR Tests"/List_Run_FirstRow"#,
            r#"corpus-pr2044:"LT OFR Tests"/List_RunModal_FirstRow"#,
            r#"corpus-pr2044:"LT OFR Tests"/Host_OpenView_PartFirstRow"#,
            r#"corpus-pr2044:"LT OFR Tests"/List_OpenView_GetFirstRow"#,
            r#"corpus-pr2044:"LT OFR Tests"/List_OpenView_FilteredFirstRow"#,
            r#"corpus-pr2044:"LT OFR Tests"/RealList_OpenView_FirstRow"#,
        ],
        since: "2026-12-08",
    },
}
