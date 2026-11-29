// The shapes next to record/crud/RecordPathsUnpinned.al:378-431 (a guarded Insert that fails on an existing key leaves the
// SystemId null: a temporary record whose table two variables share, Insert() and Insert(false, true); a database record,
// Insert(false, true)). Every test ends with Error(<what it saw>), so a different answer shows as a different failure message.

table 98803 "FIS Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
    trigger OnInsert()
    begin
        Name := 'trigger';
    end;
}

codeunit 98801 "FIS Tests"
{
    Subtype = Test;

    local procedure Kind(Value: Guid; Assigned: Guid): Text
    begin
        if IsNullGuid(Value) then
            exit('null');
        if Value = Assigned then
            exit('assigned');
        exit('other');
    end;

    [Test]
    procedure PinShape_TempShared_Insert()
    var
        TempRow: Record "FIS Row" temporary;
        TempSecond: Record "FIS Row" temporary;
        Assigned: Guid;
        Ok: Boolean;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        Assigned := CreateGuid();
        TempSecond.SystemId := Assigned;
        Ok := TempSecond.Insert();
        Error('%1 %2', Ok, Kind(TempSecond.SystemId, Assigned));
    end;

    [Test]
    procedure TempUnshared_SameVariableInserted()
    var
        TempRow: Record "FIS Row" temporary;
        Assigned: Guid;
        Ok: Boolean;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempRow.Init();
        TempRow."No." := 'T1';
        Assigned := CreateGuid();
        TempRow.SystemId := Assigned;
        Ok := TempRow.Insert();
        Error('%1 %2', Ok, Kind(TempRow.SystemId, Assigned));
    end;

    [Test]
    procedure TempSharedByThree_Insert()
    var
        TempRow: Record "FIS Row" temporary;
        TempSecond: Record "FIS Row" temporary;
        TempThird: Record "FIS Row" temporary;
        Assigned: Guid;
        Ok: Boolean;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempThird.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        Assigned := CreateGuid();
        TempSecond.SystemId := Assigned;
        Ok := TempSecond.Insert();
        Error('%1 %2', Ok, Kind(TempSecond.SystemId, Assigned));
    end;

    [Test]
    procedure TempShared_InsertTrue()
    var
        TempRow: Record "FIS Row" temporary;
        TempSecond: Record "FIS Row" temporary;
        Assigned: Guid;
        Ok: Boolean;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        Assigned := CreateGuid();
        TempSecond.SystemId := Assigned;
        Ok := TempSecond.Insert(true);
        Error('%1 %2', Ok, Kind(TempSecond.SystemId, Assigned));
    end;

    [Test]
    procedure TempShared_InsertTrueWithSystemId()
    var
        TempRow: Record "FIS Row" temporary;
        TempSecond: Record "FIS Row" temporary;
        Assigned: Guid;
        Ok: Boolean;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        Assigned := CreateGuid();
        TempSecond.SystemId := Assigned;
        Ok := TempSecond.Insert(true, true);
        Error('%1 %2', Ok, Kind(TempSecond.SystemId, Assigned));
    end;

    [Test]
    procedure PinShape_Database_InsertWithSystemId()
    var
        Row: Record "FIS Row";
        Second: Record "FIS Row";
        Assigned: Guid;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Insert();
        Second.Init();
        Second."No." := 'R1';
        Assigned := CreateGuid();
        Second.SystemId := Assigned;
        Ok := Second.Insert(false, true);
        Error('%1 %2', Ok, Kind(Second.SystemId, Assigned));
    end;

    [Test]
    procedure Database_InsertTrueWithSystemId()
    var
        Row: Record "FIS Row";
        Second: Record "FIS Row";
        Assigned: Guid;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Insert();
        Second.Init();
        Second."No." := 'R1';
        Assigned := CreateGuid();
        Second.SystemId := Assigned;
        Ok := Second.Insert(true, true);
        Error('%1 %2', Ok, Kind(Second.SystemId, Assigned));
    end;

    [Test]
    procedure TempShared_InsertStatement()
    var
        TempRow: Record "FIS Row" temporary;
        TempSecond: Record "FIS Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.Insert();
        Error('no error');
    end;
}
