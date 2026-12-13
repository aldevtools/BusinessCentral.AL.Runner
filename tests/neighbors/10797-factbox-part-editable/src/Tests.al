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
