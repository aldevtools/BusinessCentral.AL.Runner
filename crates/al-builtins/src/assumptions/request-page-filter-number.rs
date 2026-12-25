RequestPageFilterNumber => {
    id: "request-page-filter-number",
    assumed: "TestRequestPage.<data item>.GetFilter of a Boolean, Option (without OptionCaption) or Enum (without value captions) filter of a stored field in filter group 0, one value or a..b, that SetRange, SetFilter or CopyFilters (the writers with a reading cell, records/filter_writer.rs) left on the data item's record when the request page opened (OnOpenPage, or the record handed to SetTableView) reads the number: SetRange(Flag, true) reads `1`, SetRange(Kind, Kind::A, Kind::C) reads `0..2`. An OR of values keeps its text (`B|C`), and so does a filter the handler's SetFilter wrote, and one that SetView, Copy or SetRecFilter put there.",
    tests: "No Microsoft test: al-runner issue 11076 (the reporter measured the same cells on a real service tier). Corpus PR 2443 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/reports/request-page/RptFilters.al.",
    probe: "Corpus PR 2443 (merged, not pinned yet), tests/al-language/reports/request-page/RptFilters.al: the TestRequestPage_GetFilter_* and TestRequestPage_SetFilter_* tests.",
    awaiting: Awaiting {
        issues: &[11076],
        cases: &[r#"corpus-pr2443:"LT RpT Filters""#],
        since: "2026-12-24",
    },
}
