// Neighbors of the range check at a database write (al-vm records/stored_decimal_range.rs, al-runner issue 9414): the writes that
// raise, the ones that keep main's result, and the refused ones.
table 50100 "SDN Row" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } field(3; Other; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50101 "SDN Blank" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50102 "SDN Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50103 "SDN Code"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } field(3; Other; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify()
    begin
        Rec.CalcSums(Amount);
    end;
}

page 50100 "SDN Card"
{
    PageType = Card;
    SourceTable = "SDN Code";

    layout { area(Content) { field(Id; Rec.Id) { } field(Pick; Rec.Other) { } } }
}

codeunit 50102 "SDN Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"SDN Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "SDN Row")
    begin
    end;
}

codeunit 50101 "SDN Lib"
{
    // The rows 1 and 2 are stored; Row has the key 3 and their sum, past the range.
    procedure Past(var Row: Record "SDN Row")
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Amount := 999999999999999.99;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.CalcSums(Amount);
        Row.Id := 3;
    end;

    procedure PastCode()
    var
        Code: Record "SDN Code";
    begin
        Code.DeleteAll();
        Code.Id := 1;
        Code.Amount := 999999999999999.99;
        Code.Insert();
        Code.Id := 2;
        Code.Insert();
    end;

    procedure Stale(var Row: Record "SDN Row")
    var
        Other: Record "SDN Row";
    begin
        Past(Row);
        Commit();
        Row.Get(1);
        Other.Get(1);
        Other.Other := 1;
        Other.Modify();
        Commit();
        Row.CalcSums(Amount);
    end;

    procedure CheckRange()
    begin
        if GetLastErrorCode() <> 'OutsidePermittedRange' then
            Error('code %1', GetLastErrorCode());
    end;

    procedure Check(Got: Decimal; Want: Decimal)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;
}

codeunit 50103 "SDN Tests"
{
    Subtype = Test;

    [Test]
    procedure Modify_ChangedRow_OwnInsert_InRange_Subscriber()
    var
        Row: Record "SDN Row";
        Other: Record "SDN Row";
        Subs: Codeunit "SDN Subs";
    begin
        Row.DeleteAll(); Row.Id := 3; Row.Amount := 1; Row.Insert(); Commit();
        Other.Get(3); Other.Amount := 2; Other.Modify(); Commit();
        BindSubscription(Subs); asserterror Row.Modify();
    end;

    [Test]
    procedure AssertError_LoneInsertOfTakenKey_AfterPast()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        Two: Record "SDN Blank";
    begin
        Two.DeleteAll(); Lib.Past(Row); Two.Id := 1; Two.Insert(); Commit(); Row.Insert();
        asserterror Two.Insert(true);
    end;

    [Test]
    procedure Insert_SecondTable()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        Two: Record "SDN Blank";
    begin
        Lib.Past(Row); Two.Id := 1; Two.Insert(); Row.Insert(); Two.Insert(); asserterror if Two.Count() > 0 then;
    end;

    [Test]
    procedure Modify_ChangedRow_Subscriber()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        Subs: Codeunit "SDN Subs";
    begin
        Lib.Stale(Row); BindSubscription(Subs); asserterror Row.Modify();
    end;

    [Test]
    procedure Insert_TakenKeyAfterPast_SameTable()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Insert(); Row.Id := 1; Row.Amount := 1; Row.Insert(); asserterror if Row.Count() > 0 then;
    end;

    [Test]
    procedure Insert_RowAfterPast_CaughtRead()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Insert(); Row.Id := 40; Row.Amount := 1; Row.Insert();
        if TryCount() then;
        if Row.Get(40) then Error('stored');
    end;

    [TryFunction]
    local procedure TryCount()
    var
        Row: Record "SDN Row";
    begin
        if Row.Count() > 0 then;
    end;

    [Test]
    procedure Insert_ReadRaises()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Insert(); asserterror if Row.Count() > 0 then; Lib.CheckRange();
    end;

    [Test]
    procedure Insert_Used_Raises()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); asserterror if Row.Insert() then; Lib.CheckRange();
    end;

    [Test]
    procedure Insert_CommitRaises()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Insert(); asserterror Commit(); Lib.CheckRange();
    end;

    [Test]
    procedure Insert_InRange()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Amount := 1; Row.Insert(); Lib.Check(Row.Count(), 3);
    end;

    [Test]
    procedure Modify_Raises()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Id := 1; asserterror Row.Modify(); Lib.CheckRange();
    end;

    [Test]
    procedure Modify_BackInRange()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Get(1); Row.CalcSums(Amount); Row.Amount := 5; Row.Modify(); Row.Get(1); Lib.Check(Row.Amount, 5);
    end;

    [Test]
    procedure Rename_Raises()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Id := 1; asserterror Row.Rename(9); Lib.CheckRange();
    end;

    [Test]
    procedure Rename_RecordRef_Raises()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        RR: RecordRef;
    begin
        Lib.Past(Row); Row.Id := 1; RR.GetTable(Row); asserterror RR.Rename(9); Lib.CheckRange();
    end;

    [Test]
    procedure Modify_ChangedRow_Plain()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Stale(Row); asserterror Row.Modify(); Lib.CheckRange();
    end;

    [Test]
    procedure Modify_ChangedRow_InRange()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Stale(Row); Row.Amount := 1; asserterror Row.Modify(); if GetLastErrorCode() <> 'DB:RecordChanged' then Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure ModifyAll_TriggerSetsPast()
    var
        Lib: Codeunit "SDN Lib";
        Code: Record "SDN Code";
    begin
        Lib.PastCode(); Code.ModifyAll(Other, 1, true); Code.FindFirst(); Lib.Check(Code.Other, 1);
    end;

    [Test]
    procedure Modify_TriggerSetsPast()
    var
        Lib: Codeunit "SDN Lib";
        Code: Record "SDN Code";
    begin
        Lib.PastCode(); Code.FindFirst(); Code.Other := 1; asserterror Code.Modify(true); Lib.CheckRange();
    end;

    [Test]
    procedure Temporary_Rename()
    var
        Lib: Codeunit "SDN Lib";
        TempRow: Record "SDN Row" temporary;
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); TempRow := Row; TempRow.Insert(); TempRow.Rename(9); Lib.Check(TempRow.Id, 9);
    end;

    [Test]
    procedure Temporary_Insert()
    var
        Lib: Codeunit "SDN Lib";
        TempRow: Record "SDN Row" temporary;
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); TempRow := Row; TempRow.Insert(); Lib.Check(TempRow.Count(), 1);
    end;

    [Test]
    procedure PageSave_OnValidateSetsPast()
    var
        Lib: Codeunit "SDN Lib";
        Code: Record "SDN Code";
        Card: TestPage "SDN Card";
    begin
        Lib.PastCode(); Card.OpenEdit(); Card.GoToKey(1); Card.Pick.SetValue(5); Card.Close(); Code.Get(1); Lib.Check(Code.Other, 5);
    end;

    [Test]
    procedure TransferFields_OtherTable()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        Two: Record "SDN Blank";
    begin
        Lib.Past(Row); Two.Id := 50; asserterror Two.TransferFields(Row); Lib.CheckRange(); Lib.Check(Two.Id, 3); Lib.Check(Two.Amount, 0);
    end;

    [Test]
    procedure TransferFields_OtherTable_Temporary()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        TempTwo: Record "SDN Blank" temporary;
    begin
        Lib.Past(Row); asserterror TempTwo.TransferFields(Row); Lib.CheckRange();
    end;

    [Test]
    procedure TransferFields_SameTable()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        Two: Record "SDN Row";
    begin
        Lib.Past(Row); Two.TransferFields(Row); if Two.Amount <> Row.Amount then Error('not carried');
    end;

    [Test]
    procedure OutStream_English()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        Blob: Record "SDN Blob";
        O: OutStream;
    begin
        Lib.Past(Row); Blob.Data.CreateOutStream(O); asserterror O.Write(Row.Amount); Lib.CheckRange();
    end;

    [Test]
    procedure ListSet_OldValue()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        L: List of [Decimal];
    begin
        L.Add(10000000000000000.0); Row.Amount := 1; asserterror L.Set(1, 5, Row.Amount); Lib.CheckRange(); Lib.Check(Row.Amount, 1);
    end;

    [Test]
    procedure ListSet_OldValue_Local()
    var
        Lib: Codeunit "SDN Lib";
        D: Decimal;
        L: List of [Decimal];
    begin
        L.Add(10000000000000000.0); L.Set(1, 5, D); if D <> 10000000000000000.0 then Error('old value');
    end;

    [Test]
    procedure DictionarySet_OldValue()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        M: Dictionary of [Integer, Decimal];
    begin
        M.Add(1, 10000000000000000.0); Row.Amount := 1; asserterror M.Set(1, 5, Row.Amount); Lib.CheckRange(); Lib.Check(Row.Amount, 1);
    end;

    [Test]
    procedure Evaluate_PlusSign()
    var
        Lib: Codeunit "SDN Lib";
        D: Decimal;
    begin
        if Evaluate(D, '+999999999999999.991') then Error('accepted');
    end;

    [Test]
    procedure Evaluate_InRange()
    var
        Lib: Codeunit "SDN Lib";
        D: Decimal;
    begin
        Evaluate(D, '+999,999,999,999,999.99'); if D <> 999999999999999.99 then Error('value');
    end;

    [Test]
    procedure EndOfTest_Pending()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Insert();
    end;
}

// The refused shapes, last: a test that runs behind a refused one is flagged.
codeunit 50104 "SDN Refused"
{
    Subtype = Test;

    [Test]
    procedure Insert_UsedPast_AfterTakenKey()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        Taken: Record "SDN Row";
    begin
        Lib.Past(Row); Taken.Id := 1; Taken.Insert(); if Row.Insert() then;
    end;

    [Test]
    procedure Insert_ReadOfOneRow()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
    begin
        Lib.Past(Row); Row.Insert(); if Row.Get(1) then;
    end;

    [Test]
    procedure OutStream_German()
    var
        Lib: Codeunit "SDN Lib";
        Row: Record "SDN Row";
        Blob: Record "SDN Blob";
        O: OutStream;
    begin
        Lib.Past(Row); Blob.Data.CreateOutStream(O); GlobalLanguage(1031); asserterror O.Write(Row.Amount);
    end;
}
