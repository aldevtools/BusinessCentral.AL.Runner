PartFieldUnderHostState => {
    id: "part-field-under-host-state",
    assumed: "TestField.Editable() of a field of a part reads No while a group of the host around the part control says Editable false (a literal, or an expression evaluated at the read), also through a group that says true, behind a part control whose own Editable is true, for a page variable and for a field whose own Editable is true; Enabled() does the same with the group's Enabled, and neither changes the other read nor Enabled() of an action of the part. A field bound to the record of a CardPart that shows no row reads Editable() No; a page variable there reads its own answer. On a host without a source table that the test opened with OpenView, a field of a part reads Editable() as it reads with the part opened for edit, also after CurrPage.Editable(false) in OnOpenPage; such a host whose page says Editable = false makes every field of its parts read Editable() No, a page variable too. Served (al-vm pages/part_host_state.rs) on a Card, Document or ListPlus that has not switched its mode since it opened, opened by the test's OpenEdit, OpenView or OpenNew or by Run of a trapped Page variable, alone or after SetRecord, with a ListPart or a CardPart outside the FactBoxes area, the host not locked by CurrPage.Editable(false) and not saying Editable = false (only the OpenView rules take those). Every other host, route, part or area keeps the earlier answer.",
    tests: "No Microsoft test is counted here.",
    probe: "Corpus PR 2163 (merged), tests/al-language/pages/parts/PartUnderGroupState.al (codeunit 79835 \"LT PGS Group Tests\"), and corpus PR 2207, tests/al-language/pages/parts/PartUnderGroupNeighbours.al (codeunit 80480 \"LT PGX Group Tests\"): the host's groups. Corpus PR 2169 (merged), tests/al-language/pages/parts/CardPartNoRowEditable.al (codeunit 80089 \"LT PCN CardPart No Row Tests\"), and corpus PR 2206, tests/al-language/pages/parts/CardPartNoRowNeighbours.al (codeunit 80381 \"LT PCX CardPart No Row Tests\"): the CardPart on no row. Corpus PR 2153 (merged), tests/al-language/pages/parts/PartFieldOpenViewHostShapes.al (codeunit 67379 \"LT POV Part OpenView Tests\"), and corpus PR 2205, tests/al-language/pages/parts/PartFieldOpenViewNeighbours.al (codeunit 80368 \"LT PON Part OpenView Tests\"): the host without a source table opened with OpenView.",
    awaiting: Awaiting {
        issues: &[10734, 10737, 10744],
        cases: &[
            r#"corpus-pr2163:"LT PGS Group Tests""#,
            r#"corpus-pr2207:"LT PGX Group Tests""#,
            r#"corpus-pr2169:"LT PCN CardPart No Row Tests""#,
            r#"corpus-pr2206:"LT PCX CardPart No Row Tests""#,
            r#"corpus-pr2153:"LT POV Part OpenView Tests""#,
            r#"corpus-pr2205:"LT PON Part OpenView Tests""#,
        ],
        since: "2026-12-12",
    },
}
