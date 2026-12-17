// The steps through a RecordRef before FieldRef.Value := X or FieldRef.Value(X) with X an Integer on a Date field of the primary key
// (al-runner issue 9264). Measured_: the cells of corpus PR 2276 (at 71073498), FvcIntegerIntoPkDateKeyRouteWrites.al:4026-6309, on
// the Date field alone in the primary key of a table with no other key. Steps_: steps no cell has, on a measured key layout. Asked_: the
// cells of corpus PR 2321, FvcIntegerIntoPkDateSteps.al, the steps the third review of al-runner pull request 10784 names. Main
// refuses all of them from BC 28; head serves them, because the steps are no fact of the rule.
table 50413 "FND InitValue Row"
{
    fields
    {
        field(1; Id; Integer) { InitValue = 9; }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; }
    }
}

// The Id from an OnInit of the table, or of its table extension (al-runner pull request 10784, review round 5): refused as an InitValue.
table 50417 "FND OnInit Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; }
    }

    trigger OnInit()
    begin
        Id := 9;
    end;
}

table 50418 "FND Ext Init Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; }
    }
}

tableextension 50418 "FND Ext Init Row Ext" extends "FND Ext Init Row"
{
    trigger OnInit()
    begin
        Rec.Id := 9;
    end;
}

table 50414 "FND Second Date Row"
{
    fields
    {
        field(1; Flag; Boolean) { }
        field(2; D2; Date) { }
        field(3; Id; Integer) { }
        field(4; OtherDate; Date) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; }
    }
}

codeunit 50388 "FND Ref Steps"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";
        Steps: Codeunit "FND Ref Steps Lib";

    [Test]
    procedure Measured_FieldIndex_Opened()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Date Key Row");
        FR := RR.FieldIndex(1);
        Steps.Write(FR, 1, '');
    end;

    [Test]
    procedure Measured_FieldIndex_FindFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND Date Key Row";
    begin
        Row.D := 20260216D;
        Row.N := 2;
        Row.Insert();
        RR.Open(Database::"FND Date Key Row");
        RR.Field(2).SetRange(2);
        RR.FindFirst();
        FR := RR.FieldIndex(1);
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Measured_SecondWrite_FindFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        Steps.InsertRows();
        RR.Open(Database::"FND Stored Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-02-16');
        Steps.Write(FR, 31, '2026-02-16');
    end;

    [Test]
    procedure Measured_EarlyFieldRef_FindFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        Steps.InsertRows();
        RR.Open(Database::"FND Stored Row");
        FR := RR.Field(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Measured_EarlyFieldRef_FindSetNext()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        Steps.InsertRows();
        RR.Open(Database::"FND Stored Row");
        FR := RR.Field(2);
        RR.FindSet();
        RR.Next();
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Steps_NextZero()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        Steps.InsertRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindSet();
        RR.Next(0);
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-01-15');
    end;

    [Test]
    procedure Steps_NextTwo()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        Steps.InsertRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindSet();
        RR.Next(2);
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-03-17');
    end;

    [Test]
    procedure Steps_NextAtTheEnd()
    var
        Row: Record "FND Stored Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.DeleteAll();
        Steps.InsertRow(1, 20260115D, 20);
        RR.Open(Database::"FND Stored Row");
        RR.FindSet();
        if RR.Next() <> 0 then
            Error('Next found a second row');
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-01-15');
    end;

    [Test]
    procedure Steps_FindSetForUpdate()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        Steps.InsertRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindSet(true);
        RR.Next();
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Steps_FieldWrittenAfterGetTable()
    var
        Row: Record "FND Stored Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Steps.InsertRows();
        Row.Get(20260216D);
        RR.GetTable(Row);
        RR.Field(3).Value := 7;
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Steps_OtherIntegerWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Stored Row");
        RR.Init();
        RR.Field(3).Value := 9;
        FR := RR.Field(2);
        Steps.Write(FR, 1, '');
    end;

    [Test]
    procedure Steps_FieldIndex_KeyCurrent()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertStateRow();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.FieldIndex(2);
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Steps_EarlyFieldRef_KeyCurrent()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertStateRow();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        FR := RR.Field(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Steps_EarlyKeyRef_FindFirst()
    var
        RR: RecordRef;
        KR: KeyRef;
        FR: FieldRef;
    begin
        Steps.InsertRows();
        RR.Open(Database::"FND Stored Row");
        KR := RR.KeyIndex(1);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := KR.FieldIndex(1);
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Asked_IdBeforeInit()
    var
        RR: RecordRef;
        FR: FieldRef;
        CurrentKey: Integer;
    begin
        for CurrentKey := 1 to 3 do begin
            RR.Open(Database::"FND State Row");
            RR.CurrentKeyIndex(CurrentKey);
            RR.Field(1).Value := 9;
            RR.Init();
            FR := RR.Field(2);
            Steps.Write(FR, 1, '');
            RR.Close();
        end;
    end;

    [Test]
    procedure Asked_FieldIndexOfOther()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
    begin
        RR.Open(Database::"FND Second Date Row");
        Other := RR.FieldIndex(4);
        FR := RR.Field(2);
        Steps.Write(FR, 1, '');
    end;

    [Test]
    procedure Asked_RefAfterSetRange()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertSecondRows();
        RR.Open(Database::"FND Second Date Row");
        RR.Field(3).SetRange(2);
        FR := RR.Field(2);
        RR.FindFirst();
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Asked_RefTakenAgain()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
    begin
        InsertSecondRows();
        RR.Open(Database::"FND Second Date Row");
        Other := RR.Field(2);
        RR.Field(3).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Asked_FailedWriteToOther()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
    begin
        InsertSecondRows();
        RR.Open(Database::"FND Second Date Row");
        RR.Field(3).SetRange(2);
        RR.FindFirst();
        Other := RR.Field(4);
        Steps.Write(Other, 1, '2026-04-01');
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Asked_RecordIdThenVariant()
    var
        Row: Record "FND Second Date Row";
        Source: RecordRef;
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        InsertSecondRows();
        Row.Get(20260216D);
        Source.Open(Database::"FND Second Date Row");
        Source.Get(Row.RecordId());
        V := Source;
        RR.GetTable(V);
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Asked_RecordThenVariant()
    var
        Row: Record "FND Second Date Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        InsertSecondRows();
        Row.Get(20260216D);
        V := Row;
        RR.GetTable(V);
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-02-16');
    end;

    local procedure InsertSecondRows()
    var
        Row: Record "FND Second Date Row";
        Id: Integer;
    begin
        Row.DeleteAll();
        for Id := 1 to 3 do begin
            Row.D2 := DMY2Date(14 + Id, Id, 2026);
            Row.Id := Id;
            Row.OtherDate := 20260401D;
            Row.Insert();
        end;
    end;

    local procedure InsertStateRow()
    var
        Row: Record "FND State Row";
    begin
        Row.DeleteAll();
        Row.Id := 2;
        Row.D2 := 20260216D;
        Row.N := 20;
        Row.Insert();
    end;

    // FieldIndex in Business Central's order: the key fields first, then the others as declared (corpus PR 2321, FieldIndexKeyOrder;
    // al-runner issue 10886, pull requests 10891 and 10899). On "FND Second Date Row" the key is field 2, the Date D2, so index 1 is
    // D2 and index 2 is field 1, the Boolean Flag (pull request 10784, review round 4).
    [Test]
    procedure Asked_FieldIndexKeyOrder_Numbers()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"FND Second Date Row");
        if (RR.FieldIndex(1).Number <> 2) or (RR.FieldIndex(2).Number <> 1) then
            Error('numbers %1, %2; want 2, 1', RR.FieldIndex(1).Number, RR.FieldIndex(2).Number);
    end;

    [Test]
    procedure Asked_FieldIndexKeyOrder_FirstIsTheDate()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Second Date Row");
        FR := RR.FieldIndex(1);
        Steps.Write(FR, 1, '');
    end;

    // Business Central writes Yes (corpus PR 2321, FieldIndexKeyOrder).
    [Test]
    procedure Asked_FieldIndexKeyOrder_SecondIsTheBoolean()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Second Date Row");
        FR := RR.FieldIndex(2);
        if not Steps.TryAssign(FR, 1) then
            Error('error: %1', GetLastErrorText());
        if Format(FR.Value) <> 'Yes' then
            Error('value %1, want Yes', Format(FR.Value));
    end;

    // The control: the Date is field 1 and the key, so the order by number and Business Central's order agree.
    [Test]
    procedure Asked_FieldIndexDateFirst_Numbers()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"FND Date Key Row");
        if (RR.FieldIndex(1).Number <> 1) or (RR.FieldIndex(2).Number <> 2) then
            Error('numbers %1, %2; want 1, 2', RR.FieldIndex(1).Number, RR.FieldIndex(2).Number);
    end;
}

// The steps of "FND Ref Steps", for both test codeunits.
codeunit 50415 "FND Ref Steps Lib"
{
    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    // The Integer X by := X in a used TryFunction.
    procedure Write(var FR: FieldRef; X: Integer; After: Text)
    var
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText(Format(X)), FR, After);
    end;

    procedure InsertRows()
    var
        Row: Record "FND Stored Row";
    begin
        Row.DeleteAll();
        InsertRow(1, 20260115D, 20);
        InsertRow(2, 20260216D, 30);
        InsertRow(3, 20260317D, 10);
    end;

    procedure InsertRow(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND Stored Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;
}

// The record states that keep main's refusal (al-runner pull request 10784, review rounds 4 and 5): a key Date changed after the read, and a
// table whose Id comes from an InitValue or an OnInit of the table or of its table extension (the cells are in corpus PR 2321, open). In a codeunit of their own, so that the tests of "FND Ref Steps" do not run after a refused step.
codeunit 50416 "FND Ref Steps Refused"
{
    Subtype = Test;

    var
        Steps: Codeunit "FND Ref Steps Lib";

    [Test]
    procedure Steps_DateWrittenAfterGetTable()
    var
        Row: Record "FND Stored Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Steps.InsertRows();
        Row.Get(20260216D);
        RR.GetTable(Row);
        RR.Field(2).Value := 20260301D;
        FR := RR.Field(2);
        Steps.Write(FR, 1, '2026-03-01');
    end;

    [Test]
    procedure Steps_InitValue()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND InitValue Row");
        RR.Init();
        FR := RR.Field(2);
        Steps.Write(FR, 1, '');
    end;

    [Test]
    procedure Steps_InitValueAndIdWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND InitValue Row");
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        Steps.Write(FR, 1, '');
    end;

    [Test]
    procedure Steps_OnInit()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND OnInit Row");
        RR.Init();
        FR := RR.Field(2);
        Steps.Write(FR, 1, '');
    end;

    [Test]
    procedure Steps_ExtOnInit()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Ext Init Row");
        RR.Init();
        FR := RR.Field(2);
        Steps.Write(FR, 1, '');
    end;
}
