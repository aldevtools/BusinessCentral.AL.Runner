RequestPageFilterNumber => {
    id: "request-page-filter-number",
    assumed: "TestRequestPage.<data item>.GetFilter reads the stored number of a filter the data item holds in filter group 0 when the request page opens: a filter of one value, `a..b` with two different values, or `<>a`, on a stored Boolean, Option (with an OptionCaption or without, without OptionCaptionML) or Enum field (with value captions or without, without CaptionML), each value a member with a name: SetRange(Flag, true) reads `1`, SetRange(Kind, Kind::A, Kind::C) reads `0..2`, an Enum value reads its ordinal. `a|b` on an Option with an OptionCaption reads the captions. The filter came from the record of a static run, SetTableView, the stored values, the parameters text of RunRequestPage, or a record method in OnOpenPage on a field without a filter; the same filter written again after the open reads the same. Main's text, not through this entry: `a|b` on the other fields, a filter the handler's SetFilter wrote, a filter other than the one of the open, a filter OnInit or OnOpenPage wrote over another one of the same field, a filter a RunRequestPage holds over a SetTableView filter of the same field, the filters of a report extension's data item, and every filter on the page of a RunRequestPage of a report that saves values.",
    tests: "No Microsoft test: al-runner issue 11076 (the reporter measured the same cells on a real service tier). Corpus PR 2763 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/reports/request-page/RptFilterSources.al: the OpenPage_*, RecordArgument, SetTableView, SavedFrom*, Parameters* and AfterOpen_*_SameFilter tests.",
    probe: "Corpus PR 2763 (open), tests/al-language/reports/request-page/RptFilterSources.al, measured on a local BC of the 28 series; corpus PR 2443 (merged, not pinned yet), tests/al-language/reports/request-page/RptFilters.al: the TestRequestPage_GetFilter_* and TestRequestPage_SetFilter_* tests.",
    awaiting: Awaiting {
        issues: &[11076],
        cases: &[
            r#"corpus-pr2763:"RF7 Request Filter Tests""#,
            r#"corpus-pr2443:"LT RpT Filters""#,
        ],
        since: "2026-12-24",
    },
}
