NumericViewBooleanFilter => {
    id: "numeric-view-boolean-filter",
    assumed: "GetView(false) of a Record or RecordRef, and FilterPageBuilder.GetView(Name, false), write a filter on a Boolean field in the numeric form: true is `1(1)`, false `1(0)`, not true `1(<>1)`. GetView(true) keeps `FILTER(true)`.",
    tests: "No Microsoft test. A second builder's view of a Boolean filter refused while this behavior was not measured (al-runner issue 7632).",
    probe: "Corpus PR 2800 (open), tests/al-language/pages/filterpagebuilder, codeunit \"PAG FPH Cells V\", V_Bool_Record_true, V_Bool_Record_false, V_Bool_RecRef_true, V_Bool_RecRef_false, V_Bool_Builder_true, V_Bool_Builder_false, V_Bool_RecordNot, on the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[7632],
        cases: &[r#"corpus-pr2800:"PAG FPH Cells V""#],
        since: "2026-12-25",
    },
}
