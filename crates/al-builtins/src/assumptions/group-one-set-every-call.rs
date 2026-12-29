GroupOneSetEveryCall => {
    id: "group-one-set-every-call",
    assumed: "A filter set in filter group 1 is a property of the table in the session. A Record or RecordRef call of a variable that does not hold it, database or temporary, behaves as if the variable carried the set in its own filter group 1. The set has filters on stored or FlowFilter fields of the forms `group-one-filter-forms-other-variable` names, or on Lookup and Exist FlowFields of type Integer, Option, Date, Boolean, Enum or Code. Get, GetBySystemId and a write by primary key take effect on rows outside the set. SetView and SetRecFilter of a variable that stands in filter group 1 replace the set's filter of each field they filter and keep the others. Still refused, each with its condition: Truncate, rows the runtime reads itself, a write that raises a global database trigger, a copy whose source holds group 1 filters of its own, CopyFilter in group 1 of a field in the set, a filter on another FlowField or field type.",
    tests: "No Microsoft test. A standalone app on a local BC container of the 28 series, minor 5 (2026-12-29): 138 calls, each under four sets (a stored Enum field, a FlowFilter, a Lookup FlowField, an Exist FlowField with a FlowFilter).",
    probe: "Corpus branch probe/12500-group1-calls (pull request not opened yet).",
    awaiting: Awaiting {
        issues: &[12500],
        cases: &[],
        since: "2026-12-29",
    },
}
