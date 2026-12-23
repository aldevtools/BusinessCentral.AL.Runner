// One codeunit per test, so that a test main refuses does not taint the next one on main.

codeunit 79620 "R6 T 79620"
{
    Subtype = Test;

    var
        Log: Codeunit "R6 Log";

    [Test]
    procedure CardWithPart_OpenNew_RawError()
    var
        P: TestPage "R6 CardPart";
    begin
        Log.Start('error');
        asserterror P.OpenNew();
        if GetLastErrorText() <> 'r6 raised' then Error('text %1', GetLastErrorText());
    end;
}

codeunit 79621 "R6 T 79621"
{
    Subtype = Test;

    var
        Log: Codeunit "R6 Log";

    [Test]
    [HandlerFunctions('H')]
    procedure CardNotEditable_RunModal_RunsNoNewRecord()
    begin
        Log.Start('');
        Page.RunModal(Page::"R6 CardNotEd");
        if Log.NewRecords() <> 0 then Error('runs %1', Log.NewRecords());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "R6 CardNotEd")
    begin
        P.OK().Invoke();
    end;
}

codeunit 79622 "R6 T 79622"
{
    Subtype = Test;

    var
        Log: Codeunit "R6 Log";

    [Test]
    [HandlerFunctions('H')]
    procedure ListNoInsertFind_RunModal_Quiet_MainsCount()
    begin
        Log.Start('');
        Page.RunModal(Page::"R6 ListNoInsFind");
        if Log.NewRecords() <> 0 then Error('runs %1', Log.NewRecords());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "R6 ListNoInsFind")
    begin
        P.OK().Invoke();
    end;
}

codeunit 79623 "R6 T 79623"
{
    Subtype = Test;

    var
        Log: Codeunit "R6 Log";

    [Test]
    [HandlerFunctions('H')]
    procedure ListFind_RunModal_Raise_MainsAnswer()
    begin
        Log.Start('error');
        asserterror Page.RunModal(Page::"R6 ListFind");
        if GetLastErrorText() <> 'r6 raised' then Error('text %1', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "R6 ListFind")
    begin
        P.OK().Invoke();
    end;
}
