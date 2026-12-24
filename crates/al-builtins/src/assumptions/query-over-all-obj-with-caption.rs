QueryOverAllObjWithCaption => {
    id: "query-over-all-obj-with-caption",
    assumed: "Query.Open of a query object without a trigger raises `A query cannot be based on a virtual table. Please contact your system administrator.` when a data item is AllObjWithCaption: as the one data item (plain columns, Object Subtype as a column, a Count per subtype, a run-time filter on Object Subtype), or joined to a table of the app, as the inner data item (inner, left, right and full outer join) or as the outer one (a link from Object Subtype to a Text or a Code field; inner, left and full outer join).",
    tests: "No Microsoft test.",
    probe: "Corpus PR TODO-CORPUS-PR (aldevtools/BusinessCentral.AL.Language.Tests, open), measured on local BC with a standalone app.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[],
        since: "2026-12-24",
    },
}
