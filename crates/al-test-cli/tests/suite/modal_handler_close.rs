//! A plain `TestPage.Close()` in a ModalPageHandler (no OnQueryClosePage veto): RunModal raises. Measured for the static
//! RunModal of a StandardDialog (corpus:"LT CB Handler Tests"/ModalHandler_CallsClose_RunModalOutcome ModalHandler_CallsClose_RunModalOutcome) and a Page
//! variable's RunModal of a Card (corpus:"LT BL Unopened CurrPage"/Update_Then_RunModal_Card_HandlerCloses Update_Then_RunModal_Card_HandlerCloses),
//! the static RunModal of a Card (corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerClose_NoError), and, under the
//! assumption `dialog-close-refused`, a Page variable's RunModal of a StandardDialog (corpus PR 2655, RefusedCloseMatrix.al
//! A_allow_D_vm_close). A Page variable's RunModal of a List raises
//! under the same assumption (BC 28.5, probe cells R4_L_repeater_vm_close_empty and _row: List with a source table and a
//! repeater, no triggers, both raise; corpus PR 2655, PageVariableRunsList.al PVL_L_repeater_vm_close_empty, _row).
//! So does either run of a Document, ListPlus, Worksheet or NavigatePage and of a Card or List with a part (BC 28.5, probe cells
//! Document_P_Close_N_E, Document_S_Close_N_E, PartCard_S_Close_N_E and their siblings, corpus PR 2705).

use al_test_cli::report::Outcome;

const OBJECTS: &str = r#"
table 61420 "MHC Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 61421 "MHC Card" { PageType = Card; SourceTable = "MHC Row"; layout { area(Content) { field(IdCtl; Rec.Id) { } } } }
page 61422 "MHC Dialog" { PageType = StandardDialog; SourceTable = "MHC Row"; layout { area(Content) { field(IdCtl; Rec.Id) { } } } }
page 61423 "MHC List" { PageType = List; SourceTable = "MHC Row"; layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { } } } } }
page 61424 "MHC Part" { PageType = ListPart; SourceTable = "MHC Row"; layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { } } } } }
page 61425 "MHC Doc" { PageType = Document; SourceTable = "MHC Row"; layout { area(Content) { field(IdCtl; Rec.Id) { } } } }
page 61426 "MHC Part Card" { PageType = Card; SourceTable = "MHC Row"; layout { area(Content) { field(IdCtl; Rec.Id) { } part(Lines; "MHC Part") { SubPageLink = Id = field(Id); } } } }
"#;

const HELPERS: &str = "
[TryFunction] local procedure VarCard() var P: Page \"MHC Card\"; begin P.RunModal(); end;
[TryFunction] local procedure VarDialog() var P: Page \"MHC Dialog\"; begin P.RunModal(); end;
[TryFunction] local procedure VarList() var P: Page \"MHC List\"; begin P.RunModal(); end;
[TryFunction] local procedure VarDoc() var P: Page \"MHC Doc\"; begin P.RunModal(); end;
[TryFunction] local procedure StaticDoc() begin Page.RunModal(Page::\"MHC Doc\"); end;
[TryFunction] local procedure StaticPartCard() begin Page.RunModal(Page::\"MHC Part Card\"); end;
local procedure Seed() var R: Record \"MHC Row\"; begin R.Id := 1; if R.Insert() then; Commit(); end;
[TryFunction] local procedure StaticCard() begin Page.RunModal(Page::\"MHC Card\"); end;
[TryFunction] local procedure StaticDialog() begin Page.RunModal(Page::\"MHC Dialog\"); end;
local procedure Check(Ok: Boolean; Id: Integer) begin
    if Ok then Error('no error');
    if GetLastErrorText() <> StrSubstNo('The RunModal procedure could not close the page %1 as it has already been closed.', Id) then
        Error('text <%1>', GetLastErrorText());
    if GetLastErrorCode() <> 'TestCodeUnit' then Error('code <%1>', GetLastErrorCode()); end;
[ModalPageHandler] procedure CardClose(var P: TestPage \"MHC Card\") begin P.Close(); end;
[ModalPageHandler] procedure DialogClose(var P: TestPage \"MHC Dialog\") begin P.Close(); end;
[ModalPageHandler] procedure ListClose(var P: TestPage \"MHC List\") begin P.Close(); end;
[ModalPageHandler] procedure DocClose(var P: TestPage \"MHC Doc\") begin P.Close(); end;
[ModalPageHandler] procedure PartCardClose(var P: TestPage \"MHC Part Card\") begin P.Close(); end;";

const TESTS: &str = "
[Test] [HandlerFunctions('CardClose')] procedure VarCardRaises() begin Check(VarCard(), 61421); end;
[Test] [HandlerFunctions('DialogClose')] procedure StaticDialogRaises() begin Check(StaticDialog(), 61422); end;
[Test] [HandlerFunctions('DialogClose')] procedure VarDialogRaises() begin Check(VarDialog(), 61422); end;
[Test] [HandlerFunctions('ListClose')] procedure VarListRaises() begin Check(VarList(), 61423); end;
[Test] [HandlerFunctions('CardClose')] procedure StaticCardRaises() begin Check(StaticCard(), 61421); end;
[Test] [HandlerFunctions('DocClose')] procedure VarDocRaises() begin Seed(); Check(VarDoc(), 61425); end;
[Test] [HandlerFunctions('DocClose')] procedure StaticDocRaises() begin Seed(); Check(StaticDoc(), 61425); end;
[Test] [HandlerFunctions('PartCardClose')] procedure StaticPartCardRaises() begin Seed(); Check(StaticPartCard(), 61426); end;";

#[test]
fn close_in_a_modal_handler_raises_for_the_measured_page_types() {
    let src = format!("{OBJECTS}\ncodeunit 61430 T {{ Subtype = Test; {HELPERS} {TESTS} }}");
    let o = al_testkit::outcomes_in(&src, "T");
    assert_eq!(o.len(), 8);
    for (n, r) in &o {
        assert_eq!(r, &Outcome::Pass, "{n}");
    }
}
