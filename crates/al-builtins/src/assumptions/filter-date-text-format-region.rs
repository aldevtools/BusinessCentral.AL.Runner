FilterDateTextFormatRegion => {
    id: "filter-date-text-format-region",
    assumed: "Inside a report that has a format region, the text of a filter value on a Date field in the years 2031 to 2049, no closing date, is the text Format(Date) gives there: the day, month and separator order of the region and a two-digit year (de-DE `05.03.39`, sv-SE `39-03-05`). Read by GetFilter, GetFilters and FieldRef.GetFilter, a single day or a range. The region: set by CurrReport.FormatRegion to de-DE, fr-FR, en-GB, ja-JP, sv-SE, da-DK, nl-NL, de-CH, it-IT, es-ES or nb-NO, to es-ES_tradnl after CurrReport.Language := 1034 and to de-AT after 3079, or the FormatRegion property de-DE (also replaced by sv-SE in OnPreReport) or zz-ZZ. The text of an earlier or later year is Format's too, without this entry, and a closing date refuses.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2756 (open), tests/al-language/objects/report/properties/formatregion/RPTFilterTextRegionTests.Codeunit.al, 18 tests, one of them for a closing date: reports started by Run and by SaveAs, before and after the region is set, in OnInitReport, OnPreReport, OnAfterGetRecord and OnPostReport.",
    awaiting: Awaiting { issues: &[11506], cases: &[r#"corpus-pr2756:"RPT FilterText Region Tests""#], since: "2026-12-24" },
}
