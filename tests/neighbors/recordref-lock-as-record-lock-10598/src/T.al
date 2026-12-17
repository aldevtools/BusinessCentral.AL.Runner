// A write through a buffer made old by another variable's committed Modify, after a RecordRef.LockTable (al-runner issue 10598).
// S5 and S7 are cells of corpus PR 2315, the others those of corpus PR 2335, "REC RefLm Tests". Refused_ tests: shapes without a cell,
// refused as on main.
table 53100 "RLR Row"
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

table 53102 "RLR Side"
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

table 53103 "RLR Trig"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Body; Text[30]) { }
        field(3; Runs; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnModify()
    begin
        Rec.Runs += 1;
    end;
}

codeunit 53101 "RLR Tests"
{
    Subtype = Test;

    // These five come first: main answers them as the head does, and a test after one that main refuses is flagged there.
    [Test]
    procedure ThenCommit()
    begin
        Check('insert', 'lockref commit', 'modify', 'raised');
    end;

    [Test]
    procedure GetBuffer()
    begin
        Check('get', 'lockref', 'modify', 'raised');
    end;

    [Test]
    procedure OtherTableRecord_ThenThisRecordRef()
    begin
        Check('insert', 'lockside lockref', 'modify', 'written');
    end;

    [Test]
    procedure ThisRecord_ThenOtherTableRecordRef()
    begin
        Check('insert', 'lock lockrefside', 'modify', 'written');
    end;

    [Test]
    procedure OtherCompanyBuffer_LockInSessionCompany()
    begin
        CheckOtherCompany(false);
    end;

    [Test]
    procedure S5_ModifyFalse()
    begin
        Check('insert', 'lockref', 'modify', 'written');
    end;

    [Test]
    procedure S7_AfterInsertOfOtherTable()
    begin
        Check('insert', 'side lockref', 'modify', 'written');
    end;

    [Test]
    procedure ModifyTrue()
    begin
        Check('insert', 'lockref', 'modifytrue', 'written');
    end;

    [Test]
    procedure Delete()
    begin
        Check('insert', 'lockref', 'delete', 'written');
    end;

    [Test]
    procedure TwoCommits()
    begin
        Check('insert2', 'lockref', 'modify', 'written');
    end;

    [Test]
    procedure OtherTable()
    begin
        Check('insert', 'lockrefside', 'modify', 'raised');
    end;

    [Test]
    procedure OtherTable_ThenThis()
    begin
        Check('insert', 'lockrefside lockref', 'modify', 'written');
    end;

    [Test]
    procedure OtherTableRecordRef_ThenThisRecord()
    begin
        Check('insert', 'lockrefside lock', 'modify', 'written');
    end;

    [Test]
    procedure OwnModifyBuffer()
    begin
        Check('ownmodify', 'lockref', 'modify', 'written');
    end;

    [Test]
    procedure GetInTransactionBuffer()
    begin
        Check('getown', 'lockref', 'modify', 'written');
    end;

    [Test]
    procedure DeleteTrue()
    begin
        Check('insert', 'lockref', 'deletetrue', 'written');
    end;

    [Test]
    procedure ThenGet()
    begin
        Check('insert', 'lockref get', 'modify', 'written');
    end;

    [Test]
    procedure GetTableLock()
    begin
        Check('insert', 'locktableref', 'modify', 'written');
    end;

    [Test]
    procedure ThenFindFirst()
    begin
        Check('insert', 'lockref find', 'modify', 'written');
    end;

    [Test]
    procedure OtherTable_ThenGet()
    begin
        Check('insert', 'lockrefside get', 'modify', 'raised');
    end;

    [Test]
    procedure ThisRecordRef_ThenOtherTableRecord()
    begin
        Check('insert', 'lockref lockside', 'modify', 'written');
    end;

    [Test]
    procedure ThisRecordRef_ThenOtherTableRecordRef()
    begin
        Check('insert', 'lockref lockrefside', 'modify', 'written');
    end;

    [Test]
    procedure ThenCount()
    begin
        Check('insert', 'lockref count', 'modify', 'written');
    end;

    [Test]
    procedure ThenFindSet()
    begin
        Check('insert', 'lockref findset', 'modify', 'written');
    end;

    [Test]
    procedure ThenModifyOtherRow()
    begin
        Check('insert', 'lockref modother', 'modify', 'written');
    end;

    [Test]
    procedure OtherTable_ThenModifyOtherRow()
    begin
        Check('insert', 'lockrefside modother', 'modify', 'written');
    end;

    [Test]
    procedure OtherTable_ThenModifyTheRow()
    begin
        Check('insert', 'lockrefside modrow', 'modify', 'written');
    end;

    [Test]
    procedure OtherTable_ThenInsertOfOtherTable()
    begin
        Check('insert', 'lockrefside side', 'modify', 'raised');
    end;

    [Test]
    procedure Trigger_ModifyTrue()
    begin
        CheckTrigger('lockref', false);
    end;

    [Test]
    procedure Trigger_ModifyTrue_OtherTable()
    begin
        CheckTrigger('lockrefside', true);
    end;

    // The buffer is of the other company: a lock there is contact, one in the company of the session is not.
    [Test]
    procedure OtherCompanyBuffer_LockInBufferCompany()
    begin
        CheckOtherCompany(true);
    end;

    [Test]
    procedure Refused_IsolationThenLock()
    begin
        Check('insert', 'isolation lockref', 'modify', 'written');
    end;

    [Test]
    procedure Refused_LockThenIsolation()
    begin
        Check('insert', 'lockref isolation', 'modify', 'written');
    end;

    // Unmeasured_ tests: a RecordRef that holds a current row when it locks; no cell reads a row before the lock (review round 3,
    // MED 1). The expected value is BC's for a lock without the read; main's refusal on both.
    [Test]
    procedure Unmeasured_GetThenLock()
    begin
        Check('insert', 'getreflock', 'modify', 'written');
    end;

    [Test]
    procedure Unmeasured_FindFirstThenLock()
    begin
        Check('insert', 'findreflock', 'modify', 'written');
    end;

    local procedure Check(Buffer: Text; Steps: Text; Write: Text; Expected: Text)
    var
        Row: Record "RLR Row";
        Stored: Record "RLR Row";
        Step: Text;
        Got: Text;
    begin
        MakeOld(Row, Buffer);
        foreach Step in Steps.Split(' ') do
            RunStep(Step);
        Row.Body := 'old buffer';
        if Expected = 'raised' then begin
            asserterror RunWrite(Row, Write);
            if GetLastErrorCode() <> 'DB:RecordChanged' then
                Error('code %1', GetLastErrorCode());
            exit;
        end;
        RunWrite(Row, Write);
        if Stored.Get(1) then
            Got := Stored.Body
        else
            Got := 'no row';
        if Write.StartsWith('delete') then
            Expected := 'no row'
        else
            Expected := 'old buffer';
        if Got <> Expected then
            Error('stored %1', Got);
    end;

    local procedure CheckTrigger(Lock: Text; Raises: Boolean)
    var
        Row: Record "RLR Trig";
        Other: Record "RLR Trig";
        Ref: RecordRef;
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert(false);
        Other.Get(1);
        Other.Body := 'other';
        Other.Modify(false);
        Commit();
        if Lock = 'lockref' then begin
            Ref.Open(Database::"RLR Trig");
            Ref.LockTable();
        end else
            RunStep(Lock);
        Row.Body := 'old buffer';
        if Raises then begin
            asserterror Row.Modify(true);
            if GetLastErrorCode() <> 'DB:RecordChanged' then
                Error('code %1', GetLastErrorCode());
        end else
            Row.Modify(true);
        if Row.Runs <> 1 then
            Error('trigger runs %1', Row.Runs);
    end;

    local procedure CheckOtherCompany(LockInBufferCompany: Boolean)
    var
        Row: Record "RLR Row";
        Other: Record "RLR Row";
        Ref: RecordRef;
    begin
        Row.ChangeCompany('RLR Other Co');
        Other.ChangeCompany('RLR Other Co');
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert(false);
        Other.Get(1);
        Other.Body := 'other';
        Other.Modify(false);
        Commit();
        if LockInBufferCompany then
            Ref.Open(Database::"RLR Row", false, 'RLR Other Co')
        else
            Ref.Open(Database::"RLR Row");
        Ref.LockTable();
        Row.Body := 'old buffer';
        if LockInBufferCompany then begin
            Row.Modify(false);
            exit;
        end;
        asserterror Row.Modify(false);
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('code %1', GetLastErrorCode());
    end;

    local procedure MakeOld(var Row: Record "RLR Row"; Buffer: Text)
    var
        Side: Record "RLR Side";
        Other: Record "RLR Row";
    begin
        Side.DeleteAll();
        Other.DeleteAll();
        Other."No." := 2;
        Other.Insert(false);
        Commit();
        if Buffer = 'get' then begin
            Other."No." := 1;
            Other.Insert(false);
            Commit();
            Row.Get(1);
        end else begin
            Row."No." := 1;
            Row.Insert(false);
        end;
        case Buffer of
            'insert2':
                Commit();
            'ownmodify':
                begin
                    Row.Body := 'own';
                    Row.Modify(false);
                end;
            'getown':
                Row.Get(1);
        end;
        Other.Get(1);
        Other.Body := 'other';
        Other.Modify(false);
        Commit();
    end;

    local procedure RunStep(Step: Text)
    var
        Any: Record "RLR Row";
        Side: Record "RLR Side";
        Ref: RecordRef;
    begin
        case Step of
            'lock':
                Any.LockTable();
            'lockside':
                Side.LockTable();
            'lockref':
                begin
                    Ref.Open(Database::"RLR Row");
                    Ref.LockTable();
                end;
            'lockrefside':
                begin
                    Ref.Open(Database::"RLR Side");
                    Ref.LockTable();
                end;
            'getreflock':
                begin
                    Ref.Open(Database::"RLR Row");
                    Any.Get(1);
                    Ref.Get(Any.RecordId());
                    Ref.LockTable();
                end;
            'findreflock':
                begin
                    Ref.Open(Database::"RLR Row");
                    Ref.FindFirst();
                    Ref.LockTable();
                end;
            'locktableref':
                begin
                    Ref.GetTable(Any);
                    Ref.LockTable();
                end;
            'side':
                begin
                    Side."No." := 1;
                    Side.Insert(false);
                end;
            'get':
                Any.Get(1);
            'find':
                Any.FindFirst();
            'count':
                if Any.Count() = 0 then
                    Error('no rows');
            'findset':
                if Any.FindSet() then
                    repeat
                    until Any.Next() = 0;
            'modother':
                begin
                    Any.Get(2);
                    Any.Body := 'changed';
                    Any.Modify(false);
                end;
            'modrow':
                begin
                    Any.Get(1);
                    Any.Body := 'changed';
                    Any.Modify(false);
                end;
            'isolation':
                begin
                    Any.ReadIsolation := IsolationLevel::UpdLock;
                    Any.FindFirst();
                end;
            'commit':
                Commit();
            else
                Error('unknown step %1', Step);
        end;
    end;

    local procedure RunWrite(var Row: Record "RLR Row"; Write: Text)
    begin
        case Write of
            'modify':
                Row.Modify(false);
            'modifytrue':
                Row.Modify(true);
            'delete':
                Row.Delete(false);
            'deletetrue':
                Row.Delete(true);
        end;
    end;
}
