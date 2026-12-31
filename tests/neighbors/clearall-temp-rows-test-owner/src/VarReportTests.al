// Served: the measured uses of the report variable (corpus PR 2845, ClearAllReportVarTests.al).
codeunit 78684 "NCA Var Served Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Var Store";

    [Test]
    procedure VarView()
    begin
        Store.View();
        ClearAll();
        Check('store=1 num=0 rows=0', Store.State());
    end;

    [Test]
    procedure VarRun()
    begin
        Store.RunIt();
        ClearAll();
        Check('store=1 num=0 rows=0', Store.State());
    end;

    [Test]
    procedure VarOutsideRecord()
    var
        Outside: Record "NCA Row" temporary;
    begin
        Store.Share(Outside);
        ClearAll();
        Check('store=1 num=0 rows=0', Store.State());
        Check('1', Format(Outside.Count()));
    end;

    [Test]
    procedure VarBound()
    var
        Publisher: Codeunit "NCA Publisher";
        Hits: Integer;
    begin
        Store.Bind();
        ClearAll();
        Publisher.Raise(Hits);
        Check('0', Format(Hits));
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

// Not measured: the report keeps its state, as before.
codeunit 78685 "NCA Var Kept Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Var Store";

    [Test]
    procedure VarRunModal()
    begin
        Store.RunModalIt();
        ClearAll();
        Check('store=1 num=5 rows=1', Store.State());
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

codeunit 78686 "NCA Var Execute Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Var Store";

    [Test]
    procedure VarExecute()
    begin
        Store.ExecuteIt();
        ClearAll();
        if Store.State() <> 'store=1 num=5 rows=1' then
            Error('got %1', Store.State());
    end;
}

codeunit 78687 "NCA Var Request Page Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Var Store";

    [Test]
    [HandlerFunctions('RequestPage')]
    procedure VarRequestPage()
    begin
        // Run empties the report variable, before ClearAll() too.
        Store.RunWithRequestPage();
        ClearAll();
        if Store.State() <> 'store=1 num=0 rows=0' then
            Error('got %1', Store.State());
    end;

    [RequestPageHandler]
    procedure RequestPage(var Page: TestRequestPage "NCA Var Report")
    begin
        Page.OK().Invoke();
    end;
}

codeunit 78688 "NCA Var Two Globals Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Var Array Store";
        Second: Codeunit "NCA Var Array Store";

    [Test]
    procedure VarArrayTwoGlobals()
    begin
        Second := First;
        First.Use();
        ClearAll();
        if Second.State() <> 'store=1 num=5 rows=1' then
            Error('got %1', Second.State());
    end;
}

// A method or a trigger of the report runs. With a temporary record Business Central crashes: refused.
codeunit 78689 "NCA Var Running Tests" implements "NCA Clearer"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Var Store";

    procedure DoClear()
    begin
        ClearAll();
    end;

    // First: a test after a refused one is flagged for that alone.
    [Test]
    procedure VarRunningNoRecordUse()
    begin
        Store.CallBackNoUse(this);
    end;

    [Test]
    procedure VarRunningProcedure()
    begin
        Store.CallBack(this);
    end;

    [Test]
    procedure VarRunningOnPreReport()
    begin
        Store.RunCallingBack(this);
    end;

    // Last: it reads the report variable after the running procedure returned, a new instance.
    [Test]
    procedure VarRunningReturned()
    var
        State: Text;
    begin
        Store.CallBackNoUse(this);
        State := Store.State();
        if State <> 'store=1 num=0 rows=0' then
            Error('got %1', State);
    end;
}

codeunit 78659 "NCA Numbers Running Tests" implements "NCA Clearer"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Numbers Store";

    procedure DoClear()
    begin
        ClearAll();
    end;

    [Test]
    procedure VarRunningNumbersOnly()
    begin
        if Store.CallBack(this) <> 8 then
            Error('the running procedure lost its globals');
    end;
}
