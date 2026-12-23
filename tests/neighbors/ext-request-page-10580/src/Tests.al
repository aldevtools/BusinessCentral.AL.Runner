codeunit 71420 "NRT Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "NRT Trace";

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('SharedHandler')]
    procedure Trace_Default_Runs()
    begin
        T.Take();
        Report.RunModal(Report::"NRT Shared", true);
        Check('base open;ext open;base pre;ext pre;', T.Take());
    end;

    [Test]
    [HandlerFunctions('SharedHandler')]
    procedure Trace_WriteTableOffAgain_Runs()
    begin
        T.Take();
        T.WriteTable(true);
        T.WriteTable(false);
        Report.RunModal(Report::"NRT Shared", true);
        Check('base open;ext open;base pre;ext pre;', T.Take());
    end;

    [RequestPageHandler]
    procedure SharedHandler(var RP: TestRequestPage "NRT Shared")
    begin
        RP.OK().Invoke();
    end;

}

codeunit 71421 "NRT Neighbors Write Table"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "NRT Trace";

    [Test]
    [HandlerFunctions('SharedHandler')]
    procedure Trace_WriteTableOn_Refused()
    begin
        T.Take();
        T.WriteTable(true);
        Report.RunModal(Report::"NRT Shared", true);
        T.WriteTable(false);
    end;

    [RequestPageHandler]
    procedure SharedHandler(var RP: TestRequestPage "NRT Shared")
    begin
        RP.OK().Invoke();
    end;
}

codeunit 71422 "NRT Neighbors Counting"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        TC: Codeunit "NRT Trace Counting";

    [Test]
    [HandlerFunctions('CountingHandler')]
    procedure Trace_AddWithAnotherStatement_Refused()
    begin
        TC.Take();
        Report.RunModal(Report::"NRT Counting", true);
    end;

    [RequestPageHandler]
    procedure CountingHandler(var RP: TestRequestPage "NRT Counting")
    begin
        RP.OK().Invoke();
    end;
}

codeunit 71423 "NRT Neighbors Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('PlainHandler')]
    procedure Trace_NotSingleInstance_Refused()
    begin
        Report.RunModal(Report::"NRT Plain", true);
    end;

    [RequestPageHandler]
    procedure PlainHandler(var RP: TestRequestPage "NRT Plain")
    begin
        RP.OK().Invoke();
    end;
}

codeunit 71424 "NRT Neighbors Text"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        TL: Codeunit "NRT Text Log";

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('TextHandler')]
    procedure TextLog_Runs()
    begin
        TL.Take();
        Report.RunModal(Report::"NRT Text", true);
        Check('base open;ext open;ext pre;', TL.Take());
    end;

    [Test]
    [HandlerFunctions('TextHandlerWritesRow')]
    procedure TextLog_HandlerWritesRow_Runs()
    var
        Row: Record "NRT Row";
    begin
        TL.Take();
        Row.DeleteAll();
        Commit();
        Report.RunModal(Report::"NRT Text", true);
        Check('base open;ext open;ext pre;', TL.Take());
        if not Row.Get(7) then
            Error('row missing');
    end;

    [RequestPageHandler]
    procedure TextHandler(var RP: TestRequestPage "NRT Text")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TextHandlerWritesRow(var RP: TestRequestPage "NRT Text")
    var
        Row: Record "NRT Row";
    begin
        Row.Id := 7;
        Row.Insert();
        RP.OK().Invoke();
    end;
}
