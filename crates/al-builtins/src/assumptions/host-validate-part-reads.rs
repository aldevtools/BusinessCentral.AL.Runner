HostValidatePartReads => {
    id: "host-validate-part-reads",
    assumed: "The OnValidate of a control on a top-level ListPlus, Card or Document in edit mode that stands on a stored row. (1) A part whose own Visible expression it turns from false to true reads its rows once at the end of the validate, before the host's refresh: OnFindRecord('=><') from the row it stands on, one load down and one load up, OnAfterGetCurrRecord, under the filters it held before the validate (those of its own last CurrPage.Update, else those of the open). (2) A part whose procedure ran the part's CurrPage.Update reads the same way after the host's refresh, with the filters on its Rec and OnFindRecord('=>'), then '=><' when that finds nothing or the part stands on no row; also a part that stays hidden. (3) Nothing found: OnAfterGetCurrRecord on the blank row, twice in a host that runs modal. The part is a ListPart on a stored table with OnAfterGetRecord and OnAfterGetCurrRecord, both or none of OnFindRecord and OnNextRecord, no Provider link, no part of its own, no extension, no subscriber and no unsaved edit; every other part keeps the earlier path.",
    tests: "(none seen)",
    probe: "corpus-prNNNN:\"LT PRV Part Reads Again Tests\" (pages/parts/PartReadsAgainHostValidate.al): read again, load size, filter and order of the two reads, on BC 27, 28 and 29.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-prNNNN:"LT PRV Part Reads Again Tests""#],
        since: "2026-12-24",
    },
}
