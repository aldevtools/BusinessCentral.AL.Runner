// Measured steps: served under the assumption. Two shapes keep main's answer: the RecordRef read (the runtime counts its
// lock as a RecordRef lock, which no cell has beside this) and the pinned one, clean on main and here.
codeunit 60200 "NB Partner"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PartnerShapeFourCommits()
    var
        Row: Record "NB Row";
        O: Record "NB Row";
        S: Record "NB Side";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        Commit();
        Commit();
        S.ReadIsolation := IsolationLevel::UpdLock;
        S."No." := 'S';
        S.Find();
        S.Qty += 1;
        S.Modify();
        O.Get('B');
        O.Qty := 3;
        O.Modify();
        H.Finish(Row, 'WRITTEN');
    end;
}

codeunit 60201 "NB Own Row"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UpdLockGetOwnRow()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.Get('A');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60202 "NB RR Other Row"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RepeatableReadGetOtherRowThenOtherRowWritten()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::RepeatableRead;
        R.Get('B');
        R.Qty := 3;
        R.Modify();
        H.Finish(Row, 'WRITTEN');
    end;
}

codeunit 60203 "NB Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DeleteAfterUpdLockGetOtherRow()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.Get('B');
        H.FinishDelete(Row, 'DB:RecordChanged');
    end;
}

codeunit 60204 "NB LockTable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LockTableAfterUpdLockGet()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.Get('A');
        R.LockTable();
        H.Finish(Row, 'WRITTEN');
    end;
}

codeunit 60205 "NB Called"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UpdLockGetInCalledCodeunit()
    var
        Row: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        H.ReadOwnRow();
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60206 "NB RecordRef Read"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RecordRefUpdLockFindFirstOtherTable()
    var
        Row: Record "NB Row";
        H: Codeunit "NB Help";
        RR: RecordRef;
    begin
        H.MakeStale(Row);
        RR.Open(Database::"NB Side");
        RR.ReadIsolation := IsolationLevel::UpdLock;
        RR.FindFirst();
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60207 "NB Pinned"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PinnedUpdLockGetOtherRow()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.Get('B');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}
