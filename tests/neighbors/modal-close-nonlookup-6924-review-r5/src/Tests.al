// One codeunit per test, so that a test main refuses does not taint the next one on main.

codeunit 69620 "NB R5 T 69620"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('H')]
    procedure P0_Card_QueryCloseRaises_MainsAnswer()
    var
        Row: Record "NB R5 Row";
        P: Page "NB R5 Card QueryRaises";
    begin
        Row.DeleteAll();
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then
            Error('got %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var Modal: TestPage "NB R5 Card QueryRaises")
    begin
        Error('Handler failure');
    end;
}

codeunit 69621 "NB R5 T 69621"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('H')]
    procedure P0_List_ClosePageRaises_MainsAnswer()
    var
        Row: Record "NB R5 Row";
        P: Page "NB R5 List CloseRaises";
    begin
        Row.DeleteAll();
        Row.Code := 'A';
        Row.Insert();
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then
            Error('got %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var Modal: TestPage "NB R5 List CloseRaises")
    begin
        Error('Handler failure');
    end;
}

codeunit 69622 "NB R5 T 69622"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('H')]
    procedure TwoExtensionsSplitTheTriggers_MainsAnswer()
    var
        Row: Record "NB R5 Row";
        P: Page "NB R5 Card Split";
    begin
        Row.DeleteAll();
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then
            Error('got %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var Modal: TestPage "NB R5 Card Split")
    begin
        Error('Handler failure');
    end;
}

codeunit 69623 "NB R5 T 69623"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('H')]
    procedure ListHost_StaticStatement_MainsAnswer()
    var
        Row: Record "NB R5 Row";
    begin
        Row.DeleteAll();
        Row.Code := 'A';
        Row.Insert();
        asserterror Page.RunModal(Page::"NB R5 List Refuses");
        if GetLastErrorText() <> 'Handler failure' then
            Error('got %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var Modal: TestPage "NB R5 List Refuses")
    begin
        Error('Handler failure');
    end;
}

codeunit 69624 "NB R5 T 69624"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('H')]
    procedure ListHost_LookupModeFalse_NoPart_MainsAnswer()
    var
        Row: Record "NB R5 Row";
        P: Page "NB R5 List Refuses";
    begin
        Row.DeleteAll();
        Row.Code := 'A';
        Row.Insert();
        P.LookupMode(false);
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then
            Error('got %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var Modal: TestPage "NB R5 List Refuses")
    begin
        Error('Handler failure');
    end;
}

codeunit 69625 "NB R5 T 69625"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('H')]
    procedure ListHost_StaticStatement_OnePart_MainsAnswer()
    var
        Row: Record "NB R5 Row";
    begin
        Row.DeleteAll();
        Row.Code := 'A';
        Row.Insert();
        asserterror Page.RunModal(Page::"NB R5 List OnePart");
        if GetLastErrorText() <> 'Handler failure' then
            Error('got %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var Modal: TestPage "NB R5 List OnePart")
    begin
        Error('Handler failure');
    end;
}

codeunit 69626 "NB R5 T 69626"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('H')]
    procedure ListHost_EmptyTable_LookupMode_OnePart_MainsAnswer()
    var
        Row: Record "NB R5 Row";
        P: Page "NB R5 List OnePart";
    begin
        Row.DeleteAll();
        P.LookupMode(true);
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then
            Error('got %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var Modal: TestPage "NB R5 List OnePart")
    begin
        Error('Handler failure');
    end;
}

codeunit 69627 "NB R5 T 69627"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('H')]
    procedure ListHost_BlankRow_OnePart_Flagged()
    var
        Row: Record "NB R5 Row";
        P: Page "NB R5 List OnePart";
    begin
        Row.DeleteAll();
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then
            Error('got %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var Modal: TestPage "NB R5 List OnePart")
    begin
        Error('Handler failure');
    end;
}
