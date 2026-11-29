DataCaptionKeptOpenTriggers => {
    id: "data-caption-kept-open-triggers",
    assumed: "The two Worksheet opens of DataCaptionKeptOpen.al (a Page variable's procedures, then Run() into a TestPage Trap, expression a page procedure returning StrSubstNo of a label and a Text field of Rec; a Page variable's SetTableView of a fresh temporary record filtered SetRange(\"Entry No.\", 1), then RunModal() as a statement for a ModalPageHandler, expression a Text variable of a codeunit without properties) on a page whose properties next to PageType, SourceTable, ApplicationArea, UsageCategory and Caption are exactly DataCaptionExpression, SourceTableTemporary = true and InsertAllowed = false, whose own triggers are OnInit + OnOpenPage, OnOpenPage + OnClosePage or all three with 0 or 1 row at the open, or OnInit + OnClosePage with no row: what the test reads after the open equals the reads of the same page without the expression, so main's open, which does not run it, stands; a TestPage's Caption() and a CurrPage.Caption read refuse. Other trigger sets, properties, row counts, the RunModal result used, a stored view, a SingleInstance codeunit and a non-key filter refuse.",
    tests: "No Microsoft test; corpus and neighbor cells only (the cells passed in corpus PR 1471's CI on every supported major).",
    probe: "Corpus PR 1471 (merged on corpus master, not yet in the pin), tests/al-language/pages/properties/DataCaptionKeptOpenTriggers.al: NInit, NClose, NBoth, NNoOpen (Trap) and LInit, LClose, LBoth, LNoOpen (modal) Pure and Plain tests, empty and one row.",
    awaiting: Awaiting {
        issues: &[9508],
        files: &["tests/al-language/pages/properties/DataCaptionKeptOpenTriggers.al"],
        since: "2026-11-29",
    },
}
