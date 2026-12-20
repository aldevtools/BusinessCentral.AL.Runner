// Each test reads per part <Quantity Editable()><NoteField Editable()><TestPart Editable()> (and Twice, an expression
// field, where named) and fails with the letters it read: the message shows the answer, so main and head compare.
codeunit 50110 "NB FB Tests"
{
    Subtype = Test;

    var
        Read: Text;

    local procedure Initialize()
    var
        Head: Record "NB FB Head";
        Line: Record "NB FB Line";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."No." := 'L1';
        Line.Head := 'H1';
        Line.Quantity := 8;
        Line.Insert();
    end;

    local procedure L(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    // The reporter's repro of al-runner issue 10797, unchanged in substance.
    [Test]
    procedure Repro_FactBoxFieldReadsNotEditable()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        if TP.FbBase.Quantity.Editable() or TP.FbBase.Editable() then
            Error('BC reads No for both (corpus LT PFB FactBox Tests Card_OpenEdit, FbCard NYNN)');
    end;

    [Test]
    procedure Measured_CardPart_OpenEdit()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable()));
    end;

    [Test]
    procedure Measured_CardPart_OpenView()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenView();
        TP.GoToKey('H1');
        Error(L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable()));
    end;

    [Test]
    procedure Measured_ListPart_OpenView()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenView();
        TP.GoToKey('H1');
        Error(L(TP.FbList.Quantity.Editable()) + L(TP.FbList.NoteField.Editable()) + L(TP.FbList.Editable()));
    end;

    [Test]
    procedure Unmeasured_SubPageView_OpenEdit()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbView.Quantity.Editable()) + L(TP.FbView.NoteField.Editable()) + L(TP.FbView.Editable()));
    end;

    [Test]
    procedure Unmeasured_ConstLink_OpenEdit()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbConst.Quantity.Editable()) + L(TP.FbConst.NoteField.Editable()) + L(TP.FbConst.Editable()));
    end;

    [Test]
    procedure Unmeasured_UpdatePropagation_OpenEdit()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbUpdate.Quantity.Editable()) + L(TP.FbUpdate.NoteField.Editable()) + L(TP.FbUpdate.Editable()));
    end;

    [Test]
    procedure Unmeasured_PartCodeSetsEditable_OpenEdit()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbCode.Quantity.Editable()) + L(TP.FbCode.NoteField.Editable()) + L(TP.FbCode.Editable()));
    end;

    [Test]
    procedure Unmeasured_CardPageAsPart_OpenEdit()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbCardPage.Quantity.Editable()) + L(TP.FbCardPage.NoteField.Editable()) + L(TP.FbCardPage.Editable()));
    end;

    [Test]
    procedure Unmeasured_WorksheetHost_OpenEdit()
    var
        TP: TestPage "NB FB Worksheet";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable()));
    end;

    // The static Page.Run(Id, Rec) caught by TestPage.Trap: no cell (the cells run a Page variable after SetRecord).
    [Test]
    procedure Unmeasured_StaticRunTrapped()
    var
        Head: Record "NB FB Head";
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        Head.Get('H1');
        TP.Trap();
        Page.Run(Page::"NB FB Card", Head);
        Error(L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable()));
    end;

    // OpenNew, then the View action: no cell (the cells switch after OpenEdit and OpenView only).
    [Test]
    procedure Unmeasured_OpenNew_ViewAction()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenNew();
        TP.View().Invoke();
        Error(L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable()));
    end;

    // OpenView, then the Edit action: measured (FactBoxPartNeighbours.al Card_OpenView_EditAction), the open mode decides.
    [Test]
    procedure Measured_OpenView_EditAction()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenView();
        TP.GoToKey('H1');
        TP.Edit().Invoke();
        Error(L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable()));
    end;
    // Page.RunModal(Id) without a record, read in a handler: no cell (the cells run it with a record).
    [Test]
    [HandlerFunctions('CardModal')]
    procedure Unmeasured_RunModalWithoutRecord()
    begin
        Initialize();
        Read := '';
        Page.RunModal(Page::"NB FB Card");
        Error(Read);
    end;

    [ModalPageHandler]
    procedure CardModal(var TP: TestPage "NB FB Card")
    begin
        TP.GoToKey('H1');
        Read := L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable());
    end;

    // A part without a source table: no cell here (al-runner issue 10735).
    [Test]
    procedure Unmeasured_PartWithoutSourceTable_OpenEdit()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbNoSrc.NoteField.Editable()) + L(TP.FbNoSrc.Editable()));
    end;

    // A List host opened with OpenNew: the cells open only a Card so (review round 1, HIGH 1).
    [Test]
    procedure Unmeasured_ListHost_OpenNew()
    var
        TP: TestPage "NB FB List";
    begin
        Initialize();
        TP.OpenNew();
        Error(L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable()));
    end;

    // A part page on a temporary source table: no cell (review round 1, MED 1).
    [Test]
    procedure Unmeasured_TemporaryPart_OpenEdit()
    var
        TP: TestPage "NB FB Other Parts Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbTemp.Quantity.Editable()) + L(TP.FbTemp.NoteField.Editable()) + L(TP.FbTemp.Editable()));
    end;

    // A part page that a page extension extends, read on its own field and the extension's: no cell (review round 1, HIGH 2).
    [Test]
    procedure Unmeasured_ExtendedPartPage_OpenEdit()
    var
        TP: TestPage "NB FB Other Parts Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbExtPart.Quantity.Editable()) + L(TP.FbExtPart.ExtNote.Editable()) + L(TP.FbExtPart.Editable()));
    end;

    // A Card that says Editable = false, on a row without lines: the cells read it only with its parts on a row (review
    // round 2).
    [Test]
    procedure Unmeasured_ReadOnlyCard_NoLines()
    var
        Head: Record "NB FB Head";
        TP: TestPage "NB FB RO Card";
    begin
        Initialize();
        Head."No." := 'H2';
        Head.Insert();
        TP.OpenEdit();
        TP.GoToKey('H2');
        Error(L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable()));
    end;

    // A Card without a source table that says Editable = false: no cell (review round 2).
    [Test]
    procedure Unmeasured_ReadOnlyCard_NoSource()
    var
        TP: TestPage "NB FB RO NoSrc Card";
    begin
        Initialize();
        TP.OpenEdit();
        Error(L(TP.FbBase.Quantity.Editable()) + L(TP.FbBase.NoteField.Editable()) + L(TP.FbBase.Editable()));
    end;

    // A part control that says Editable = false on a List host: no cell (review round 3).
    [Test]
    procedure Unmeasured_ControlEditableFalse_ListHost()
    var
        TP: TestPage "NB FB List";
    begin
        Initialize();
        TP.OpenView();
        TP.GoToKey('H1');
        Error(L(TP.FbFalse.Quantity.Editable()) + L(TP.FbFalse.NoteField.Editable()) + L(TP.FbFalse.Editable()));
    end;

    // A part control that says Editable = false on a Card that says Editable = false: no cell (review round 3).
    [Test]
    procedure Unmeasured_ControlEditableFalse_ReadOnlyCard()
    var
        TP: TestPage "NB FB RO Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbFalse.Quantity.Editable()) + L(TP.FbFalse.NoteField.Editable()) + L(TP.FbFalse.Editable()));
    end;

    // A part control that says Editable = true on a List host: the cells read the literal on a Card only (review round 4).
    [Test]
    procedure Unmeasured_ControlEditableTrue_ListHost()
    var
        TP: TestPage "NB FB List";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbTrue.Quantity.Editable()) + L(TP.FbTrue.NoteField.Editable()) + L(TP.FbTrue.Editable()));
    end;

    // A ListPart behind a part control that says Editable = true: the cells read the literal on a CardPart only (review
    // round 4, LOW 1).
    [Test]
    procedure Kept_ControlEditableTrue_ListPart()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbListTrue.Quantity.Editable()) + L(TP.FbListTrue.NoteField.Editable()) + L(TP.FbListTrue.Editable()));
    end;

    // A part control that says Editable = true after OpenView and the Edit action: the cells read the literal on OpenEdit,
    // OpenView, OpenNew and the trapped Run only (review round 4).
    [Test]
    procedure Unmeasured_ControlEditableTrue_EditAfterView()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenView();
        TP.GoToKey('H1');
        TP.Edit().Invoke();
        Error(L(TP.FbTrue.Quantity.Editable()) + L(TP.FbTrue.NoteField.Editable()) + L(TP.FbTrue.Editable()));
    end;

    // A field behind a part control that says Editable = false: main's gate answers No on its pin
    // (corpus:"LT PnG Part Rows"/ReadOnlyPartSetValue `ro-descr-editable`), clean. The FactBoxes rule leaves the read to it, so
    // the pass is no longer flagged. These two tests pass on head only.
    [Test]
    procedure Pinned_ControlEditableFalse_CardPart_FieldsRead()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        if TP.FbCardFalse.Quantity.Editable() or TP.FbCardFalse.NoteField.Editable() then
            Error('A field behind Editable = false reads Yes');
    end;

    [Test]
    procedure Pinned_ControlEditableFalse_ListPart_FieldsRead()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        if TP.FbListFalse.Quantity.Editable() or TP.FbListFalse.NoteField.Editable() then
            Error('A field behind Editable = false reads Yes');
    end;

    // TestPart.Editable() behind the same control: stays the FactBoxes rule's answer, flagged (no pin for the part read).
    [Test]
    procedure Kept_ControlEditableFalse_TestPartRead()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbCardFalse.Editable()));
    end;

    // The same read on a ListPart behind Editable = false: main's answer stays (no cell has a literal on a ListPart).
    [Test]
    procedure Kept_ControlEditableFalse_ListPart_TestPartRead()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbListFalse.Editable()));
    end;

    // A part control that says Editable = true on a Card that says Editable = false: no cell (review round 6, LOW 1).
    [Test]
    procedure Unmeasured_ControlEditableTrue_ReadOnlyCard()
    var
        TP: TestPage "NB FB RO Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbTrue.Quantity.Editable()) + L(TP.FbTrue.NoteField.Editable()) + L(TP.FbTrue.Editable()));
    end;

    // A part control that says Editable = false after Page.RunModal(Id, Rec): no cell for the literal on that route.
    [Test]
    [HandlerFunctions('CardModalFalse')]
    procedure Unmeasured_ControlEditableFalse_RunModal()
    var
        Head: Record "NB FB Head";
    begin
        Initialize();
        Head.Get('H1');
        Read := '';
        Page.RunModal(Page::"NB FB Card", Head);
        Error(Read);
    end;

    [ModalPageHandler]
    procedure CardModalFalse(var TP: TestPage "NB FB Card")
    begin
        TP.GoToKey('H1');
        Read := L(TP.FbCardFalse.Quantity.Editable()) + L(TP.FbCardFalse.NoteField.Editable()) + L(TP.FbCardFalse.Editable());
    end;

    // A part control that says Editable = false after OpenView and the Edit action: no cell for the literal on that route.
    [Test]
    procedure Unmeasured_ControlEditableFalse_EditAfterView()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenView();
        TP.GoToKey('H1');
        TP.Edit().Invoke();
        Error(L(TP.FbCardFalse.Quantity.Editable()) + L(TP.FbCardFalse.NoteField.Editable()) + L(TP.FbCardFalse.Editable()));
    end;

    // The same after OpenEdit and the View action.
    [Test]
    procedure Unmeasured_ControlEditableFalse_ViewAfterEdit()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        TP.View().Invoke();
        Error(L(TP.FbCardFalse.Quantity.Editable()) + L(TP.FbCardFalse.NoteField.Editable()) + L(TP.FbCardFalse.Editable()));
    end;

    // The field bound to an expression: the gate leaves it to its own answer (refused on main; last, so no test runs after it).
    [Test]
    procedure Unmeasured_ExpressionField_OpenEdit()
    var
        TP: TestPage "NB FB Card";
    begin
        Initialize();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Error(L(TP.FbBase.Twice.Editable()));
    end;
}
