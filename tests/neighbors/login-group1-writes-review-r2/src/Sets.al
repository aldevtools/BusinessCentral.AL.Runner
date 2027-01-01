// A subscriber of the first database event of a DeleteAll or ModifyAll changes the group 1 set of the table: the set appears,
// changes to another field, or gains a second filter; and the same where the statement is the session's first write.
// Expected values: the cells of standalone-g1m-round-2-matrix-6df2867a6857.json (corpus PR 2953), named at each test.
table 50100 "LGS Item"
{
    fields
    {
        field(1; Grp; Code[10]) { }
        field(2; "No."; Code[20]) { }
        field(3; Qty; Integer) { }
        field(4; Amt; Integer) { }
        field(5; Note; Integer) { }
        field(6; Txt; Text[20]) { }
        field(7; Dec; Decimal) { }
        field(8; Flow; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("LGS Line".Val where(Grp = field(Grp), "No." = field("No.")));
        }
    }
    keys
    {
        key(PK; Grp, "No.") { Clustered = true; }
    }
}

table 50101 "LGS Line"
{
    fields
    {
        field(1; Grp; Code[10]) { }
        field(2; "No."; Code[20]) { }
        field(3; Val; Integer) { }
    }
    keys
    {
        key(PK; Grp, "No.") { Clustered = true; }
    }
}

table 50102 "LGS First Keep"
{
    fields
    {
        field(1; Grp; Code[10]) { }
        field(2; "No."; Code[20]) { }
        field(3; Qty; Integer) { }
        field(4; Amt; Integer) { }
        field(5; Note; Integer) { }
    }
    keys
    {
        key(PK; Grp, "No.") { Clustered = true; }
    }
}

table 50103 "LGS First Replace"
{
    fields
    {
        field(1; Grp; Code[10]) { }
        field(2; "No."; Code[20]) { }
        field(3; Qty; Integer) { }
        field(4; Amt; Integer) { }
        field(5; Note; Integer) { }
    }
    keys
    {
        key(PK; Grp, "No.") { Clustered = true; }
    }
}

codeunit 50100 "LGS Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        Seed(Database::"LGS First Keep");
        Seed(Database::"LGS First Replace");
    end;

    local procedure Seed(TableId: Integer)
    var
        R: RecordRef;
        I: Integer;
    begin
        R.Open(TableId);
        R.DeleteAll();
        for I := 1 to 6 do begin
            R.Init();
            R.Field(1).Value('A');
            R.Field(2).Value(Format(I));
            R.Field(3).Value(I);
            R.Field(4).Value(I * 10);
            R.Field(5).Value(0);
            R.Insert();
        end;
    end;
}

codeunit 50101 "LGS Events"
{
    SingleInstance = true;

    var
        Log: Text;
        Armed: Boolean;
        TakesQty: Boolean;
        NewField: Integer;
        NewFilter: Text;

    // The first event takes the filter on Qty back (TakeQty) and sets NewFilter on field FieldNo; 0 leaves the set as it is.
    procedure Arm(TakeQty: Boolean; FieldNo: Integer; Filter: Text)
    begin
        Log := '';
        Armed := true;
        TakesQty := TakeQty;
        NewField := FieldNo;
        NewFilter := Filter;
    end;

    procedure Disarm(): Text
    begin
        Armed := false;
        NewField := 0;
        exit(Log);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if not (TableId in [Database::"LGS Item", Database::"LGS First Keep", Database::"LGS First Replace"]) then
            exit;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure OnMod(RecRef: RecordRef)
    begin
        Seen('m', RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDel(RecRef: RecordRef)
    begin
        Seen('d', RecRef);
    end;

    local procedure Seen(Ev: Text; var RecRef: RecordRef)
    var
        Setter: RecordRef;
    begin
        if not Armed then
            exit;
        RecRef.FilterGroup(1);
        Log += Ev + Format(RecRef.Field(2).Value) + '[' + RecRef.GetFilters() + '] ';
        RecRef.FilterGroup(0);
        if NewField = 0 then
            exit;
        Setter.Open(RecRef.Number);
        Setter.FilterGroup(1);
        if TakesQty then
            Setter.Field(3).SetRange();
        Setter.Field(NewField).SetFilter(NewFilter);
        NewField := 0;
    end;
}

codeunit 50102 "LGS Set Tests"
{
    Subtype = Test;

    var
        Events: Codeunit "LGS Events";

    // Appear1_DeleteAll_Rec
    [Test]
    procedure Appear_DeleteAll()
    begin
        Check(false, false, 3, '4..6', 'd1[] d4[Qty: 4..6] d5[Qty: 4..6] d6[Qty: 4..6] rows 2:0 3:0 ');
    end;

    // Appear1_ModifyAll_Rec
    [Test]
    procedure Appear_ModifyAll()
    begin
        Check(true, false, 3, '4..6', 'm1[] m4[Qty: 4..6] m5[Qty: 4..6] m6[Qty: 4..6] rows 1:30 2:0 3:0 4:30 5:30 6:30 ');
    end;

    // ReplaceTxtFilter_DeleteAll_Ref
    [Test]
    procedure ReplaceText_DeleteAll()
    begin
        Check(false, true, 6, 't3..t5', 'd2[Qty: 2..6] d3[Txt: t3..t5] d4[Txt: t3..t5] d5[Txt: t3..t5] rows 1:0 6:0 ');
    end;

    // ReplaceDecFilter_DeleteAll_Ref
    [Test]
    procedure ReplaceDecimal_DeleteAll()
    begin
        Check(false, true, 7, '3.5..5.5', 'd2[Qty: 2..6] d3[Dec: 3.5..5.5] d4[Dec: 3.5..5.5] d5[Dec: 3.5..5.5] rows 1:0 6:0 ');
    end;

    // ReplaceKeyFilter_ModifyAll_Ref
    [Test]
    procedure ReplaceCodeKey_ModifyAll()
    begin
        Check(true, true, 2, '3..5', 'm2[Qty: 2..6] m3[No.: 3..5] m4[No.: 3..5] m5[No.: 3..5] rows 1:0 2:30 3:30 4:30 5:30 6:0 ');
    end;

    // ReplaceFlowFilter_ModifyAll_Ref
    [Test]
    procedure ReplaceFlowField_ModifyAll()
    begin
        Check(true, true, 8, '30..50', 'm2[Qty: 2..6] m3[Flow: 30..50] m4[Flow: 30..50] m5[Flow: 30..50] rows 1:0 2:30 3:30 4:30 5:30 6:0 ');
    end;

    // Add_writerHolds_bySecond_DeleteAll_Ref
    [Test]
    procedure SecondFilterAdded_DeleteAll()
    begin
        Check(false, false, 4, '<>30', 'd2[Qty: 2..6] d4[Qty: 2..6, Amt: <>30] d5[Qty: 2..6, Amt: <>30] d6[Qty: 2..6, Amt: <>30] rows 1:0 3:0 ');
    end;

    // Add_writerHolds_bySecond_ModifyAll_Ref
    [Test]
    procedure SecondFilterAdded_ModifyAll()
    begin
        Check(true, false, 4, '<>30', 'm2[Qty: 2..6] m4[Qty: 2..6, Amt: <>30] m5[Qty: 2..6, Amt: <>30] m6[Qty: 2..6, Amt: <>30] rows 1:0 2:30 3:0 4:30 5:30 6:30 ');
    end;

    local procedure Check(Modify: Boolean; TakeQty: Boolean; FieldNo: Integer; Filter: Text; Expected: Text)
    var
        W: Record "LGS Item";
        S: Record "LGS Item";
        R: Record "LGS Item";
        L: Record "LGS Line";
        Got: Text;
        I: Integer;
    begin
        R.DeleteAll();
        L.DeleteAll();
        for I := 1 to 6 do begin
            R.Init();
            R.Grp := 'A';
            R."No." := Format(I);
            R.Qty := I;
            R.Amt := I * 10;
            R.Txt := 't' + Format(I);
            R.Dec := I + 0.5;
            R.Insert();
            L.Grp := 'A';
            L."No." := Format(I);
            L.Val := I * 10;
            L.Insert();
        end;
        // The writer holds the set; a test that starts without one sets none (FieldNo is then Qty itself).
        if FieldNo <> 3 then begin
            W.FilterGroup(1);
            W.SetFilter(Qty, '2..6');
            W.FilterGroup(0);
        end;
        W.SetRange(Grp, 'A');
        W.FilterGroup(2);
        W.SetFilter(Note, '<=999');
        W.FilterGroup(0);
        Events.Arm(TakeQty, FieldNo, Filter);
        if Modify then
            W.ModifyAll(Note, 30, true)
        else
            W.DeleteAll(true);
        Got := Events.Disarm() + 'rows ';
        // The set is one per table: take every filter of it back before the rows are read.
        S.FilterGroup(1);
        S.SetRange(Qty);
        S.SetRange(Amt);
        S.SetRange(Txt);
        S.SetRange(Dec);
        S.SetRange("No.");
        S.SetRange(Flow);
        S.FilterGroup(0);
        if S.FindSet() then
            repeat
                Got += S."No." + ':' + Format(S.Note) + ' ';
            until S.Next() = 0;
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;
}

codeunit 50103 "LGS First Write Tests"
{
    Subtype = Test;

    var
        Events: Codeunit "LGS Events";

    // First_ModifyAll_keep_pk_Rec
    [Test]
    procedure FirstWrite_SetKept_ModifyAll()
    var
        W: Record "LGS First Keep";
        S: Record "LGS First Keep";
    begin
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        W.SetRange(Grp, 'A');
        Events.Arm(false, 0, '');
        W.ModifyAll(Note, 30, true);
        Check(Events.Disarm(), 'm2[Qty: 2..6] m3[Qty: 2..6] m4[Qty: 2..6] m5[Qty: 2..6] m6[Qty: 2..6] ');
    end;

    // First_ModifyAll_replace_pk_Rec
    [Test]
    procedure FirstWrite_SetReplaced_ModifyAll()
    var
        W: Record "LGS First Replace";
        S: Record "LGS First Replace";
    begin
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        W.SetRange(Grp, 'A');
        Events.Arm(true, 3, '4..6');
        W.ModifyAll(Note, 30, true);
        Check(Events.Disarm(), 'm2[Qty: 2..6] m4[Qty: 4..6] m5[Qty: 4..6] m6[Qty: 4..6] ');
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;
}
