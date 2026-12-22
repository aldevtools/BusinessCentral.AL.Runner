// One codeunit per test, so that a test main refuses does not taint the next one on main.

codeunit 79720 "R7 T 79720"
{
    Subtype = Test;

    var
        Log: Codeunit "R7 Log";

    [Test]
    [HandlerFunctions('H')]
    procedure CardFind_RunModal_Error_MainsAnswer()
    begin
        Log.Start('error');
        asserterror Page.RunModal(Page::"R7 CardFind");
        if GetLastErrorText() <> 'r7 raised' then Error('text %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "R7 CardFind")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 79721 "R7 T 79721"
{
    Subtype = Test;

    var
        Log: Codeunit "R7 Log";

    [Test]
    [HandlerFunctions('H')]
    procedure CardFind_RunModal_TestField_MainsAnswer()
    begin
        Log.Start('testfield');
        asserterror Page.RunModal(Page::"R7 CardFind");
        if StrPos(GetLastErrorText(), 'Name') = 0 then Error('text %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "R7 CardFind")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 79722 "R7 T 79722"
{
    Subtype = Test;

    var
        Log: Codeunit "R7 Log";

    [Test]
    [HandlerFunctions('H')]
    procedure PlusNoRepeaterFind_RunModal_Error_MainsAnswer()
    begin
        Log.Start('error');
        asserterror Page.RunModal(Page::"R7 PlusFind");
        if GetLastErrorText() <> 'r7 raised' then Error('text %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "R7 PlusFind")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 79723 "R7 T 79723"
{
    Subtype = Test;

    var
        Log: Codeunit "R7 Log";
        Pg: Page "R7 CardFind";

    [Test]
    [HandlerFunctions('H')]
    procedure CardFind_LookupRunModal_Error_MainsAnswer()
    begin
        Log.Start('error');
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
        if GetLastErrorText() <> 'r7 raised' then Error('text %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "R7 CardFind")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 79724 "R7 T 79724"
{
    Subtype = Test;

    var
        Log: Codeunit "R7 Log";

    [Test]
    [HandlerFunctions('H')]
    procedure CardFind_PageRun_Error_Held()
    begin
        Log.Start('error');
        Page.Run(Page::"R7 CardFind");
        if GetLastErrorText() <> 'r7 raised' then Error('text %1', GetLastErrorText());
    end;

    [PageHandler]
    procedure H(var P: TestPage "R7 CardFind")
    begin
        P.Close();
    end;
}
