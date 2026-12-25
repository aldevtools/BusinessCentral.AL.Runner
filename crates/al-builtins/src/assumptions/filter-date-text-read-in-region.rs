FilterDateTextReadInRegion => {
    id: "filter-date-text-read-in-region",
    assumed: "Inside a report that has a format region, SetFilter of a Date field and SetView read a day written as GetFilter writes it there, with two digits for day, month and year (1950 to 2049), in the order of the region: de-DE `05.03.31` and ja-JP `31/03/05` are 5 March 2031. The regions: de-DE, fr-FR, en-GB, ja-JP, sv-SE, da-DK, nl-NL, de-CH, it-IT, es-ES, nb-NO, es-ES_tradnl after CurrReport.Language := 1034 and de-AT after 3079. A single day or the end of a range; Record.SetFilter, FieldRef.SetFilter, Query.SetFilter and SetView. A date typed in any other form keeps the reading it has outside a report.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2756 (open), tests/al-language/objects/report/properties/formatregion/RPTFilterTextRegionTests.Codeunit.al, the tests ReadBackBySetFilter (14 regions, 8 days each) and ReadBackBySetView (de-DE and sv-SE).",
    awaiting: Awaiting { issues: &[11506], cases: &[r#"corpus-pr2756:"RPT FilterText Region Tests""#], since: "2026-12-24" },
}
