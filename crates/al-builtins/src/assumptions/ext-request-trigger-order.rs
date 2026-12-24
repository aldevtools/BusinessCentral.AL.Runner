ExtRequestTriggerOrder => {
    id: "ext-request-trigger-order",
    assumed: "The triggers on the request pages of reportextensions that change the run (al-sema lower/ext_request_page.rs `unmeasured_trigger_step` refuses what is not measured), run in object id order of the extensions, whatever their number, file, declaration order or name (`order_assumption`). OnOpenPage and OnClosePage: the report's own trigger first, then each extension's. A SetValue on a base field that `modify` blocks give triggers: every extension's OnBeforeValidate, then the base field's OnValidate, then every extension's OnAfterValidate. Served when the request page opens, for every shape but one extension without OnBeforeValidate and two extensions in one file declared in id order without validate triggers, which the corpus pins. Extensions of several apps run in the run order of `ext_order.rs`; one extension in each of apps on a dependency path is pinned too (Y64XappRunOrder.al:130-146).",
    tests: "No Microsoft test reaches this shape.",
    probe: "Corpus PR 1927 (aldevtools/BusinessCentral.AL.Language.Tests, merged, not pinned yet), tests/al-language/reports/extensions/ReportExtRequestPageTriggerOrder.al: one extension :816, two with the higher id declared first :842 and :868, two in two files :894 and :920, three :946, three with Cancel :972. Measured on a local BC of each supported major with the same values.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr1927:"RXO Order Probe""#],
        since: "2026-12-04",
    },
}
