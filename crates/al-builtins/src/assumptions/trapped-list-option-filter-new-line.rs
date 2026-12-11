TrappedListOptionFilterNewLine => {
    id: "trapped-list-option-filter-new-line",
    assumed: "An editable List that the static Page.Run(Id, Rec) ran, caught by TestPage.Trap, shows its blank new line (Id 0, the field defaults, no value from the filter) as the last row after the rows that match, also when the record filters an Option field to one value the blank row does not hold, alone or next to exactly one Boolean filter, Integer range or Code range, all in filter group 0, where Page.RunModal(Id, Rec) in lookup mode shows none (corpus:\"LT CE Page Run Tests\"/RunModal_OptionFilter_RowsAndNewRowDefault). Two Option filters, an Option filter in another filter group and more than two filters keep main's rule. Every other filter set keeps the blank line by main's rule already (a range or two values of an Option, a Boolean, an Integer or a Code filter, no filter, Page.Run(Id), OpenEdit: the same cells). An Enum field and every other route keep main's rule (al-vm pages/open/page_open.rs `enum_filter_excludes_blank`).",
    tests: "No Microsoft test: al-runner issue 10498. Corpus PR 2058 (aldevtools/BusinessCentral.AL.Language.Tests) at c322d074, measured on a local service tier of the newest supported major: tests/al-language/testpage/filters/HandedFilterCardLanding.al, codeunit \"TP CL Tests\": EditableList_OptionCells :1179 (b1a, b1b, b1c, b2a, b2b), EditableList_OptionRangeCells :1197 (b3, b4a, b4b), EditableList_OtherCells :1211, EditableList_NoFilter :1229; tests/al-language/testpage/filters/HandedFilterPageFacts.al, codeunit \"TP PF Tests\": P15_Reads :2309 (`opt`).",
    probe: "Corpus PR 2058 (open): the cells above on every supported major in its CI.",
    awaiting: Awaiting {
        issues: &[10498],
        cases: &[r#"corpus-pr2058:"TP CL Tests"/EditableList_OptionCells"#, r#"corpus-pr2058:"TP CL Tests"/EditableList_OptionRangeCells"#, r#"corpus-pr2058:"TP CL Tests"/EditableList_OtherCells"#, r#"corpus-pr2058:"TP CL Tests"/EditableList_NoFilter"#, r#"corpus-pr2058:"TP PF Tests"/P15_Reads"#],
        since: "2026-12-09",
    },
}
