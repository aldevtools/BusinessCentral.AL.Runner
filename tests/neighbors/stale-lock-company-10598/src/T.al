// A Modify through a buffer made stale by another variable's committed Modify, after a LockTable (al-runner issue 10598).
// Q1 and Q2 are the cells of corpus PR 2293, "REC Stale Lock Company"; Q3 to Q8 those of corpus PR 2313, "REC Stale Lock Company Beside".
// The Refused_ tests are shapes beside such a lock that no cell has.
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

table 53102 "SLC Side"
{
    fields
    {
        field(1; "No."; Integer) { }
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

    [Test]
    procedure Q3_LockInOtherCompany_Get()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        Any.Get(1);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Q4_LockInOtherCompany_InsertOfOtherTable()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        Side."No." := 1;
        Side.Insert(false);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Q5_LockInOtherCompany_LockOfOtherTable()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        Side.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Q6_LockInOtherCompany_ModifyTrue()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        asserterror Stale.Modify(true);
        RecordChanged();
    end;

    [Test]
    procedure Q7_LockInOtherCompany_Delete()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        asserterror Stale.Delete(false);
        RecordChanged();
    end;

    [Test]
    procedure Q8_LockInOtherCompany_AllSteps()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        Any.Get(1);
        Side."No." := 1;
        Side.Insert(false);
        Side.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Refused_Find()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        Any.SetRange("No.", 1);
        Any.FindFirst();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Refused_Count()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        N := Any.Count();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Refused_GetOfAnotherTable()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        if Side.Get(1) then;
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Refused_DeleteTrue()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockInOther();
        asserterror Stale.Delete(true);
        RecordChanged();
    end;

    [Test]
    procedure Refused_FirstLockThroughRecordRef()
    var
        Stale: Record "SLC Row";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        RR.Open(Database::"SLC Row", false, 'SLC Other Co');
        RR.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Refused_OtherTableLockedThroughRecordRef()
    var
        Stale: Record "SLC Row";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        LockInOther();
        RR.Open(Database::"SLC Side");
        RR.LockTable();
        ModifyRaises(Stale);
    end;

    local procedure LockInOther()
    var
        InOther: Record "SLC Row";
    begin
        InOther.ChangeCompany('SLC Other Co');
        InOther.LockTable();
    end;

    local procedure MakeStale(var Stale: Record "SLC Row")
    var
        Writer: Record "SLC Row";
        Side: Record "SLC Side";
    begin
        Stale.DeleteAll();
        Side.DeleteAll();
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
        RecordChanged();
    end;

    local procedure RecordChanged()
    begin
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('code %1', GetLastErrorCode());
    end;
}
