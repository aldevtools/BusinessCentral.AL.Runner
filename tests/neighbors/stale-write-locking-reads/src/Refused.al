// Shapes no cell measures: main's answer.
codeunit 60100 "NB Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NextBesideFindSet()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.SetRange("No.", 'B');
        R.FindSet();
        if R.Next() = 0 then;
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60101 "NB Count"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UpdLockCount()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        if R.Count() = 0 then;
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60102 "NB FindSet Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UpdLockFindSetOtherTable()
    var
        Row: Record "NB Row";
        S: Record "NB Side";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        S.ReadIsolation := IsolationLevel::UpdLock;
        S.FindSet();
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60103 "NB For Update"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindSetForUpdateOtherTableBesideUpdLockGet()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        S: Record "NB Side";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.Get('B');
        S.FindSet(true);
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60104 "NB Empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure EmptyFindLastOtherTable()
    var
        Row: Record "NB Row";
        S: Record "NB Side";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        S.DeleteAll();
        Commit();
        S.ReadIsolation := IsolationLevel::UpdLock;
        if S.FindLast() then;
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60105 "NB Before Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure IsolationSetBeforeCommit()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        Commit();
        R.Get('B');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60106 "NB Company"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadInAnotherCompany()
    var
        Row: Record "NB Row";
        S: Record "NB Side";
        C: Record Company;
        H: Codeunit "NB Help";
    begin
        C.Name := 'NBOTHER';
        if C.Insert() then;
        S.ChangeCompany('NBOTHER');
        S.DeleteAll();
        S."No." := 'S';
        S.Insert();
        Commit();
        H.MakeStale(Row);
        S.ReadIsolation := IsolationLevel::UpdLock;
        if S.FindFirst() then;
        H.Finish(Row, 'DB:RecordChanged');
    end;

    [Test]
    procedure LockTableInAnotherCompany()
    var
        Row: Record "NB Row";
        Other: Record "NB Side";
        Own: Record "NB Side";
        C: Record Company;
        H: Codeunit "NB Help";
    begin
        C.Name := 'NBOTHER';
        if C.Insert() then;
        Own.DeleteAll();
        Own."No." := 'S';
        Own.Insert();
        Commit();
        H.MakeStale(Row);
        Other.ChangeCompany('NBOTHER');
        Other.LockTable();
        Own.ReadIsolation := IsolationLevel::UpdLock;
        if Own.FindFirst() then;
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60107 "NB RecordRef Lock"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RecordRefLockBeside()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
        RR: RecordRef;
    begin
        H.MakeStale(Row);
        RR.Open(Database::"NB Side");
        RR.LockTable();
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.Get('A');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60108 "NB RR Own"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RepeatableReadGetOwnRow()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::RepeatableRead;
        R.Get('A');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60109 "NB RR Own Written"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RepeatableReadGetOwnRowThenOtherRowWritten()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        O: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::RepeatableRead;
        R.Get('A');
        O.Get('B');
        O.Qty := 3;
        O.Modify();
        H.Finish(Row, 'WRITTEN');
    end;
}

codeunit 60110 "NB RR Other Table"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RepeatableReadGetOtherTable()
    var
        Row: Record "NB Row";
        S: Record "NB Side";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        S.ReadIsolation := IsolationLevel::RepeatableRead;
        S.Get('S');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}
