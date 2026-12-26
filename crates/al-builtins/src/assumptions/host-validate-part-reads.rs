HostValidatePartReads => {
    id: "host-validate-part-reads",
    assumed: "The OnValidate of a control on a top-level ListPlus, Card or Document in edit mode that stands on a stored row. (1) A part whose own Visible expression it turns from false to true, inside groups that are visible, reads its rows once at the end of the validate, before the host's refresh: OnFindRecord('=><') from the row its Rec stands on, one load of 20 rows down and one up, under the view its client reads with (that of the open or of the part's last CurrPage.Update, plus the filters the test set; a filter, key or direction the code set without an Update is gone, MarkedOnly stays; a part the test sorted keeps the earlier path). A part without OnAfterGetCurrRecord does this only when it stands on no row or on the first row it holds and asked no Update. (2) A part with OnAfterGetCurrRecord whose procedure ran the part's CurrPage.Update reads after the host's refresh, from the row its client stands on, with the filters on its Rec and OnFindRecord('=>'), '=<' in a descending view, '=><' when the part stands on no row or nothing is found; also a part that stays hidden. When code of the part moved its Rec off the row the client stands on, BC reads that row once more before this read. (3) Nothing found: OnAfterGetCurrRecord, where declared, on the blank row, twice in a host that runs modal. A part read this way is not read again for a write of the same validate. The part is a ListPart on a stored table with OnAfterGetRecord, both or none of OnFindRecord and OnNextRecord, no Provider link, no part of its own, no extension, no subscriber and no unsaved edit. A view in another key than the primary key is read only for a part with OnFindRecord: it reads the standing row once more before '=>' and the found row once more before '='. An editable part may stand on the untouched new line of an empty part, and starts that line again when nothing is found; not in a host that runs modal. Measured with one and with two parts on the host. Every other part keeps the earlier path. Not covered: the triggers a part runs at the open of the host, whose log can be wrong (runner issue 11574), and SetSelectionFilter of a part on no row after it (runner issue 12054).",
    tests: "(none seen)",
    probe: r#"corpus-pr2705:"LT PRV Part Reads Again Tests" (pages/parts/PartReadsAgainHostValidate.al) and corpus-pr2705:"LT PRV Part Reads Cells Tests" (pages/parts/PartReadsAgainHostValidateCells.al), with corpus-pr2906:"LT SFL Tests" (corpus PR 2906) for a part without OnAfterGetCurrRecord: read again, load size, view, row and order of the two reads, on each major."#,
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2705:"LT PRV Part Reads Again Tests""#,
            r#"corpus-pr2705:"LT PRV Part Reads Cells Tests""#,
            r#"corpus-pr2906:"LT SFL Tests""#,
        ],
        since: "2026-12-24",
    },
}
