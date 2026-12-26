HiddenPartTypedRowSaved => {
    id: "hidden-part-typed-row-saved",
    assumed: "A row a test typed into a part that a Visible expression of its control or of a group around it hid as the page opened is saved where a shown part's typed row is: at the host's Close and OK, before a host action, before a host SetValue and before a write into another part. This holds whether the expression has turned true since or is still false.",
    tests: "Tests that type into a part whose Visible is bound to a variable that a page trigger sets, then close the page or step on the host without moving in the part.",
    probe: "Corpus PR 2712 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/testpage/PartHiddenSave.al, codeunit \"LT Part Hidden Save Tests\".",
    awaiting: Awaiting {
        issues: &[11074],
        cases: &[r#"corpus-pr2712:"LT Part Hidden Save Tests""#],
        since: "2026-12-24",
    },
}
