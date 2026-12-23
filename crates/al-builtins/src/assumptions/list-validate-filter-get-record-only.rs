ListValidateFilterGetRecordOnly => {
    id: "list-validate-filter-get-record-only",
    assumed: "On a Worksheet or List page run modally over a temporary record, with OnAfterGetRecord and none of OnAfterGetCurrRecord, OnNewRecord, OnFindRecord and OnNextRecord, no part and no subscriber, ascending primary-key view without marks, the OnValidate of a control whose only CurrPage call is CurrPage.Update(false) and that changed the filters of the page's record leaves the page as on a page that also declares OnAfterGetCurrRecord: on the row it stands on when the new view still holds it, else on the next row of the new view after the old key, else on the row before it, else on no row; the client reads the rows as after an action, without the OnAfterGetCurrRecord. Every filter before and after is in filter group 0 on a stored field, and the table holds no more rows than one load of the client. The page type (Worksheet or List), one page extension of the same app with its own header field or none, LookupMode on or off, the kind of the filter (one value on a key field, a range on a field outside the key, one value on a field outside the key, a filter on a field of a table extension, a second filter after a first) and the start row (first, middle, last) give the same result in every cell. Every other shape (Update(true), OnFindRecord or OnNextRecord, a filter in filter group 2, a subscriber, more rows than one load) keeps the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 6924.",
    probe: "Corpus PR 2571, tests/al-language/testpage/currpage-update-header-field/WrTests.al (codeunit 64369, variants W, X, L and LX; variant C declares both row triggers).",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2571:"LT WR Receipt Lines Tests""#],
        since: "2026-12-23",
    },
}
