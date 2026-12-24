// Neighbor rows of an Insert that stores no row while its variable holds the row of an earlier Insert: the variable no longer
// holds that row, so a later Modify never raises the SystemId error and gives main's answer (al-vm `op_inner.rs`, the Insert
// arm). Pinned for the queued duplicate (corpus errors/error-texts/ErTRollback.al:175-190 AsserterrorOnPlainRecordOps); the
// others are not measured and keep main's answer.
table 50151 "XFI Plain"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30]) { }
        field(3; D; Date) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    trigger OnInsert()
    begin
        if Val = 'RAISE' then
            Error('raised in OnInsert');
    end;
}

table 50152 "XFI Blob"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30]) { }
        field(3; D; Date) { }
        field(4; U; Code[20]) { }
        field(5; B; Blob) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
        key(UQ; U) { Unique = true; }
    }

    trigger OnInsert()
    begin
        if Val = 'RAISE' then
            Error('raised in OnInsert');
    end;
}

codeunit 50153 "XFI Tests"
{
    Subtype = Test;

    var
        Seen: Integer;

    [Test]
    procedure QueuedDup_FreeKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.Insert();
        asserterror Seen := Row.Count();
        Row.K := 'ZZ';
        asserterror Row.Modify();
        Expect('does not exist');
    end;

    [Test]
    procedure QueuedDup_OwnKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.Insert();
        asserterror Seen := Row.Count();
        Row.K := 'A';
        Row.Val := 'done';
        Row.Modify();
        Row.Get('A');
        if Row.Val <> 'done' then
            Error('not written: %1', Row.Val);
    end;

    [Test]
    procedure QueuedDupTrue_FreeKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.Insert(true);
        asserterror Seen := Row.Count();
        Row.K := 'ZZ';
        asserterror Row.Modify();
        Expect('does not exist');
    end;

    [Test]
    procedure QueuedDupTrue_OwnKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.Insert(true);
        asserterror Seen := Row.Count();
        Row.K := 'A';
        Row.Val := 'done';
        Row.Modify();
        Row.Get('A');
        if Row.Val <> 'done' then
            Error('not written: %1', Row.Val);
    end;

    [Test]
    procedure QueuedRange_FreeKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.K := 'B';
        Row.D := 17530615D;
        Row.Insert();
        asserterror Seen := Row.Count();
        Row.D := 0D;
        Row.K := 'ZZ';
        asserterror Row.Modify();
        Expect('does not exist');
    end;

    [Test]
    procedure QueuedRange_OwnKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.K := 'B';
        Row.D := 17530615D;
        Row.Insert();
        asserterror Seen := Row.Count();
        Row.D := 0D;
        Row.K := 'A';
        Row.Val := 'done';
        Row.Modify();
        Row.Get('A');
        if Row.Val <> 'done' then
            Error('not written: %1', Row.Val);
    end;

    [Test]
    procedure RaisedDup_FreeKey()
    var
        Row: Record "XFI Blob";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        asserterror Row.Insert();
        Row.K := 'ZZ';
        Row.U := 'FREE';
        asserterror Row.Modify();
        Expect('does not exist');
    end;

    [Test]
    procedure RaisedDup_OwnKey()
    var
        Row: Record "XFI Blob";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        asserterror Row.Insert();
        Row.K := 'A';
        Row.Val := 'done';
        Row.Modify();
        Row.Get('A');
        if Row.Val <> 'done' then
            Error('not written: %1', Row.Val);
    end;

    [Test]
    procedure RaisedUnique_FreeKey()
    var
        Row: Record "XFI Blob";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.K := 'B';
        asserterror Row.Insert();
        Row.K := 'ZZ';
        Row.U := 'FREE';
        asserterror Row.Modify();
        Expect('does not exist');
    end;

    [Test]
    procedure RaisedUnique_OwnKey()
    var
        Row: Record "XFI Blob";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.K := 'B';
        asserterror Row.Insert();
        Row.K := 'A';
        Row.Val := 'done';
        Row.Modify();
        Row.Get('A');
        if Row.Val <> 'done' then
            Error('not written: %1', Row.Val);
    end;

    [Test]
    procedure GuardedUnique_FreeKey()
    var
        Row: Record "XFI Blob";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.K := 'B';
        if Row.Insert() then;
        Row.K := 'ZZ';
        Row.U := 'FREE';
        asserterror Row.Modify();
        Expect('does not exist');
    end;

    [Test]
    procedure GuardedUnique_OwnKey()
    var
        Row: Record "XFI Blob";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.K := 'B';
        if Row.Insert() then;
        Row.K := 'A';
        Row.Val := 'done';
        Row.Modify();
        Row.Get('A');
        if Row.Val <> 'done' then
            Error('not written: %1', Row.Val);
    end;

    [Test]
    procedure GuardedKeepNoId_FreeKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Clear(Row.SystemId);
        if Row.Insert(false, true) then;
        Row.K := 'ZZ';
        asserterror Row.Modify();
        Expect('does not exist');
    end;

    [Test]
    procedure GuardedKeepNoId_OwnKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Clear(Row.SystemId);
        if Row.Insert(false, true) then;
        Row.K := 'A';
        Row.Val := 'done';
        Row.Modify();
        Row.Get('A');
        if Row.Val <> 'done' then
            Error('not written: %1', Row.Val);
    end;

    [Test]
    procedure TakenId_FreeKey()
    var
        Row: Record "XFI Plain";
        Other: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Other.K := 'O';
        Other.Insert();
        Commit();
        Row.K := 'B';
        Row.SystemId := Other.SystemId;
        asserterror Row.Insert(false, true);
        Row.K := 'ZZ';
        asserterror Row.Modify();
        Expect('does not exist');
    end;

    [Test]
    procedure TakenId_OwnKey()
    var
        Row: Record "XFI Plain";
        Other: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Other.K := 'O';
        Other.Insert();
        Commit();
        Row.K := 'B';
        Row.SystemId := Other.SystemId;
        asserterror Row.Insert(false, true);
        Row.K := 'A';
        Row.Val := 'done';
        Row.Modify();
        Row.Get('A');
        if Row.Val <> 'done' then
            Error('not written: %1', Row.Val);
    end;

    [Test]
    procedure TriggerRaises_FreeKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.K := 'B';
        Row.Val := 'RAISE';
        asserterror Row.Insert(true);
        Row.Val := 'x';
        Row.K := 'ZZ';
        asserterror Row.Modify();
        Expect('does not exist');
    end;

    [Test]
    procedure TriggerRaises_OwnKey()
    var
        Row: Record "XFI Plain";
    begin
        Row.DeleteAll();
        Row.K := 'A';
        Row.Insert();
        Commit();
        Row.K := 'B';
        Row.Val := 'RAISE';
        asserterror Row.Insert(true);
        Row.Val := 'x';
        Row.K := 'A';
        Row.Val := 'done';
        Row.Modify();
        Row.Get('A');
        if Row.Val <> 'done' then
            Error('not written: %1', Row.Val);
    end;

    local procedure Expect(Part: Text)
    begin
        if not GetLastErrorText().Contains(Part) then
            Error('want %1, got %2', Part, GetLastErrorText());
    end;
}
