// Neighbors of al-runner issue 10726: Editable() of a field of a part whose host page says Editable = false.
// The shapes probe corpus PR 2204 measured, one per fact the rule does not read.
codeunit 51318 "N26 Tests"
{
    Subtype = Test;

    var
        ModalAnswer: Text;

    // PR 2204 OpenEdit_RoHost Cells.Plain No
    [Test]
    procedure RoHost_ListPart_Plain_OpenEdit()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.Plain.Editable()) <> 'No' then
            Error('RoHost_ListPart_Plain_OpenEdit: Editable() is %1, expected No', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenView_RoHost Cells.Plain No
    [Test]
    procedure RoHost_ListPart_Plain_OpenView()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenView();
        if Format(P.Cells.Plain.Editable()) <> 'No' then
            Error('RoHost_ListPart_Plain_OpenView: Editable() is %1, expected No', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoHost Cells.PlainOwnOn No
    [Test]
    procedure RoHost_ListPart_PlainOwnOn()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.PlainOwnOn.Editable()) <> 'No' then
            Error('RoHost_ListPart_PlainOwnOn: Editable() is %1, expected No', Format(P.Cells.PlainOwnOn.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoHost Cells.Cell1 No
    [Test]
    procedure RoHost_ListPart_Cell1()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.Cell1.Editable()) <> 'No' then
            Error('RoHost_ListPart_Cell1: Editable() is %1, expected No', Format(P.Cells.Cell1.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoHost CardCells.Plain No
    [Test]
    procedure RoHost_CardPart_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.CardCells.Plain.Editable()) <> 'No' then
            Error('RoHost_CardPart_Plain: Editable() is %1, expected No', Format(P.CardCells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoHost EdCells.Plain No
    [Test]
    procedure RoHost_EdPart_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.EdCells.Plain.Editable()) <> 'No' then
            Error('RoHost_EdPart_Plain: Editable() is %1, expected No', Format(P.EdCells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenView_RoHost CellsEdOn.Plain No
    [Test]
    procedure RoHost_PartControlEdOn_Plain_OpenView()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenView();
        if Format(P.CellsEdOn.Plain.Editable()) <> 'No' then
            Error('RoHost_PartControlEdOn_Plain_OpenView: Editable() is %1, expected No', Format(P.CellsEdOn.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoHost GrpCells.Plain No
    [Test]
    procedure RoHost_GroupPart_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.GrpCells.Plain.Editable()) <> 'No' then
            Error('RoHost_GroupPart_Plain: Editable() is %1, expected No', Format(P.GrpCells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoHost FbCells.Plain No
    [Test]
    procedure RoHost_FactBoxPart_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.FbCells.Plain.Editable()) <> 'No' then
            Error('RoHost_FactBoxPart_Plain: Editable() is %1, expected No', Format(P.FbCells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoHost_Empty Cells.Plain No
    [Test]
    procedure RoHost_ListPart_Plain_Empty()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        DeleteRows();
        P.OpenEdit();
        if Format(P.Cells.Plain.Editable()) <> 'No' then
            Error('RoHost_ListPart_Plain_Empty: Editable() is %1, expected No', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoHost_PartNext Cells.Plain No
    [Test]
    procedure RoHost_ListPart_Plain_SecondRow()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        P.Cells.Next();
        if Format(P.Cells.Plain.Editable()) <> 'No' then
            Error('RoHost_ListPart_Plain_SecondRow: Editable() is %1, expected No', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 PageRun_RoHost Cells.Plain No
    [Test]
    procedure RoHost_ListPart_Plain_PageRun()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.Trap();
        Page.Run(Page::"N26 RO Host");
        if Format(P.Cells.Plain.Editable()) <> 'No' then
            Error('RoHost_ListPart_Plain_PageRun: Editable() is %1, expected No', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoSrcHost Linked.Plain No
    [Test]
    procedure RoSrcHost_LinkedPart_Plain()
    var
        P: TestPage "N26 RO Src Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Linked.Plain.Editable()) <> 'No' then
            Error('RoSrcHost_LinkedPart_Plain: Editable() is %1, expected No', Format(P.Linked.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoPropHost EnOffCells.Plain No
    [Test]
    procedure RoHost_PartControlEnOff_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.EnOffCells.Plain.Editable()) <> 'No' then
            Error('RoHost_PartControlEnOff_Plain: Editable() is %1, expected No', Format(P.EnOffCells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoPropHost EdVarCells.Plain No
    [Test]
    procedure RoHost_PartControlEdVar_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.EdVarCells.Plain.Editable()) <> 'No' then
            Error('RoHost_PartControlEdVar_Plain: Editable() is %1, expected No', Format(P.EdVarCells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoPropHost RoCells.Plain No
    [Test]
    procedure RoHost_ReadOnlyPart_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.RoCells.Plain.Editable()) <> 'No' then
            Error('RoHost_ReadOnlyPart_Plain: Editable() is %1, expected No', Format(P.RoCells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoPropHost CodeCells.Plain No
    [Test]
    procedure RoHost_PartCodeEditable_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.CodeCells.Plain.Editable()) <> 'No' then
            Error('RoHost_PartCodeEditable_Plain: Editable() is %1, expected No', Format(P.CodeCells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoPropHost Props.PlainEnOff No
    [Test]
    procedure RoHost_ListPart_FieldEnOff()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.PlainEnOff.Editable()) <> 'No' then
            Error('RoHost_ListPart_FieldEnOff: Editable() is %1, expected No', Format(P.Cells.PlainEnOff.Editable()));
        P.Close();
    end;

    // PR 2204 OpenEdit_RoCodeHost Cells.Plain No
    [Test]
    procedure RoCodeHost_ListPart_Plain()
    var
        P: TestPage "N26 RO Code Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.Plain.Editable()) <> 'No' then
            Error('RoCodeHost_ListPart_Plain: Editable() is %1, expected No', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // no row limit: the part's row is not a deciding fact (PR 2204 first, second and empty)
    [Test]
    procedure RoHost_ListPart_Plain_ThirdRow()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        AddThirdLine();
        P.OpenEdit();
        P.Cells.Next();
        P.Cells.Next();
        if Format(P.Cells.Plain.Editable()) <> 'No' then
            Error('RoHost_ListPart_Plain_ThirdRow: Editable() is %1, expected No', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // PR 2204 RunModal_RoHost Cells.Plain No
    [Test]
    [HandlerFunctions('RunModalHandler')]
    procedure RoHost_ListPart_Plain_RunModal()
    begin
        Initialize();
        Page.RunModal(Page::"N26 RO Host");
        if ModalAnswer <> 'No' then
            Error('RoHost_ListPart_Plain_RunModal: Editable() is %1, expected No', ModalAnswer);
    end;

    [ModalPageHandler]
    procedure RunModalHandler(var P: TestPage "N26 RO Host")
    begin
        ModalAnswer := Format(P.Cells.Plain.Editable());
    end;

    local procedure AddThirdLine()
    var
        Line: Record "N26 Line";
    begin
        Line."No." := 'C3';
        Line.Qty := 3;
        Line.Head := 'H1';
        Line.Insert();
    end;

    local procedure Initialize()
    var
        Line: Record "N26 Line";
        Head: Record "N26 Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."No." := 'C1';
        Line.Qty := 1;
        Line.Head := 'H1';
        Line.Insert();
        Line."No." := 'C2';
        Line.Qty := 2;
        Line.Insert();
    end;

    local procedure DeleteRows()
    var
        Line: Record "N26 Line";
    begin
        Line.DeleteAll();
    end;
}

// Shapes the rule leaves on main's path: measured as another rule, or not measured. The expected value is BC's
// answer where a cell measures it, else main's.
codeunit 51319 "N26 Kept Tests"
{
    Subtype = Test;

    var
        LookupAnswer: Text;

    // measured, not this rule: OpenEdit_LockedHost Cells.Plain Yes
    [Test]
    procedure LockedHost_ListPart_Plain()
    var
        P: TestPage "N26 Locked Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.Plain.Editable()) <> 'Yes' then
            Error('LockedHost_ListPart_Plain: Editable() is %1, expected Yes', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // measured, not this rule: OpenView_Host Cells.Plain Yes
    [Test]
    procedure Host_ListPart_Plain_OpenView()
    var
        P: TestPage "N26 Host";
    begin
        Initialize();
        P.OpenView();
        if Format(P.Cells.Plain.Editable()) <> 'Yes' then
            Error('Host_ListPart_Plain_OpenView: Editable() is %1, expected Yes', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // not measured: an element of a Time array (main refuses)
    [Test]
    procedure RoHost_ListPart_TimeElement()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.TimeCell.Editable()) <> 'No' then
            Error('RoHost_ListPart_TimeElement: Editable() is %1, expected No', Format(P.Cells.TimeCell.Editable()));
        P.Close();
    end;

    // not measured: a control bound to another expression (main refuses)
    [Test]
    procedure RoHost_ListPart_Expression()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.ExprCell.Editable()) <> 'No' then
            Error('RoHost_ListPart_Expression: Editable() is %1, expected No', Format(P.Cells.ExprCell.Editable()));
        P.Close();
    end;

    // not measured: a part a page extension extends (main answers Yes)
    [Test]
    procedure RoHost_ExtendedPart_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.ExtCells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_ExtendedPart_Plain: Editable() is %1, expected Yes', Format(P.ExtCells.Plain.Editable()));
        P.Close();
    end;

    // not measured: a control a page extension adds to the part (main answers Yes)
    [Test]
    procedure RoHost_ExtendedPart_ExtControl()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.ExtCells.ExtPlain.Editable()) <> 'Yes' then
            Error('RoHost_ExtendedPart_ExtControl: Editable() is %1, expected Yes', Format(P.ExtCells.ExtPlain.Editable()));
        P.Close();
    end;

    // not measured: a Worksheet host (main answers Yes)
    [Test]
    procedure RoSheetHost_LinkedPart_Plain()
    var
        P: TestPage "N26 RO Sheet Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Linked.Plain.Editable()) <> 'Yes' then
            Error('RoSheetHost_LinkedPart_Plain: Editable() is %1, expected Yes', Format(P.Linked.Plain.Editable()));
        P.Close();
    end;

    // not measured: a part of a part (main answers Yes)
    [Test]
    procedure RoNestHost_InnerPart_Plain()
    var
        P: TestPage "N26 RO Nest Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Nest.Inner.Plain.Editable()) <> 'Yes' then
            Error('RoNestHost_InnerPart_Plain: Editable() is %1, expected Yes', Format(P.Nest.Inner.Plain.Editable()));
    end;

    // not measured: a part that shows a List page (main answers Yes)
    [Test]
    procedure RoHost_ListPagePart_Plain()
    var
        P: TestPage "N26 RO List Part Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_ListPagePart_Plain: Editable() is %1, expected Yes', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // not measured: a host a page extension extends (main answers Yes)
    [Test]
    procedure RoExtHost_ListPart_Plain()
    var
        P: TestPage "N26 RO Ext Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.Plain.Editable()) <> 'Yes' then
            Error('RoExtHost_ListPart_Plain: Editable() is %1, expected Yes', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // measured (PR 2204 OpenEdit_RoDocHost Linked.Plain No), kept on main's path: a Document or ListPlus host is measured only over a table, by OpenEdit and OpenView
    [Test]
    procedure RoDocHost_LinkedPart_Plain()
    var
        P: TestPage "N26 RO Doc Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Linked.Plain.Editable()) <> 'No' then
            Error('RoDocHost_LinkedPart_Plain: Editable() is %1, expected No', Format(P.Linked.Plain.Editable()));
        P.Close();
    end;

    // measured (PR 2204 OpenView_RoPlusHost Linked.Plain No), kept on main's path: a Document or ListPlus host is measured only over a table, by OpenEdit and OpenView
    [Test]
    procedure RoPlusHost_LinkedPart_Plain()
    var
        P: TestPage "N26 RO Plus Host";
    begin
        Initialize();
        P.OpenView();
        if Format(P.Linked.Plain.Editable()) <> 'No' then
            Error('RoPlusHost_LinkedPart_Plain: Editable() is %1, expected No', Format(P.Linked.Plain.Editable()));
        P.Close();
    end;

    // measured (PR 2204 OpenEdit_RoDocHost HostPlain No), kept on main's path: a Document or ListPlus host is measured only over a table, by OpenEdit and OpenView
    [Test]
    procedure RoDocHost_HostPlain()
    var
        P: TestPage "N26 RO Doc Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.HostPlain.Editable()) <> 'No' then
            Error('RoDocHost_HostPlain: Editable() is %1, expected No', Format(P.HostPlain.Editable()));
        P.Close();
    end;

    // measured (PR 2204 OpenView_RoPlusHost HostPlain No), kept on main's path: a Document or ListPlus host is measured only over a table, by OpenEdit and OpenView
    [Test]
    procedure RoPlusHost_HostPlain()
    var
        P: TestPage "N26 RO Plus Host";
    begin
        Initialize();
        P.OpenView();
        if Format(P.HostPlain.Editable()) <> 'No' then
            Error('RoPlusHost_HostPlain: Editable() is %1, expected No', Format(P.HostPlain.Editable()));
        P.Close();
    end;

    // not measured under a read-only host: a part control whose Enabled expression is false (main's answer)
    [Test]
    procedure RoHost_PartControlEnExprFalse_Plain()
    var
        P: TestPage "N26 RO Mix Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.EnFalseCells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_PartControlEnExprFalse_Plain: Editable() is %1, expected Yes', Format(P.EnFalseCells.Plain.Editable()));
        P.Close();
    end;

    // not measured under a read-only host: a part control that says Visible = true (main's answer)
    [Test]
    procedure RoHost_PartControlVisibleLit_Plain()
    var
        P: TestPage "N26 RO Mix Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.VisLitCells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_PartControlVisibleLit_Plain: Editable() is %1, expected Yes', Format(P.VisLitCells.Plain.Editable()));
        P.Close();
    end;

    // not measured under a read-only host: a part in a group that says Editable = false (main's answer)
    [Test]
    procedure RoHost_LockedGroupPart_Plain()
    var
        P: TestPage "N26 RO Mix Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.LockedGrpCells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_LockedGroupPart_Plain: Editable() is %1, expected Yes', Format(P.LockedGrpCells.Plain.Editable()));
        P.Close();
    end;

    // not measured under a read-only host: a part page without InsertAllowed = false and DeleteAllowed = false (main's answer)
    [Test]
    procedure RoHost_PartPageInsertAllowed_Plain()
    var
        P: TestPage "N26 RO Mix Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.PlainPageCells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_PartPageInsertAllowed_Plain: Editable() is %1, expected Yes', Format(P.PlainPageCells.Plain.Editable()));
        P.Close();
    end;

    // not measured under a read-only host: CurrPage.Editable(true) in the part's OnInit (main's answer)
    [Test]
    procedure RoHost_PartOnInitEditable_Plain()
    var
        P: TestPage "N26 RO Mix Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.InitCells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_PartOnInitEditable_Plain: Editable() is %1, expected Yes', Format(P.InitCells.Plain.Editable()));
        P.Close();
    end;

    // not measured under a read-only host: CurrPage.Editable(true) in the part's OnAfterGetCurrRecord (main's answer)
    [Test]
    procedure RoHost_PartRowTriggerEditable_Plain()
    var
        P: TestPage "N26 RO Mix Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.RowCodeCells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_PartRowTriggerEditable_Plain: Editable() is %1, expected Yes', Format(P.RowCodeCells.Plain.Editable()));
        P.Close();
    end;

    // not measured under a read-only host: a field control whose Enabled expression is false (main's answer)
    [Test]
    procedure RoHost_FieldEnExprFalse()
    var
        P: TestPage "N26 RO Mix Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.VarOffCells.PlainEnVarOff.Editable()) <> 'Yes' then
            Error('RoHost_FieldEnExprFalse: Editable() is %1, expected Yes', Format(P.VarOffCells.PlainEnVarOff.Editable()));
        P.Close();
    end;

    // not measured under a read-only host: CurrPage.Editable(true) in the host's OnInit (main's answer)
    [Test]
    procedure RoInitHost_ListPart_Plain()
    var
        P: TestPage "N26 RO Init Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.Cells.Plain.Editable()) <> 'Yes' then
            Error('RoInitHost_ListPart_Plain: Editable() is %1, expected Yes', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // not measured under a read-only host: a Worksheet host's own page-variable control (main refuses) (main's answer)
    [Test]
    procedure RoSheetHost_HostPlain()
    var
        P: TestPage "N26 RO Sheet Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.HostPlain.Editable()) <> 'No' then
            Error('RoSheetHost_HostPlain: Editable() is %1, expected No', Format(P.HostPlain.Editable()));
        P.Close();
    end;

    // not measured: a host in lookup mode (main answers Yes)
    [Test]
    [HandlerFunctions('LookupHandler')]
    procedure RoHost_ListPart_Plain_LookupMode()
    var
        Host: Page "N26 RO Host";
    begin
        Initialize();
        Host.LookupMode(true);
        Host.RunModal();
        if LookupAnswer <> 'Yes' then
            Error('RoHost_ListPart_Plain_LookupMode: Editable() is %1, expected Yes', LookupAnswer);
    end;

    [ModalPageHandler]
    procedure LookupHandler(var P: TestPage "N26 RO Host")
    begin
        LookupAnswer := Format(P.Cells.Plain.Editable());
    end;

    // measured, pinned rule: a part control that says Editable = false (part_field_gate, no flag)
    [Test]
    procedure RoHost_PartControlEdOff_Plain()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        if Format(P.EdOffCells.Plain.Editable()) <> 'No' then
            Error('RoHost_PartControlEdOff_Plain: Editable() is %1, expected No', Format(P.EdOffCells.Plain.Editable()));
        P.Close();
    end;

    // not measured: Run of a Page variable caught by Trap (main answers Yes)
    [Test]
    procedure RoHost_ListPart_Plain_VarRunTrap()
    var
        P: TestPage "N26 RO Host";
        Host: Page "N26 RO Host";
    begin
        Initialize();
        P.Trap();
        Host.Run();
        if Format(P.Cells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_ListPart_Plain_VarRunTrap: Editable() is %1, expected Yes', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // not measured: the View action after OpenEdit (main answers Yes)
    [Test]
    procedure RoHost_ListPart_Plain_ViewAction()
    var
        P: TestPage "N26 RO Host";
    begin
        Initialize();
        P.OpenEdit();
        P.View().Invoke();
        if Format(P.Cells.Plain.Editable()) <> 'Yes' then
            Error('RoHost_ListPart_Plain_ViewAction: Editable() is %1, expected Yes', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    // not measured: static Page.Run answered by a PageHandler (main answers Yes)
    [Test]
    [HandlerFunctions('PageRunHandler')]
    procedure RoHost_ListPart_Plain_PageHandler()
    var
        Line: Record "N26 Line";
    begin
        Initialize();
        Page.Run(Page::"N26 RO Host");
        if LookupAnswer <> 'Yes' then
            Error('RoHost_ListPart_Plain_PageHandler: Editable() is %1, expected Yes', LookupAnswer);
    end;

    // not measured: Run of a Page variable without Trap (main answers Yes)
    [Test]
    [HandlerFunctions('PageRunHandler')]
    procedure RoHost_ListPart_Plain_VarRunHandler()
    var
        Host: Page "N26 RO Host";
    begin
        Initialize();
        Host.Run();
        if LookupAnswer <> 'Yes' then
            Error('RoHost_ListPart_Plain_VarRunHandler: Editable() is %1, expected Yes', LookupAnswer);
    end;

    // not measured: a host over a table that stands on no row (main answers Yes)
    [Test]
    procedure RoRowHost_NoRow()
    var
        R: TestPage "N26 RO Row Host";
    begin
        Initialize();
        DeleteHeads();
        R.OpenEdit();
        if Format(R.Cells.Plain.Editable()) <> 'Yes' then
            Error('RoRowHost_NoRow: Editable() is %1, expected Yes', Format(R.Cells.Plain.Editable()));
        R.Close();
    end;

    // not measured: a host after Next() (main answers Yes)
    [Test]
    procedure RoRowHost_AfterNext()
    var
        R: TestPage "N26 RO Row Host";
    begin
        Initialize();
        AddSecondHead();
        R.OpenEdit();
        R.Next();
        if Format(R.Cells.Plain.Editable()) <> 'Yes' then
            Error('RoRowHost_AfterNext: Editable() is %1, expected Yes', Format(R.Cells.Plain.Editable()));
        R.Close();
    end;

    [PageHandler]
    procedure PageRunHandler(var P: TestPage "N26 RO Host")
    begin
        LookupAnswer := Format(P.Cells.Plain.Editable());
    end;

    local procedure DeleteHeads()
    var
        Head: Record "N26 Head";
    begin
        Head.DeleteAll();
    end;

    local procedure AddSecondHead()
    var
        Head: Record "N26 Head";
    begin
        Head."No." := 'H2';
        Head.Insert();
    end;

    local procedure Initialize()
    var
        Line: Record "N26 Line";
        Head: Record "N26 Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."No." := 'C1';
        Line.Qty := 1;
        Line.Head := 'H1';
        Line.Insert();
        Line."No." := 'C2';
        Line.Qty := 2;
        Line.Insert();
    end;

    local procedure DeleteRows()
    var
        Line: Record "N26 Line";
    begin
        Line.DeleteAll();
    end;
}
