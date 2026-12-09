CardActionFilteredRowLands => {
    id: "card-action-filtered-row-lands",
    assumed: "An action of a Card that sets filters the row the Card shows does not pass, the row itself unchanged, leaves the Card on the row Find('=><') finds from it (the next row that passes, else the row before), with or without the action's own FindFirst or CurrPage.Update(false); with no row that passes the Card closes and the TestPage is not open any more (The TestPage is not open. on the next read, Next and Close). Measured on a Card over a stored table opened with OpenView, at the top level, still in view mode, standing on a stored row that is neither new nor changed, whose Rec had no filter, no MarkedOnly and the primary key ascending when the action started, with no trigger but OnOpenPage, no page extension trigger and no subscriber (al-vm pages/card_action_landing.rs); every other page and route keeps main's row.",
    tests: "No Microsoft test: al-runner issue 10498. Corpus PR 2058 (aldevtools/BusinessCentral.AL.Language.Tests) at fa3b55c6, measured on a local service tier of the newest supported major: tests/al-language/testpage/filters/HandedFilterPageFacts.al, codeunit \"TP PF Tests\": Card_ActionFiltersItsOwnRowAway :2713; tests/al-language/testpage/filters/HandedFilterSources.al, codeunit \"TP Handed Source Tests\": Card_FiltersBySource :1529 (`action`).",
    probe: "Corpus PR 2058 (open): the cells above on every supported major in its CI.",
    awaiting: Awaiting {
        issues: &[10498],
        cases: &[r#"corpus-pr2058:"TP PF Tests"/Card_ActionFiltersItsOwnRowAway"#, r#"corpus-pr2058:"TP Handed Source Tests"/Card_FiltersBySource"#],
        since: "2026-12-09",
    },
}
