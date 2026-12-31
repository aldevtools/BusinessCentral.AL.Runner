// Part actions where main and head give the same answer. No refused test runs in this codeunit, so the answers hold no list of
// earlier refused tests, which differs between main and head.
codeunit 54705 "NHE Clean Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NHE Log";

    local procedure Init()
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Log.Reset();
    end;

    local procedure PartAction()
    var
        Host: Record "NHE Host";
        P: TestPage "NHE Doc NewOnly";
    begin
        P.OpenEdit();
        P.New();
        P.Lines.Look.Invoke();
        Error('%1 hosts=%2', Log.Take(), Host.Count());
    end;

    [Test]
    procedure NewRecordOnlyPartAction()
    begin
        Init();
        PartAction();
    end;

    [Test]
    procedure NewRecordOnlyBlankInsertWritesThenFailsPartAction()
    begin
        BlankInsert('ARM');
    end;

    // A variable of a single instance that the failed insert's trigger set: main runs no trigger there.
    [Test]
    procedure NewRecordOnlyBlankInsertSetsVariableThenFails()
    begin
        BlankInsert('SETS');
    end;

    // A statement of the insert's trigger that the runner refuses: main runs no trigger there.
    [Test]
    procedure NewRecordOnlyBlankInsertRefusedStatement()
    begin
        BlankInsert('REFUSED');
    end;

    local procedure BlankInsert(Arm: Code[20])
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
        P: TestPage "NHE Doc NewOnly";
    begin
        Init();
        Line."Host No." := Arm;
        Line.Insert();
        P.OpenEdit();
        P.New();
        P.Lines.Look.Invoke();
        Error('%1 hosts=%2 lines=%3', Log.Take(), Host.Count(), Line.Count());
    end;

    // The blank key exists already.
    [Test]
    procedure NewRecordOnlyBlankKeyExistsPartAction()
    var
        Host: Record "NHE Host";
    begin
        Init();
        Host.Init();
        Host.Insert();
        PartAction();
    end;
}
