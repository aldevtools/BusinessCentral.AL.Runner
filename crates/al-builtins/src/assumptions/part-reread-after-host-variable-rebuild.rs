PartRereadAfterHostVariableRebuild => {
    id: "part-reread-after-host-variable-rebuild",
    assumed: "After the OnValidate of a page-variable control of a Card over a stored table, the one temporary ListPart (OnAfterGetRecord alone; no SubPageView or Provider, SubPageLink of field() and const(); page extensions without code the read runs) whose rows that trigger wrote or whose CurrPage.Update it asked reads them again: 1 row to 1 row with no ask, Update(false), Update(true) or two Update(false); 1 or 3 rows to 3 and 1 row to 0 with one Update(false) on a Card opened by OpenEdit with a plain unlinked part; a link, an extension or a trapped run narrows the asks to those measured; the close reads the standing row of several",
    tests: "",
    probe: "corpus PR 3010 pages/parts/PartReadAfterHostVariableRebuild.al",
    awaiting: Awaiting { issues: &[12354], cases: &[r#"corpus-pr3010:"PAG VR Tests""#], since: "2026-12-28" },
}
