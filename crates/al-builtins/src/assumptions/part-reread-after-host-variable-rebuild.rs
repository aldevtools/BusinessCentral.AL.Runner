PartRereadAfterHostVariableRebuild => {
    id: "part-reread-after-host-variable-rebuild",
    assumed: "A temporary ListPart with OnAfterGetRecord alone reads its rows again after the OnValidate of its host Card's page-variable control wrote them or asked the part's CurrPage.Update",
    tests: "",
    probe: "corpus PR 3010 pages/parts/PartReadAfterHostVariableRebuild.al",
    awaiting: Awaiting { issues: &[12354], cases: &[r#"corpus-pr3010:"PAG VR Tests""#], since: "2026-12-28" },
}
