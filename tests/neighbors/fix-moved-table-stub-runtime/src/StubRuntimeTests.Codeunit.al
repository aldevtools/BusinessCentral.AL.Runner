// The run time of a Record that binds a Moved stub, in an app on the stub's app only (corpus PR 1939,
// MvMovedStubShapes.al, StubOnlyAppNsRecord_*). The apps are dependency packages, whose propagateDependencies the runner
// does not read: the name binds the live table, main's result on main and head. The stub-only field stays refused on both.
// The workspace-mode run, where the name binds the stub, is al-testrun tests/suite/moved_stub_runtime.rs.
namespace NB.StubRuntime;

codeunit 50394 "NB Stub Runtime Tests"
{
    Subtype = Test;

    [Test]
    procedure StubRecord_InsertThenCount_LiveRows()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.DeleteAll();
        Codeunit.Run(50391);
        if Row.Count() <> 2 then
            Error('count %1', Row.Count());
        Row.Get(1);
        if Row.Name <> 'from V' then
            Error('row1 %1', Row.Name);
        Row.Get(2);
        if Row.Name <> 'count=1' then
            Error('row2 %1', Row.Name);
    end;

    [Test]
    procedure StubRecord_GetLiveRow_Found()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.DeleteAll();
        Row.Id := 10;
        Row.Name := 'from A';
        Row.Insert();
        Codeunit.Run(50392);
        Row.Get(11);
        if Row.Name <> 'get=Yes:from A' then
            Error('row11 %1', Row.Name);
    end;

    [Test]
    procedure StubRecord_StubOnlyField_Error()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.DeleteAll();
        asserterror Codeunit.Run(50393);
        if GetLastErrorText() <> 'The supplied field number ''3'' cannot be found in the ''NB Ns Row'' table.' then
            Error('text %1', GetLastErrorText());
        if Row.Get(20) then
            Error('row20');
    end;

    [Test]
    procedure StubRecord_StubOnlyFieldRead()
    begin
        Codeunit.Run(50395);
    end;

    [Test]
    procedure StubRecord_Modify()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.DeleteAll();
        Row.Id := 10;
        Row.Insert();
        Codeunit.Run(50396);
    end;

    [Test]
    procedure StubRecord_InsertTrue()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.DeleteAll();
        Codeunit.Run(50397);
        if not Row.Get(30) then
            Error('row30');
    end;
}
