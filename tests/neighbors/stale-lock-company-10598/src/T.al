// A Modify through a buffer made stale by another variable's committed Modify, after a LockTable (al-runner issue 10598).
// Q1 and Q2 are the cells of corpus PR 2293, "REC Stale Lock Company".
table 53100 "SLC Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Body; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 53101 "SLC Tests"
{
    Subtype = Test;

    [Test]
    procedure Q1_NothingBetween()
    var
        Stale: Record "SLC Row";
    begin
        MakeStale(Stale);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Q2_LockInOtherCompany()
    var
        Stale: Record "SLC Row";
        InOther: Record "SLC Row";
    begin
        MakeStale(Stale);
        InOther.ChangeCompany('SLC Other Co');
        InOther.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure LockInOwnCompany()
    var
        Stale: Record "SLC Row";
        Own: Record "SLC Row";
    begin
        MakeStale(Stale);
        Own.LockTable();
        Stale.Body := 'stale';
        Stale.Modify(false);
        Own.Get(1);
        if Own.Body <> 'stale' then
            Error('not stored: %1', Own.Body);
    end;

    local procedure MakeStale(var Stale: Record "SLC Row")
    var
        Writer: Record "SLC Row";
    begin
        Stale.DeleteAll();
        Stale."No." := 1;
        Stale.Body := 'start';
        Stale.Insert(false);
        Writer.Get(1);
        Writer.Body := 'other';
        Writer.Modify(false);
        Commit();
    end;

    local procedure ModifyRaises(var Stale: Record "SLC Row")
    begin
        Stale.Body := 'stale';
        asserterror Stale.Modify(false);
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('code %1', GetLastErrorCode());
    end;
}
