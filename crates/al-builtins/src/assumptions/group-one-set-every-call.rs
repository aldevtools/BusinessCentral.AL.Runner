GroupOneSetEveryCall => {
    id: "group-one-set-every-call",
    assumed: "A filter set in filter group 1 is a property of the table in the session. A Record or RecordRef call of a variable that does not hold it, database or temporary, behaves as if the variable carried the set in its own filter group 1. The set has filters on stored or FlowFilter fields of the forms `group-one-filter-forms-other-variable` names, or on Lookup and Exist FlowFields of type Integer, Option, Date, Boolean, Enum or Code. Get, GetBySystemId and a write by primary key take effect on rows outside the set, and LoadFields after such a Get returns true. SetView and SetRecFilter of a variable that stands in filter group 1, and CopyFilter into one, write the table's set for every variable, also when the table has none yet and also when the variable is a temporary Record or RecordRef: each field they filter gets the new filter, the others stay. CopyFilter of a field without a filter onto a field of the set takes that filter away; SetView('') changes nothing. A record that holds a set on a stored field or a Lookup FlowField, handed by value from a codeunit to a codeunit's procedure, hands the set over: the callee reads it, and its filter calls in filter group 1 change it for every variable. Still refused, each with its condition: Truncate, rows the runtime reads itself, a write that raises a global database trigger, CopyFilter from filter group 1 of a field in the set, LoadFields of a row outside the filters by a temporary record or one with filters of its own, a holder of an Exist FlowField or FlowFilter set handed by value, a filter on another FlowField or field type.",
    tests: "No Microsoft test. Three standalone apps on a local BC container of the 28 series, minor 5 (2026-12-29): 138 calls, each under four sets (a stored Enum field, a FlowFilter, a Lookup FlowField, an Exist FlowField with a FlowFilter), 85 calls, each under two sets (a stored Enum field, a Lookup FlowField), and a third app for SetView, SetRecFilter, CopyFilter and SetRange in filter group 1 by a temporary Record or RecordRef, whose corpus tests follow.",
    probe: "Corpus PR 3070 (datatypes/record/filtergroup/G1CallsUnderSet.al) and corpus PR 3071 (datatypes/record/filtergroup/G1ShapesUnderSet.al), both open.",
    awaiting: Awaiting {
        issues: &[12500],
        cases: &[
            r#"corpus-pr3070:"REC G1C Calls Tests""#,
            r#"corpus-pr3071:"REC G1T Stored Set""#,
            r#"corpus-pr3071:"REC G1T Lookup Set""#,
        ],
        since: "2026-12-29",
    },
}
