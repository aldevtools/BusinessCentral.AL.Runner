table 60300 "NF Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 60301 "NF Other"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 60300 "NF Lib"
{
    // A buffer made stale before the Commit, then the steps of `Shape`, a Get of the other table under UpdLock, and the write.
    procedure StaleWrite(Shape: Text)
    var
        Buffer: Record "NF Row";
        Second: Record "NF Row";
        Other: Record "NF Other";
        Taken: Record "NF Other";
        TempRow: Record "NF Row" temporary;
        Ref: RecordRef;
    begin
        Buffer."Entry No." := 6;
        Buffer.Insert();
        Second."Entry No." := 8;
        Second.Insert();
        Other."Entry No." := 1;
        Other.Insert();
        Commit();
        Second.Get(6);
        Second.Note := 'other';
        Second.Modify();
        Commit();
        case Shape of
            'plain other':
                Other.FindSet(true);
            'plain own':
                Second.FindSet(true);
            'plain wait':
                Second.FindSet(true, true);
            'plain own no key':
                Second.FindSet(true, false);
            'plain other no key':
                Other.FindSet(true, false);
            'temporary':
                begin
                    TempRow.Insert();
                    TempRow.FindSet(true);
                end;
            'recordref':
                begin
                    Ref.Open(Database::"NF Other");
                    Ref.FindSet(true);
                end;
            'marked only':
                begin
                    Other.Get(1);
                    Other.Mark(true);
                    Other.MarkedOnly(true);
                    Other.FindSet(true);
                end;
            'read committed':
                begin
                    Other.ReadIsolation := IsolationLevel::ReadCommitted;
                    Other.FindSet(true);
                end;
            'updlock findset true':
                begin
                    Other.ReadIsolation := IsolationLevel::UpdLock;
                    Other.FindSet(true);
                end;
            'updlock findset':
                begin
                    Other.ReadIsolation := IsolationLevel::UpdLock;
                    Other.FindSet();
                end;
            'updlock findset wait':
                begin
                    Other.ReadIsolation := IsolationLevel::UpdLock;
                    Other.FindSet(true, true);
                end;
            'updlock dash':
                begin
                    Other.ReadIsolation := IsolationLevel::UpdLock;
                    Other.Find('-');
                end;
            'updlock dash own':
                begin
                    Second.ReadIsolation := IsolationLevel::UpdLock;
                    Second.SetRange("Entry No.", 8);
                    Second.Find('-');
                end;
            'updlock dash own row':
                begin
                    Second.ReadIsolation := IsolationLevel::UpdLock;
                    Second.SetRange("Entry No.", 6);
                    Second.Find('-');
                end;
            'repeatable dash':
                begin
                    Other.ReadIsolation := IsolationLevel::RepeatableRead;
                    Other.Find('-');
                end;
        end;
        Taken.ReadIsolation := IsolationLevel::UpdLock;
        Taken.Get(1);
        Buffer.Note := 'mine';
        asserterror Buffer.Modify();
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('expected DB:RecordChanged, got %1', GetLastErrorText());
    end;
}

codeunit 60301 "NF Plain Other"
{
    Subtype = Test;
    [Test]
    procedure PlainOther()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('plain other');
    end;
}

codeunit 60302 "NF Plain Own"
{
    Subtype = Test;
    [Test]
    procedure PlainOwn()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('plain own');
    end;
}

codeunit 60303 "NF Plain Wait"
{
    Subtype = Test;
    [Test]
    procedure PlainWait()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('plain wait');
    end;
}

codeunit 60304 "NF Temporary"
{
    Subtype = Test;
    [Test]
    procedure TemporaryRecord()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('temporary');
    end;
}

codeunit 60305 "NF RecordRef"
{
    Subtype = Test;
    [Test]
    procedure ThroughRecordRef()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('recordref');
    end;
}

codeunit 60306 "NF Marked Only"
{
    Subtype = Test;
    [Test]
    procedure MarkedOnlyRecord()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('marked only');
    end;
}

codeunit 60307 "NF Read Committed"
{
    Subtype = Test;
    [Test]
    procedure ReadCommittedAssigned()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('read committed');
    end;
}

codeunit 60309 "NF UpdLock FindSet True"
{
    Subtype = Test;
    [Test]
    procedure UpdLockFindSetTrue()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('updlock findset true');
    end;
}

codeunit 60310 "NF UpdLock FindSet"
{
    Subtype = Test;
    [Test]
    procedure UpdLockFindSet()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('updlock findset');
    end;
}

codeunit 60311 "NF UpdLock FindSet Wait"
{
    Subtype = Test;
    [Test]
    procedure UpdLockFindSetWait()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('updlock findset wait');
    end;
}

codeunit 60312 "NF UpdLock Dash"
{
    Subtype = Test;
    [Test]
    procedure UpdLockFindDash()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('updlock dash');
    end;
}

codeunit 60313 "NF UpdLock Dash Own"
{
    Subtype = Test;
    [Test]
    procedure UpdLockFindDashOwn()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('updlock dash own');
    end;
}

codeunit 60314 "NF UpdLock Dash Own Row"
{
    Subtype = Test;
    [Test]
    procedure UpdLockFindDashOwnRow()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('updlock dash own row');
    end;
}

codeunit 60315 "NF Repeatable Dash"
{
    Subtype = Test;
    [Test]
    procedure RepeatableReadFindDash()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('repeatable dash');
    end;
}

codeunit 60316 "NF Plain Own No Key"
{
    Subtype = Test;
    [Test]
    procedure PlainOwnNoKey()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('plain own no key');
    end;
}

codeunit 60317 "NF Plain Other No Key"
{
    Subtype = Test;
    [Test]
    procedure PlainOtherNoKey()
    var
        Lib: Codeunit "NF Lib";
    begin
        Lib.StaleWrite('plain other no key');
    end;
}
