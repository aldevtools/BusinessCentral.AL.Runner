PageCaptionByPageType => {
    id: "page-caption-by-page-type",
    assumed: "`TestPage.Caption()` of a page over a source table that assigned no caption: a NavigatePage shows the page caption alone on every route, on a stored row, a new record and an empty view, also when it names DataCaptionFields or a DataCaptionExpression (the expression is not shown); a StandardDialog never has `New - ` in front; a new record of a ListPlus, or of a List without DataCaptionFields and DataCaptionExpression, that has no filter shows `New - ` and the page caption; a ListPlus that has no filter and no DataCaptionExpression shows its stored row as a Card does. Flagged: such a read.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMb ByPageType\".",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr2511:"PAG OMb ByPageType""#],
        since: "2026-12-22",
    },
}
