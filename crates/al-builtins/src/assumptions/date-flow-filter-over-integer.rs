DateFlowFilterOverInteger => {
    id: "date-flow-filter-over-integer",
    assumed: "A CalcFormula condition field(filter(F)) on a stored Integer field of the source table, where F is a FlowFilter of type Date, compares the Integer with a number for each date of the filter: twice the number of the day (0001-01-01 is day 1) plus 731, one more for a closing date, and 0 for the blank date. 1753-01-01 is 1280543, 2026-01-10 is 1479983. The filter then selects by number: a range, an open range, <, >, <>, one date, a list, two quotes and a reversed range (no row); an open start also selects negative numbers. Served for CalcFields on a Record variable (al-vm flowfield_readers.rs Session::dates_over_integer) when no other condition of the formula is on the same field; every other reader, every other filter form and a date before 0001-01-03 (an error on Business Central) are refused.",
    tests: "No Microsoft test. corpus:\"FFM SumAvg Tests\"/FlowFieldSum_WhereMixed_UnsetAndSet pins one range that starts in 2026 over rows that hold 1 to 7: no row. Measured on a local Business Central 28.5 OnPrem W1: 204 generated filters over rows whose Integer stands at and next to the numbers of 0001-01-03, 1753-01-01, 1900-01-01, 2026-01-10, 2026-02-10 and 9999-12-31, at 0 and below 0.",
    probe: "objects/table/properties/calcformula/FFMSumAvgTests.Codeunit.al of corpus PR @@N@@ (open): codeunit FFM SumAvg Tests, the tests FlowFieldSum_DateFilterOverInteger_*.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr@@N@@:"FFM SumAvg Tests"/FlowFieldSum_DateFilterOverInteger_OneDate_MatchesItsNumber"#, r#"corpus-pr@@N@@:"FFM SumAvg Tests"/FlowFieldSum_DateFilterOverInteger_ClosingDate_MatchesTheNextNumber"#, r#"corpus-pr@@N@@:"FFM SumAvg Tests"/FlowFieldSum_DateFilterOverInteger_Range_MatchesTheNumbersBetween"#, r#"corpus-pr@@N@@:"FFM SumAvg Tests"/FlowFieldSum_DateFilterOverInteger_OpenRangeAndComparison"#, r#"corpus-pr@@N@@:"FFM SumAvg Tests"/FlowFieldSum_DateFilterOverInteger_ListAndBlank"#],
        since: "2026-12-25",
    },
}
