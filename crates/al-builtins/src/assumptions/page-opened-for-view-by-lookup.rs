PageOpenedForViewByLookup => {
    id: "page-opened-for-view-by-lookup",
    assumed: "A Card or a Document that the platform opens for TestField.DrillDown() over a DrillDownPageId or for TestField.Lookup() over a TableRelation opens for view (al-vm pages/relation_lookup.rs `opens_for_view`): TestPage.Editable() and Editable() of a field of Rec read No, a page variable Yes, the built-in Edit action is enabled and View is not, its parts open for view, and a FlowField of a Card or a Document whose control says Visible = false is not calculated. CurrPage.Editable() in the page's own code reads No for a drill-down and Yes for a lookup. The mark is set only where the answer depends on the mode. Another page type opens for edit as before.",
    tests: "No Microsoft test is counted here.",
    probe: "Corpus PR 2823, tests/al-language/pages/parts/PartLockAfterChanges.al (codeunit 68014 \"LT PLN Tests\"), open: OpenedByDrillDown_* and OpenedByLookup_* of a Card and a Document. Measured on the 28 series, minor 5, only, until its corpus run has finished.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2823:"LT PLN Tests""#,
        ],
        since: "2026-12-25",
    },
}
