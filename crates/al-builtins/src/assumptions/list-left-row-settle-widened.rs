ListLeftRowSettleWidened => {
    id: "list-left-row-settle-widened",
    assumed: "On a List over a stored table opened by the test with OpenEdit or OpenView, with OnAfterGetCurrRecord and none of OnAfterGetRecord, OnNewRecord, OnFindRecord and OnNextRecord, no part, ascending primary-key view without marks and one single-value filter on a field outside the primary key, the OnValidate of a control bound to a page variable that calls CurrPage.SaveRecord() and CurrPage.Update(false) and sets that filter in filter group 0 or 2, before or after the Update, leaves the page on the next row of the new view after the old key, else the row before it, with one OnAfterGetCurrRecord, and on no row with an empty view (OpenEdit: OnAfterGetCurrRecord twice, OpenView: none): in all eight combinations of open mode, filter group and filter before or after the Update, the page's last row being the first of the view or the view empty included. The page may declare OnInit or OnOpenPage, Editable, Visible and ShowCaption on controls, DelayedInsert true or false, DataCaptionExpression, CurrPage.Editable and LookupMode calls (not CurrPage.Editable(false) in OnOpenPage under OpenEdit), one page extension (OnOpenPage, OnAfterGetCurrRecord and OnAfterValidate triggers, extra fields) and subscribers to OnOpenPage and OnAfterGetCurrRecord only. The result is the same for those pages as for the plain page. Measured on BC 27.5, 28.5 and 29.0 alike, standalone and in the corpus app. Every other shape (SaveValues, CurrPage.SetTableView, OnAfterGetRecord, Card and Worksheet pages, Update(true), OpenNew, parts, several header fields in one test, two page extensions, other sorting, filters of other forms or on a primary-key field, other source tables) keeps the refusal.",
    tests: "No Microsoft test: al-runner issues 6924 and 11014.",
    probe: "Corpus branch p1220-probe-sales-prices-shape (head 0af14ce00; pull request not opened yet), tests/al-language/testpage/SpPropertyTests1.al:26 to SpFullTests.al:139.",
    awaiting: Awaiting {
        issues: &[6924, 11014],
        cases: &["no-open-probe:SalesPricesShape"],
        since: "2026-12-20",
    },
}
