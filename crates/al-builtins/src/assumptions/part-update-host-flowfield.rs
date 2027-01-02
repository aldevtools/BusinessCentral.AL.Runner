PartUpdateHostFlowfield => {
    id: "part-update-host-flowfield",
    assumed: "A part field's `CurrPage.Update()` does not read the host again when the host's stored row is the row the host read apart from FlowFields the page calculated and whose values did not change, and the part stays on its row. Only: a Card host a test opened with OpenEdit (not switched to View and back, not modal, not trapped), not dirty, whose only trigger is OnAfterGetRecord; one part and no hidden one, a ListPart with a repeater over a temporary source, linked by one field, with no SubPageView, Provider or UpdatePropagation and no page trigger of its own; a part row of a view that fits one load, stored, not typed over an earlier edit; no page extension or subscriber on either page; each FlowField a host control shows an Integer sum, not negated, at least one. Every other shape keeps the earlier answer, which reads the host again.",
    tests: "No Microsoft test. al-runner issue 13066 (the probe file is the repro).",
    probe: "Corpus PR 3349, pages/parts/PartUpdateHostFlowField.al (all cells pass on BC 27.5, 28.5 and 29.0), and corpus PR 3356, pages/parts/PartUpdateRowPlaceFlowField.al (the part row's place and the row count, all cells pass on the same versions).",
    awaiting: Awaiting {
        issues: &[13066],
        cases: &[r#"corpus-pr3349:"PAG RU Tests""#, r#"corpus-pr3356:"PAG RV Tests""#],
        since: "2027-01-02",
    },
}
