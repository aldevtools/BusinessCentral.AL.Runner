CuegroupValueOtherSource => {
    id: "cuegroup-value-other-source",
    assumed: "Value of a field control in a cuegroup, on the page kinds of the pinned tests (corpus:\"LT GFI Tests\"/CueTypes_ValueByNameAndById and its neighbors), reads by the type of the value alone also where the control shows no Normal field of the source table: a page variable, an expression or a FlowField, where a page extension adds the control, where an Option or an Enum has an ordinal of more than one digit, and where a cuegroup with CuegroupLayout = Wide holds a Text or a Boolean on a page other than a Card (`0`). A label shows its caption. An Integer, and the ordinal of an Option or an Enum, shows `999+` when its text is longer than three characters (1000, but also -100). The Integer does so on a Worksheet and in a ListPart a Card shows too. (al-vm pages/cue_value.rs `cue_source_pinned`.)",
    tests: "No Microsoft test.",
    probe: "Corpus PR 99999, tests/al-language/testpage/GetFieldByControlId.al, codeunit 97809: CueSourcesCard_ValueByNameAndById and the same test on a CardPart, a List, a Document, a ListPart and a CardPart read through a Card; CueSourcesWorksheet_IntegersByName and CueSourcesListPartOfCard_IntegersByName. Not measured: the other page kinds and parts, where a long Integer keeps its own text.",
    awaiting: Awaiting {
        issues: &[8845],
        cases: &[r#"corpus-pr99999:"LT GFI Other Kinds Tests"/CueSourcesCard_ValueByNameAndById"#, r#"corpus-pr99999:"LT GFI Other Kinds Tests"/CueSourcesCardPart_ValueByNameAndById"#, r#"corpus-pr99999:"LT GFI Other Kinds Tests"/CueSourcesList_ValueByNameAndById"#, r#"corpus-pr99999:"LT GFI Other Kinds Tests"/CueSourcesDocument_ValueByNameAndById"#, r#"corpus-pr99999:"LT GFI Other Kinds Tests"/CueSourcesListPart_ValueByNameAndById"#, r#"corpus-pr99999:"LT GFI Other Kinds Tests"/CueSourcesCardPartOfCard_ValueByNameAndById"#, r#"corpus-pr99999:"LT GFI Other Kinds Tests"/CueSourcesWorksheet_IntegersByName"#, r#"corpus-pr99999:"LT GFI Other Kinds Tests"/CueSourcesListPartOfCard_IntegersByName"#],
        since: "2026-12-26",
    },
}
