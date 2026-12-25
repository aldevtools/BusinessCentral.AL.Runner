codeunit 78660 "NCA Issue Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Setup Store";

    local procedure Initialize()
    begin
        ClearAll();
    end;

    [Test]
    procedure TestOwner_SaveBetweenTwoInitialize()
    begin
        Initialize();
        Store.Save();
        Initialize();
        Check('rows=1 saved=0 num=0 setup', Store.State());
    end;

    [Test]
    procedure TestOwner_ClearAllTwice()
    begin
        Store.Save();
        ClearAll();
        Store.Save();
        ClearAll();
        // The test codeunit's store still holds the row of the test before.
        Check('rows=3 saved=0 num=0 setup', Store.State());
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

codeunit 78661 "NCA Handler Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Setup Store";

    [Test]
    [HandlerFunctions('ClearsInConfirm')]
    procedure TestOwner_ClearAllInHandler()
    begin
        Store.Save();
        if Confirm('clear?') then;
        if Store.State() <> 'rows=1 saved=0 num=0 setup' then
            Error(Store.State());
    end;

    [ConfirmHandler]
    procedure ClearsInConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        ClearAll();
        Reply := true;
    end;
}

codeunit 78662 "NCA Shape Tests"
{
    Subtype = Test;

    [Test]
    procedure Variables_Unused() begin Check(0, 'rows=1 page=0 report=0'); end;
    [Test]
    procedure Dialog_Open() begin Check(1, 'rows=1 page=0 report=0'); end;
    [Test]
    procedure PageVariable_OwnProcedure() begin Check(2, 'rows=1 page=0 report=0'); end;
    [Test]
    procedure ReportVariable_OwnProcedure() begin Check(3, 'rows=1 page=0 report=0'); end;

    [Test]
    [HandlerFunctions('PageRan')]
    procedure Refused_PageVariable_Ran() begin Check(4, ''); end;
    [Test]
    procedure Refused_PageVariable_SetRecord() begin Check(5, ''); end;
    [Test]
    procedure Refused_PageVariable_SetTableView() begin Check(6, ''); end;
    [Test]
    procedure Refused_ReportVariable_SetTableView() begin Check(7, ''); end;
    [Test]
    procedure Refused_PageVariable_BoundCodeunit() begin Check(8, ''); end;
    [Test]
    procedure Refused_PageVariable_SharedTempTable() begin Check(9, ''); end;
    [Test]
    procedure Refused_Store_SharedTempTable() begin Check(10, ''); end;

    [Test]
    procedure Refused_SecondHolder()
    var
        Owner: Codeunit "NCA Second Holder Owner";
    begin
        if Owner.Run() = '' then
            Error('no state');
    end;

    [Test]
    procedure Refused_XmlPortVariable()
    var
        Owner: Codeunit "NCA XmlPort Owner";
    begin
        Owner.Run();
    end;

    local procedure Check(What: Integer; Expected: Text)
    var
        Owner: Codeunit "NCA Owner";
        Actual: Text;
    begin
        Actual := Owner.Run(What);
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [PageHandler]
    procedure PageRan(var P: TestPage "NCA Page")
    begin
    end;
}
