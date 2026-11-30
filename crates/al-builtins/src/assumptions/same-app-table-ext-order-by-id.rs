SameAppTableExtOrderById => {
    id: "same-app-table-ext-order-by-id",
    assumed: "Table extensions of one app that declare the same trigger run in ascending object id, whatever their object names and file names: OnBeforeValidate and OnAfterValidate in modify() of a field the extended table declares, with every such extension in that one app, and the table-level triggers (OnBeforeInsert, OnInsert, OnAfterInsert and the same for Modify, Delete and Rename) of extensions of one app. Assumed for two extensions whose name order differs from their id order, and for three extensions in any name order. Pinned already: two extensions whose name order is their id order. Refused: four or more extensions of one app on one Validate, and an assumed pair or triple of one app on a Validate that also runs extensions of another app or on a field a table extension declares. Main's id order, not covered: table-level triggers of four or more extensions of one app, and of extensions of several apps.",
    tests: "No Microsoft test. The probe passes on a local BC of each of the three supported majors (29 of 29, every case in ascending object id). An outside report: two table extensions of one app (50700 \"ALR Reason Ext Z\", 50701 \"ALR Reason Ext A\") with OnAfterValidate on Reason Code.Description run 50700 then 50701 on a W1 BC of the middle supported major, and in swapped ids the other way (al-runner issue 9772).",
    probe: "Corpus PR 1739, table-objects/extensions/same-app-order/SaoOrderTests.al: four tables whose extensions' id, name and file orders disagree pairwise (two extensions) and all three ways (three extensions), through Record.Validate and FieldRef.Validate of a field with and without OnValidate, TestPage SetValue, and Insert, Modify, Delete with triggers and Rename.",
    awaiting: Awaiting {
        issues: &[9772],
        cases: &[r#"corpus-pr1739:"SAO Order Tests""#],
        since: "2026-11-30",
    },
}
