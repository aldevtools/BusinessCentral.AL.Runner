DataCaptionKeptOpenWide => {
    id: "data-caption-kept-open-wide",
    assumed: "Two more Worksheet opens where main keeps its open, which does not run the DataCaptionExpression BC runs there, because what the test reads after the open equals the reads of the same page without the expression; a TestPage's Caption() and a CurrPage.Caption read refuse. (1) A Page variable's procedures, then Run() into a TestPage Trap, expression a page procedure returning StrSubstNo of a label and a Text field of Rec, on a page with exactly DataCaptionExpression, SourceTableTemporary = true, InsertAllowed = false, DeleteAllowed = false, ModifyAllowed = false, SaveValues = true and AdditionalSearchTerms next to the plain properties, triggers OnInit + OnOpenPage, 0 to 10 rows at the open. (2) A Page variable's SetTableView of a fresh temporary record with three one-value SetRange filters on distinct non-key fields (an Enum, a Code and an Integer field), then RunModal() as a statement for a ModalPageHandler, expression a Text variable of a codeunit whose only property is Permissions, on a page with exactly DataCaptionExpression, SourceTableTemporary = true, InsertAllowed = false, RefreshOnActivate = true and a SourceTableView that is one SORTING by a key other than the primary key, triggers OnInit + OnOpenPage + OnClosePage, one row at the open. Every other count, property, filter or trigger set refuses.",
    tests: "Microsoft tests of al-runner issue 9508: SCM tests that open page Navigate through a table's Navigate procedure (shape 1) and Order Promising Lines from a sales order (shape 2).",
    probe: "Corpus PR 1708 (open, branch al-runtime-rs-staging-caption-kept-wide), tests/al-language/pages/properties/DataCaptionKeptOpenWide.al: Nav_Pure_Rows0 to Nav_Pure_Rows10 against Nav_Plain_Rows0 to 10, Prom_Pure_Modal against Prom_Plain_Modal, observed at corpus commit 39a2b2ad5 on local servers of majors 27, 28 and 29 (all 27 asserted tests pass): each Pure test reads what its Plain twin reads.",
    awaiting: Awaiting {
        issues: &[9508],
        files: &["tests/al-language/pages/properties/DataCaptionKeptOpenWide.al"],
        since: "2026-11-29",
    },
}
