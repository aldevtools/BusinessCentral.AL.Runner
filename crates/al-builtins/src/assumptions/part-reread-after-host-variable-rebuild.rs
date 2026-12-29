PartRereadAfterHostVariableRebuild => {
    id: "part-reread-after-host-variable-rebuild",
    assumed: "After the OnValidate of a page-variable control of a Card over a stored table (no unsaved edit, no refresh or save of the host asked), the one temporary ListPart it wrote or asked (OnAfterGetRecord alone, no subscriber or unsaved edit; no SubPageView or Provider, SubPageLink of field() and const(); page extensions without code the read runs), its rows keeping their primary keys, reads them again: written, 1 row to 1 row with no ask, Update(false), Update(true) or two Update(false); not written, with one Update(false); 1 or 3 rows to 3 and 1 row to 0 written with one Update(false), Card opened by OpenEdit, plain unlinked part, the close then reading the standing one of several rows; a link narrows the asks to none, one or two false, an extension to two false on OpenEdit; a trapped run only with a linked part: at Page.Run unextended with two false, at a page variable Run extended with none or two false; a host with OnAfterGetCurrRecord only 1 row written to 1 row, and only there an extended part",
    tests: "",
    probe: "corpus PR 3010 pages/parts/PartReadAfterHostVariableRebuild.al",
    awaiting: Awaiting { issues: &[12354], cases: &[r#"corpus-pr3010:"PAG VR Tests""#], since: "2026-12-28" },
}
