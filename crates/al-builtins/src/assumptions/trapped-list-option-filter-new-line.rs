TrappedListOptionFilterNewLine => {
    id: "trapped-list-option-filter-new-line",
    assumed: "An editable List that the static Page.Run(Id, Rec) ran, caught by TestPage.Trap, shows its blank line after the rows when the record filters an Option field to one value the blank row does not hold (the walk of the rows ends in a row with Id 0), where Page.RunModal(Id, Rec) in lookup mode shows none (corpus:\"LT CE Page Run Tests\"/RunModal_OptionFilter_RowsAndNewRowDefault). Measured for an Option field with a range on a Code field next to it; the other filters do not decide the blank line on this route (the cells `ft`, `ff` and `fresh` of P15_Reads show it with a Boolean filter, a Code range or no filter), so the rule does not read them. An Enum field and every other route keep main's rule (al-vm pages/open/page_open.rs `enum_filter_excludes_blank`).",
    tests: "No Microsoft test: al-runner issue 10498. Corpus PR 2058 (aldevtools/BusinessCentral.AL.Language.Tests) at fa3b55c6, measured on a local service tier of the newest supported major: tests/al-language/testpage/filters/HandedFilterPageFacts.al, codeunit \"TP PF Tests\": P15_Reads :2313 (`opt`).",
    probe: "Corpus PR 2058 (open): the cell above on every supported major in its CI.",
    awaiting: Awaiting {
        issues: &[10498],
        cases: &[r#"corpus-pr2058:"TP PF Tests"/P15_Reads"#],
        since: "2026-12-09",
    },
}
