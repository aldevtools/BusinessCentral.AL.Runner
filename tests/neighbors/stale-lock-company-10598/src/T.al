// A Modify through a buffer made stale by another variable's committed Modify, after a LockTable (al-runner issue 10598).
// Q1 and Q2 are the cells of corpus PR 2293, "REC Stale Lock Company"; Q3 to Q8 those of corpus PR 2313, "REC Stale Lock Company Beside".
// E_ tests: the shapes of corpus PR 2325, "REC FailEd Stale Lock Tests". Refused_ tests: shapes beside such a lock that no cell has.
// RefLock_ tests: a RecordRef lock beside a step no cell has. ThirdCompany_ tests: a lock in a third company, as on main.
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

table 53103 "SLC Rel"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; RowNo; Integer) { TableRelation = "SLC Row"; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

query 53104 "SLC Rows"
{
    elements
    {
        dataitem(Row; "SLC Row")
        {
            column(No; "No.") { }
        }
    }
}

codeunit 53101 "SLC Tests"
{
    Subtype = Test;

    // First: main refuses some of the others, and flags a test that runs after one.
    // The lock is in the company of the buffer: written.
    [Test]
    procedure E_BufferAndLockInOtherCompany()
    var
        Stale: Record "SLC Row";
        Writer: Record "SLC Row";
    begin
        Stale.ChangeCompany('SLC Other Co');
        Stale.DeleteAll();
        Stale."No." := 1;
        Stale.Insert(false);
        Writer.ChangeCompany('SLC Other Co');
        Writer.Get(1);
        Writer.Body := 'other';
        Writer.Modify(false);
        Commit();
        Writer.LockTable();
        Stale.Body := 'stale';
        Stale.Modify(false);
    end;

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
    procedure E_FindFirst()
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
    procedure E_Count()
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
    procedure E_GetOfAnotherTable()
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
    procedure E_DeleteTrue()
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
    procedure E_LockThroughRecordRef()
    var
        Stale: Record "SLC Row";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        RR.Open(Database::"SLC Row", false, 'SLC Other Co');
        RR.LockTable();
        ModifyRaises(Stale);
    end;

    // F1 as the cell names the other company, by a read of the Company table before the lock.
    [Test]
    procedure E_LockThroughRecordRefOfTheReadCompany()
    var
        Stale: Record "SLC Row";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        RR.Open(Database::"SLC Row", false, OtherCompany());
        RR.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_OtherTableLockedThroughRecordRef()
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

    [Test]
    procedure E_TwoCommits()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        Commit();
        LockInOther();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_ThreeCommits()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        Commit();
        Side."No." := 1;
        Side.Insert(false);
        Commit();
        LockInOther();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_GetOfNoRow()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        LockInOther();
        if Any.Get(9) then;
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_GetOfAnotherRow()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        LockInOther();
        Any.Get(2);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_IsEmpty()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        LockInOther();
        if Any.IsEmpty() then;
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_ModifyTrueAfterGet()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        LockInOther();
        Any.Get(1);
        asserterror Stale.Modify(true);
        RecordChanged();
    end;

    [Test]
    procedure E_DeleteAfterInsertOfOtherTable()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        LockInOther();
        Side."No." := 1;
        Side.Insert(false);
        asserterror Stale.Delete(false);
        RecordChanged();
    end;

    [Test]
    procedure E_DeleteTrueAfterLockOfOtherTable()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        LockInOther();
        Side.LockTable();
        asserterror Stale.Delete(true);
        RecordChanged();
    end;

    [Test]
    procedure E_LockAfterGet()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        Any.Get(1);
        LockInOther();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_LockAfterInsertOfOtherTable()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        Side."No." := 1;
        Side.Insert(false);
        LockInOther();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_LockThroughRecordRefAfterLockOfOtherTable()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        Side.LockTable();
        RR.Open(Database::"SLC Row", false, 'SLC Other Co');
        RR.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_InsertInOtherCompany()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        LockInOther();
        Any.ChangeCompany('SLC Other Co');
        Any."No." := 1;
        Any.Insert(false);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_BufferFromModify()
    var
        Stale: Record "SLC Row";
    begin
        InsertRows(Stale);
        Stale.Body := 'own';
        Stale.Modify(false);
        ModifyByOther();
        LockInOther();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_BufferFromGet()
    var
        Stale: Record "SLC Row";
    begin
        InsertRows(Stale);
        Stale.Get(1);
        ModifyByOther();
        LockInOther();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_BufferOfOtherCompany()
    var
        Stale: Record "SLC Row";
        Writer: Record "SLC Row";
        Own: Record "SLC Row";
    begin
        Stale.ChangeCompany('SLC Other Co');
        Stale.DeleteAll();
        Stale."No." := 1;
        Stale.Insert(false);
        Writer.ChangeCompany('SLC Other Co');
        Writer.Get(1);
        Writer.Body := 'other';
        Writer.Modify(false);
        Commit();
        Own.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure E_BothLocksThroughRecordRef()
    var
        Stale: Record "SLC Row";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        RR.Open(Database::"SLC Side");
        RR.LockTable();
        LockByRef();
        ModifyRaises(Stale);
    end;

    // Without a lock of the table in another company: main refuses it, here it counts as the lock of a Record.
    [Test]
    procedure Refused_OnlyAnotherTableLockedThroughRecordRef()
    var
        Stale: Record "SLC Row";
        RR: RecordRef;
    begin
        MakeStale(Stale);
        RR.Open(Database::"SLC Side");
        RR.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Refused_IsolationThenRecordRefLock()
    var
        Stale: Record "SLC Row";
    begin
        MakeStale(Stale);
        ReadLocking();
        LockByRef();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure Refused_RecordRefLockThenIsolation()
    var
        Stale: Record "SLC Row";
    begin
        MakeStale(Stale);
        LockByRef();
        ReadLocking();
        ModifyRaises(Stale);
    end;

    // The RecordRef lock in the other company beside a lock or a write of the table in the own company, and a buffer a find
    // loaded: no cell has them, and each reads as on main.
    [Test]
    procedure Same_RecordRefLockThenOwnLock()
    var
        Stale: Record "SLC Row";
        Own: Record "SLC Row";
    begin
        MakeStale(Stale);
        LockByRef();
        Own.LockTable();
        Stale.Body := 'stale';
        Stale.Modify(false);
    end;

    [Test]
    procedure Same_OwnLockThenRecordRefLock()
    var
        Stale: Record "SLC Row";
        Own: Record "SLC Row";
    begin
        MakeStale(Stale);
        Own.LockTable();
        LockByRef();
        Stale.Body := 'stale';
        Stale.Modify(false);
    end;

    [Test]
    procedure Same_RecordRefLockThenWriteOfAnotherRow()
    var
        Stale: Record "SLC Row";
        Second: Record "SLC Row";
    begin
        MakeStale(Stale);
        LockByRef();
        Second.Get(2);
        Second.Body := 'second';
        Second.Modify(false);
        Stale.Body := 'stale';
        Stale.Modify(false);
    end;

    [Test]
    procedure Same_BufferFromFindFirst()
    var
        Stale: Record "SLC Row";
    begin
        InsertRows(Stale);
        Stale.SetRange("No.", 1);
        Stale.FindFirst();
        ModifyByOther();
        LockInOther();
        Stale.Body := 'stale';
        Stale.Modify(false);
    end;

    // RefLock_ tests: the Record cells Q3 to Q8, K1, W1 and W-Delete with the lock through a RecordRef. No cell has these chains yet
    // (corpus PR 2335 comes next): main's refusal on both. The expected values are those of the Record cells.

    [Test]
    procedure RefLock_GetOfAnotherRow()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockByRef();
        Any.Get(2);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_FindFirst()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockByRef();
        Any.SetRange("No.", 1);
        Any.FindFirst();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_Count()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockByRef();
        N := Any.Count();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_InsertOfOtherTable()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockByRef();
        Side."No." := 1;
        Side.Insert(false);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_LockOfOtherTable()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockByRef();
        Side.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_AllSteps()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockByRef();
        Any.Get(1);
        Side."No." := 1;
        Side.Insert(false);
        Side.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_TwoCommits()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        Commit();
        LockByRef();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_ModifyTrue()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockByRef();
        asserterror Stale.Modify(true);
        RecordChanged();
    end;

    [Test]
    procedure RefLock_Delete()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
        Side: Record "SLC Side";
        N: Integer;
    begin
        MakeStale(Stale);
        LockByRef();
        asserterror Stale.Delete(false);
        RecordChanged();
    end;

    [Test]
    procedure RefLock_GetBySystemIdThroughRecordRef()
    var
        Stale: Record "SLC Row";
        Sys: RecordRef;
    begin
        MakeStale(Stale);
        LockByRef();
        Sys.Open(Database::"SLC Row");
        Sys.GetBySystemId(Stale.SystemId);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_GetBySystemIdThroughRecordRefBeforeTheLock()
    var
        Stale: Record "SLC Row";
        Sys: RecordRef;
    begin
        MakeStale(Stale);
        Sys.Open(Database::"SLC Row");
        Sys.GetBySystemId(Stale.SystemId);
        LockByRef();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_GetBySystemIdThroughRecord()
    var
        Stale: Record "SLC Row";
        Any: Record "SLC Row";
    begin
        MakeStale(Stale);
        LockByRef();
        Any.GetBySystemId(Stale.SystemId);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_GetThroughRecordRef()
    var
        Stale: Record "SLC Row";
        Sys: RecordRef;
    begin
        MakeStale(Stale);
        LockByRef();
        Sys.Open(Database::"SLC Row");
        Sys.Get(Stale.RecordId());
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_QueryRead()
    var
        Stale: Record "SLC Row";
        Rows: Query "SLC Rows";
    begin
        MakeStale(Stale);
        LockByRef();
        Rows.Open();
        while Rows.Read() do;
        Rows.Close();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_TableRelationCheck()
    var
        Stale: Record "SLC Row";
        Rel: Record "SLC Rel";
    begin
        MakeStale(Stale);
        LockByRef();
        Rel."No." := 1;
        Rel.Validate(RowNo, 1);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_CompanyReadAfterTheLock()
    var
        Stale: Record "SLC Row";
        Name: Text;
    begin
        MakeStale(Stale);
        LockByRef();
        Name := OtherCompany();
        ModifyRaises(Stale);
    end;

    // A load of a partial record's missing fields reads the row, by a field read or by LoadFields: after a partial Get before
    // the Commit (F1), or after the lock (F3). No cell has it (review of PR 10874, round 5, HIGH 1).
    [Test]
    procedure RefLock_FieldReadOfPartialRecord()
    var
        Stale: Record "SLC Row";
        Part: Record "SLC Row";
        Body: Text;
    begin
        InsertRows(Stale);
        Part.SetLoadFields("No.");
        Part.Get(1);
        ModifyByOther();
        LockByRef();
        Body := Part.Body;
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_LoadFieldsOfPartialRecord()
    var
        Stale: Record "SLC Row";
        Part: Record "SLC Row";
    begin
        InsertRows(Stale);
        Part.SetLoadFields("No.");
        Part.Get(1);
        ModifyByOther();
        LockByRef();
        Part.LoadFields(Body);
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_PartialGetThenFieldRead()
    var
        Stale: Record "SLC Row";
        Part: Record "SLC Row";
        Body: Text;
    begin
        MakeStale(Stale);
        LockByRef();
        Part.SetLoadFields("No.");
        Part.Get(1);
        Body := Part.Body;
        ModifyRaises(Stale);
    end;

    // A read of the Company table other than the cells' one filtered FindFirst before the lock (review of PR 10874, round 5,
    // HIGH 2).
    [Test]
    procedure RefLock_CompanyGetBeforeTheLock()
    var
        Stale: Record "SLC Row";
        Company: Record Company;
    begin
        MakeStale(Stale);
        Company.Get('SLC Other Co');
        LockByRef();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_CompanyCountBeforeTheLock()
    var
        Stale: Record "SLC Row";
        Company: Record Company;
        N: Integer;
    begin
        MakeStale(Stale);
        N := Company.Count();
        LockByRef();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_TwoCompanyReadsBeforeTheLock()
    var
        Stale: Record "SLC Row";
        Name: Text;
    begin
        MakeStale(Stale);
        Name := OtherCompany();
        Name := OtherCompany();
        LockByRef();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_UnfilteredCompanyReadBeforeTheLock()
    var
        Stale: Record "SLC Row";
        Company: Record Company;
    begin
        MakeStale(Stale);
        Company.FindFirst();
        LockByRef();
        ModifyRaises(Stale);
    end;

    // The cells read the Company table with a Record (`OtherCompany`). A RecordRef's FindFirst with the same filter, and a
    // Record's FindFirst with another filter, keep main's refusal (review of PR 10874, round 6, HIGH 1).
    [Test]
    procedure RefLock_RecordRefCompanyReadBeforeTheLock()
    var
        Stale: Record "SLC Row";
        CR: RecordRef;
    begin
        MakeStale(Stale);
        CR.Open(Database::Company);
        CR.Field(1).SetFilter('<>%1', CompanyName());
        CR.FindFirst();
        LockByRef();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure RefLock_CompanyReadByNameBeforeTheLock()
    var
        Stale: Record "SLC Row";
        Company: Record Company;
    begin
        MakeStale(Stale);
        Company.SetRange(Name, 'SLC Other Co');
        Company.FindFirst();
        LockByRef();
        ModifyRaises(Stale);
    end;

    // A buffer of the other company: its cell reads nothing before the RecordRef lock in the session's company.
    [Test]
    procedure RefLock_BufferOfOtherCompanyAfterCompanyRead()
    var
        Stale: Record "SLC Row";
        RR: RecordRef;
        Name: Text;
    begin
        MakeStaleInOther(Stale);
        Name := OtherCompany();
        RR.Open(Database::"SLC Row");
        RR.LockTable();
        ModifyRaises(Stale);
    end;

    [Test]
    procedure ThirdCompany_RecordRefLock()
    var
        Stale: Record "SLC Row";
        RR: RecordRef;
    begin
        MakeStaleInOther(Stale);
        RR.Open(Database::"SLC Row", false, 'SLC Third Co');
        RR.LockTable();
        ModifyRaises(Stale);
    end;

    // A buffer of the other company and a Record lock in a third one: contact, written, as on main. It runs after tests both
    // binaries refuse.
    [Test]
    procedure ThirdCompany_RecordLock()
    var
        Stale: Record "SLC Row";
        Third: Record "SLC Row";
    begin
        MakeStaleInOther(Stale);
        Third.ChangeCompany('SLC Third Co');
        Third.LockTable();
        Stale.Body := 'stale';
        Stale.Modify(false);
    end;

    // The first company that is not the session's, as the cells find it (FailedInsertEdgeShapes.al:3211-3218).
    local procedure OtherCompany(): Text[30]
    var
        Company: Record Company;
    begin
        Company.SetFilter(Name, '<>%1', CompanyName());
        Company.FindFirst();
        exit(Company.Name);
    end;

    // Row 1 in the other company from the variable's own Insert, modified there by another variable, and a Commit.
    local procedure MakeStaleInOther(var Stale: Record "SLC Row")
    var
        Writer: Record "SLC Row";
    begin
        Stale.ChangeCompany('SLC Other Co');
        Stale.DeleteAll();
        Stale."No." := 1;
        Stale.Insert(false);
        Writer.ChangeCompany('SLC Other Co');
        Writer.Get(1);
        Writer.Body := 'other';
        Writer.Modify(false);
        Commit();
    end;

    local procedure ReadLocking()
    var
        Any: Record "SLC Row";
    begin
        Any.ReadIsolation := IsolationLevel::UpdLock;
        Any.FindFirst();
    end;

    local procedure LockByRef()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"SLC Row", false, 'SLC Other Co');
        RR.LockTable();
    end;

    local procedure LockInOther()
    var
        InOther: Record "SLC Row";
    begin
        InOther.ChangeCompany('SLC Other Co');
        InOther.LockTable();
    end;

    local procedure MakeStale(var Stale: Record "SLC Row")
    begin
        InsertRows(Stale);
        ModifyByOther();
    end;

    // Row 2, then row 1 by the variable itself.
    local procedure InsertRows(var Stale: Record "SLC Row")
    var
        InOther: Record "SLC Row";
        Second: Record "SLC Row";
        Side: Record "SLC Side";
    begin
        InOther.ChangeCompany('SLC Other Co');
        InOther.DeleteAll();
        Stale.DeleteAll();
        Side.DeleteAll();
        Second."No." := 2;
        Second.Insert(false);
        Stale."No." := 1;
        Stale.Body := 'start';
        Stale.Insert(false);
    end;

    local procedure ModifyByOther()
    var
        Writer: Record "SLC Row";
    begin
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
