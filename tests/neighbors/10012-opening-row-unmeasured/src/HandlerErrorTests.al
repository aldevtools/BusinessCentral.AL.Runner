// Review round 1: a ModalPageHandler that raises an error closes the page; the opening row stays not pinned (al-runner issue
// 10012). Main refuses all of these at the open.
codeunit 81253 "OR Handler Error Tests"
{
    Subtype = Test;

    local procedure Fill(var TempRow: Record "OR Row" temporary)
    var
        i: Integer;
    begin
        for i := 1 to 5 do begin
            TempRow.Init();
            TempRow.Id := i;
            if i in [2, 3, 4] then
                TempRow.Grp := 'A'
            else
                TempRow.Grp := 'B';
            TempRow.Insert();
        end;
    end;

    [Test]
    [HandlerFunctions('PickErrorHandler')]
    procedure HandlerError_ThenCurrentId()
    var
        TempRow: Record "OR Row" temporary;
        Pick: Page "OR Pick List";
    begin
        Fill(TempRow);
        Pick.SetRows(TempRow, false);
        asserterror Pick.RunModal();
        if Pick.CurrentId() <> 0 then
            Error('CurrentId %1', Pick.CurrentId());
    end;

    [Test]
    [HandlerFunctions('PickErrorHandler')]
    procedure HandlerError_ThenGetRecord()
    var
        TempRow: Record "OR Row" temporary;
        Row: Record "OR Row";
        Pick: Page "OR Pick List";
    begin
        Fill(TempRow);
        Pick.SetRows(TempRow, false);
        asserterror Pick.RunModal();
        Pick.GetRecord(Row);
        if Row.Id <> 0 then
            Error('GetRecord %1', Row.Id);
    end;

    [Test]
    [HandlerFunctions('PickErrorHandler')]
    procedure HandlerError_ThenSetSelectionFilter()
    var
        TempRow: Record "OR Row" temporary;
        Row: Record "OR Row";
        Pick: Page "OR Pick List";
    begin
        Fill(TempRow);
        Pick.SetRows(TempRow, false);
        asserterror Pick.RunModal();
        Pick.SetSelectionFilter(Row);
        if Row.Count() <> 0 then
            Error('SetSelectionFilter %1', Row.Count());
    end;

    [Test]
    [HandlerFunctions('PickErrorHandler')]
    procedure HandlerError_NoCloseTrigger()
    var
        TempRow: Record "OR Row" temporary;
        Pick: Page "OR Pick List";
    begin
        Fill(TempRow);
        Pick.SetRows(TempRow, false);
        asserterror Pick.RunModal();
    end;

    [Test]
    [HandlerFunctions('CloseQErrorHandler')]
    procedure HandlerError_OnQueryClosePage()
    var
        TempRow: Record "OR Row" temporary;
        Pick: Page "OR Close Q";
    begin
        Fill(TempRow);
        Pick.SetRows(TempRow);
        asserterror Pick.RunModal();
    end;

    [Test]
    [HandlerFunctions('CloseCErrorHandler')]
    procedure HandlerError_OnClosePage()
    var
        TempRow: Record "OR Row" temporary;
        Pick: Page "OR Close C";
    begin
        Fill(TempRow);
        Pick.SetRows(TempRow);
        asserterror Pick.RunModal();
    end;

    [Test]
    [HandlerFunctions('CloseSErrorHandler')]
    procedure HandlerError_CloseEventSubscriber()
    var
        TempRow: Record "OR Row" temporary;
        Pick: Page "OR Close S";
    begin
        Fill(TempRow);
        Pick.SetRows(TempRow);
        asserterror Pick.RunModal();
    end;

    [Test]
    [HandlerFunctions('CloseXErrorHandler')]
    procedure HandlerError_ExtensionClosePage()
    var
        TempRow: Record "OR Row" temporary;
        Pick: Page "OR Close X";
    begin
        Fill(TempRow);
        Pick.SetRows(TempRow);
        asserterror Pick.RunModal();
    end;

    [Test]
    procedure Document_OpenView_LeftOpenAtTestEnd()
    var
        Row: Record "OR Row";
        Doc: TestPage "OR Doc";
    begin
        Row.DeleteAll();
        Row.Id := 3;
        Row.Insert();
        Doc.OpenView();
    end;

    [ModalPageHandler]
    procedure PickErrorHandler(var Pick: TestPage "OR Pick List")
    begin
        Error('handler error');
    end;

    [ModalPageHandler]
    procedure CloseQErrorHandler(var Pick: TestPage "OR Close Q")
    begin
        Error('handler error');
    end;

    [ModalPageHandler]
    procedure CloseCErrorHandler(var Pick: TestPage "OR Close C")
    begin
        Error('handler error');
    end;

    [ModalPageHandler]
    procedure CloseSErrorHandler(var Pick: TestPage "OR Close S")
    begin
        Error('handler error');
    end;

    [ModalPageHandler]
    procedure CloseXErrorHandler(var Pick: TestPage "OR Close X")
    begin
        Error('handler error');
    end;
}
