PartUpdateHostFlowfield => {
    id: "part-update-host-flowfield",
    assumed: "A part field's `CurrPage.Update()` does not read the host again when the host's stored row differs from the row the host read only in FlowFields the page calculated, whose values did not change, and the part stays on a row that is not its first. Only: a Card host a test opened with OpenEdit, not dirty, that declares OnAfterGetRecord and no OnAfterGetCurrRecord; one part, a ListPart over a temporary source with a one-field SubPageLink and no UpdatePropagation, without OnAfterGetRecord or OnAfterGetCurrRecord; a stored part row; no page extension or subscriber on either page; each such FlowField an Integer sum, not negated, on a host control. Every other shape keeps the earlier answer, which reads the host again.",
    tests: "No Microsoft test. al-runner issue 13066 (the probe file is the repro).",
    probe: "Corpus PR 3349, pages/parts/PartUpdateHostFlowField.al: all cells pass on BC 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[13066],
        cases: &[r#"corpus-pr3349:"PAG RU Tests""#],
        since: "2027-01-02",
    },
}
