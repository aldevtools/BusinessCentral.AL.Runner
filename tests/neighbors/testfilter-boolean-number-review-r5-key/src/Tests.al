codeunit 52037 "R5 Key Tests"
{
    Subtype = Test;

    // A test that runs on both binaries: the table is seeded.
    [Test]
    procedure Seeds()
    var
        R: Record "R5 Row";
    begin
        R.Seed();
    end;

    // The primary key assigned on Rec: main refuses the run (an action left another primary key in Rec).
    [Test]
    procedure AssignKey()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.AssignKeyAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52038 "R5 Key Modify Tests"
{
    Subtype = Test;

    [Test]
    procedure AssignKeyThenModify()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.AssignKeyModifyAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52040 "R5 No Get Tests"
{
    Subtype = Test;

    // A local RecordRef that was never filled from Rec: main refuses the run as well.
    [Test]
    procedure SetTableLocalNoGet()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetTableLocalNoGetAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}
