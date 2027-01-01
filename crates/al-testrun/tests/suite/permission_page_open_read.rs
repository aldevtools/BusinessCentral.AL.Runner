//! A read denial in OnAfterGetRecord while a page opens. Values: corpus-pr3037:"PERM PageOpen Read Denial"
//! (every supported BC version): an `asserterror` above the procedure that opened the page reads `Page <name> has to close.`,
//! code `FormAbort:Permission`; an `asserterror` in the frame that opened it reads the read denial itself. A page variable's
//! RunModal with a handler declared reads the denial text with `ClientPageAbort:FormAbort` in both frames.

use super::permission_writes::run_main;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions};

const MAIN: &str = r#"
namespace PO;
table 51550 "PO Row" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 51551 "PO Extra" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }

page 51550 "PO List"
{
    PageType = List; SourceTable = "PO Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "PO Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;

    procedure Narrow()
    begin
        Rec.SetFilter(Code, 'A');
    end;
}
page 51551 "PO Card"
{
    PageType = Card; SourceTable = "PO Row"; UsageCategory = None; Caption = 'PO Shown';
    layout { area(Content) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } }
    trigger OnAfterGetRecord()
    var Extra: Record "PO Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;

    procedure Nothing()
    begin
    end;
}

permissionset 51550 "PO DENY" { Assignable = true; Permissions = tabledata "PO Row" = R, page "PO List" = X, page "PO Card" = X; }

codeunit 51550 "PO Opener"
{
    procedure Run()
    begin
        Page.Run(Page::"PO List");
    end;
}

codeunit 51551 "PO Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    local procedure Arrange()
    var Row: Record "PO Row"; Extra: Record "PO Extra";
    begin
        Row.DeleteAll(); Extra.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Extra.Code := 'A'; Extra.Insert();
        Commit();
        ClearLastError();
        Mock.Start();
        Mock.Set('PO DENY');
    end;

    local procedure Expect(WantText: Text; WantCode: Text)
    var T: Text; C: Text;
    begin
        T := GetLastErrorText(); C := GetLastErrorCode();
        Mock.Stop();
        if (T <> WantText) or (C <> WantCode) then
            Error('got %1 | %2', T, C);
    end;

    local procedure Denied()
    begin
        Expect('Sorry, the current permissions prevented the action. (TableData 51551 PO Extra Read: main)', 'DB:ClientReadDenied');
    end;

    local procedure RunList(var P: TestPage "PO List")
    begin
        P.Trap();
        Page.Run(Page::"PO List");
    end;

    local procedure RunCard(var P: TestPage "PO Card")
    var Opening: Page "PO Card";
    begin
        P.Trap();
        Opening.Run();
    end;

    local procedure EditList(var P: TestPage "PO List")
    begin
        P.OpenEdit();
    end;

    [Test]
    procedure ProcedureRunCloses()
    var P: TestPage "PO List";
    begin
        Arrange();
        asserterror RunList(P);
        Expect('Page PO List has to close.', 'FormAbort:Permission');
    end;

    [Test]
    procedure ProcedureCardRunShowsTheCaption()
    var P: TestPage "PO Card";
    begin
        Arrange();
        asserterror RunCard(P);
        Expect('Page PO Shown has to close.', 'FormAbort:Permission');
    end;

    [Test]
    procedure ProcedureOpenEditCloses()
    var P: TestPage "PO List";
    begin
        Arrange();
        asserterror EditList(P);
        Expect('Page PO List has to close.', 'FormAbort:Permission');
    end;

    [Test]
    procedure CodeunitRunCloses()
    var P: TestPage "PO List"; Opener: Codeunit "PO Opener";
    begin
        Arrange();
        P.Trap();
        asserterror Opener.Run();
        Expect('Page PO List has to close.', 'FormAbort:Permission');
    end;

    [Test]
    procedure SameFrameRunIsTheDenial()
    var P: TestPage "PO List";
    begin
        Arrange();
        asserterror begin
            P.Trap();
            Page.Run(Page::"PO List");
        end;
        Denied();
    end;

    [Test]
    procedure SameFrameOpenEditIsTheDenial()
    var P: TestPage "PO List";
    begin
        Arrange();
        asserterror P.OpenEdit();
        Denied();
    end;

    [Test]
    procedure AsserterrorInTheOpeningProcedureIsTheDenial()
    begin
        Arrange();
        AssertInside();
    end;

    local procedure AssertInside()
    var P: TestPage "PO List";
    begin
        asserterror begin
            P.Trap();
            Page.Run(Page::"PO List");
        end;
        Denied();
    end;

    local procedure ModalList()
    var Opening: Page "PO List";
    begin
        Opening.RunModal();
    end;

    local procedure Aborted()
    begin
        Expect('Sorry, the current permissions prevented the action. (TableData 51551 PO Extra Read: main)', 'ClientPageAbort:FormAbort');
    end;

    local procedure NarrowedList(var P: TestPage "PO List")
    var Opening: Page "PO List";
    begin
        Opening.Narrow();
        P.Trap();
        Opening.Run();
    end;

    local procedure UsedCard(var P: TestPage "PO Card")
    var Opening: Page "PO Card";
    begin
        Opening.Nothing();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure RunAfterAListProcedureCloses()
    var P: TestPage "PO List";
    begin
        Arrange();
        asserterror NarrowedList(P);
        Expect('Page PO List has to close.', 'FormAbort:Permission');
    end;

    [Test]
    procedure RunAfterACardProcedureCloses()
    var P: TestPage "PO Card";
    begin
        Arrange();
        asserterror UsedCard(P);
        Expect('Page PO Shown has to close.', 'FormAbort:Permission');
    end;

    [ModalPageHandler]
    procedure ListHandler(var P: TestPage "PO List")
    begin
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure ProcedureRunModalIsAPageAbort()
    begin
        Arrange();
        asserterror ModalList();
        Aborted();
        Page.RunModal(Page::"PO List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SameFrameRunModalIsAPageAbort()
    var Opening: Page "PO List";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Aborted();
        Page.RunModal(Page::"PO List");
    end;

    local procedure StaticModal()
    begin
        Page.RunModal(Page::"PO List");
    end;

    local procedure ModalCard()
    var Opening: Page "PO Card";
    begin
        Opening.RunModal();
    end;

    local procedure UsedStatic()
    var Answer: Action;
    begin
        Answer := Page.RunModal(Page::"PO List");
    end;

    local procedure UsedModalCard()
    var Opening: Page "PO Card"; Answer: Action;
    begin
        Answer := Opening.RunModal();
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "PO Card")
    begin
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure StaticModalFromAProcedure()
    begin
        Arrange();
        asserterror StaticModal();
        Aborted();
        Page.RunModal(Page::"PO List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure StaticModalInTheFrame()
    begin
        Arrange();
        asserterror Page.RunModal(Page::"PO List");
        Aborted();
        Page.RunModal(Page::"PO List");
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure CardModalFromAProcedure()
    begin
        Arrange();
        asserterror ModalCard();
        Aborted();
        Page.RunModal(Page::"PO Card");
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure CardModalInTheFrame()
    var Opening: Page "PO Card";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"PO Card");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure UsedStaticModal()
    begin
        Arrange();
        asserterror UsedStatic();
        Denied();
        Page.RunModal(Page::"PO List");
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure UsedCardModal()
    begin
        Arrange();
        asserterror UsedModalCard();
        Denied();
        Page.RunModal(Page::"PO Card");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure NamedStaticModalKeepsTheDenial()
    begin
        Arrange();
        asserterror Page.RunModal('PO."PO List"');
        Denied();
        Page.RunModal(Page::"PO List");
    end;
}
"#;

fn results() -> &'static CorpusRuntime {
    static RT: std::sync::OnceLock<CorpusRuntime> = std::sync::OnceLock::new();
    RT.get_or_init(|| run_main(MAIN, &RunOptions::default()))
}

fn passes(test: &str) {
    let o = results()
        .results()
        .iter()
        .find(|r| r.test == test)
        .unwrap_or_else(|| panic!("{test} did not run"))
        .outcome
        .clone();
    assert_eq!(o, Outcome::Pass, "{test}");
}

#[test]
fn a_page_run_from_a_procedure_closes() {
    passes("ProcedureRunCloses");
}
#[test]
fn a_card_run_from_a_procedure_shows_the_caption() {
    passes("ProcedureCardRunShowsTheCaption");
}
#[test]
fn an_open_edit_from_a_procedure_closes() {
    passes("ProcedureOpenEditCloses");
}
#[test]
fn a_page_run_from_another_codeunit_closes() {
    passes("CodeunitRunCloses");
}
#[test]
fn a_page_run_in_the_asserterror_frame_is_the_denial() {
    passes("SameFrameRunIsTheDenial");
}
#[test]
fn an_open_edit_in_the_asserterror_frame_is_the_denial() {
    passes("SameFrameOpenEditIsTheDenial");
}
#[test]
fn an_asserterror_in_the_opening_procedure_is_the_denial() {
    passes("AsserterrorInTheOpeningProcedureIsTheDenial");
}
#[test]
fn a_run_modal_from_a_procedure_is_a_page_abort() {
    passes("ProcedureRunModalIsAPageAbort");
}
#[test]
fn a_run_modal_in_the_asserterror_frame_is_a_page_abort() {
    passes("SameFrameRunModalIsAPageAbort");
}
#[test]
fn a_run_after_a_list_procedure_closes() {
    passes("RunAfterAListProcedureCloses");
}
#[test]
fn a_run_after_a_card_procedure_closes() {
    passes("RunAfterACardProcedureCloses");
}
#[test]
fn a_static_run_modal_from_a_procedure_is_a_page_abort() {
    passes("StaticModalFromAProcedure");
}
#[test]
fn a_static_run_modal_in_the_asserterror_frame_is_a_page_abort() {
    passes("StaticModalInTheFrame");
}
#[test]
fn a_card_run_modal_from_a_procedure_is_a_page_abort() {
    passes("CardModalFromAProcedure");
}
#[test]
fn a_card_run_modal_in_the_asserterror_frame_keeps_the_denial() {
    passes("CardModalInTheFrame");
}
#[test]
fn a_used_static_run_modal_keeps_the_denial() {
    passes("UsedStaticModal");
}
#[test]
fn a_used_card_run_modal_keeps_the_denial() {
    passes("UsedCardModal");
}
#[test]
fn a_static_run_modal_by_page_name_keeps_the_denial() {
    passes("NamedStaticModalKeepsTheDenial");
}
