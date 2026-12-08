table 51260 "NR5 Item"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Integer) { }
        field(3; Amount; Decimal) { }
        field(4; Pic; Blob) { }
        field(7; Net; Decimal) { FieldClass = FlowField; CalcFormula = sum("NR5 Entry".Amount where("Item No." = field("No."))); }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 51261 "NR5 Entry"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Item No."; Code[10]) { }
        field(3; Amount; Decimal) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

// RecordRef.SetTable hands the RecordRef's SetLoadFields list to the Record, no list included; after a full Get of the row
// through another variable every field reads loaded (corpus PR 1951 SetTable_* :411-710, local BC 27.5, 28.5, 29.0).
// One row per cell; Kind, Amount and Pic as BC reads them. Temporary records keep main's model (not measured).
codeunit 51262 "NR5 SetTable"
{
    Subtype = Test;

    local procedure Seed(No: Code[10])
    var
        Item: Record "NR5 Item";
    begin
        Item."No." := No;
        Item.Kind := 1;
        Item.Amount := 5;
        Item.Insert();
    end;

    local procedure Loaded(var Item: Record "NR5 Item"): Text
    begin
        exit(StrSubstNo('Kind=%1 Amount=%2 Pic=%3', Item.AreFieldsLoaded(Kind), Item.AreFieldsLoaded(Amount), Item.AreFieldsLoaded(Pic)));
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('Check failed: got %1, BC %2', Got, Want);
    end;

    [Test]
    procedure ST5_AfterFullGet_ItemNet_RecRefUntouched()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS1');
        Full.Get('RCS1');
        Item.SetLoadFields(Net);
        RecRef.GetTable(Item);
        RecRef.SetTable(Item);
        Item.Get('RCS1');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_AfterFullGet_ItemNet_RecRefClear()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS2');
        Full.Get('RCS2');
        Item.SetLoadFields(Net);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(0);
        RecRef.SetTable(Item);
        Item.Get('RCS2');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_AfterFullGet_ItemNet_RecRefKind()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS3');
        Full.Get('RCS3');
        Item.SetLoadFields(Net);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.Get('RCS3');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_AfterFullGet_ItemAmount_RecRefUntouched()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS4');
        Full.Get('RCS4');
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetTable(Item);
        Item.Get('RCS4');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_AfterFullGet_ItemAmount_RecRefClear()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS5');
        Full.Get('RCS5');
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(0);
        RecRef.SetTable(Item);
        Item.Get('RCS5');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_AfterFullGet_ItemAmount_RecRefKind()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS6');
        Full.Get('RCS6');
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.Get('RCS6');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_AfterFullGet_ItemNone_RecRefKind()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS7');
        Full.Get('RCS7');
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.Get('RCS7');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_NoFullGet_ItemNet_RecRefUntouched()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS8');
        Item.SetLoadFields(Net);
        RecRef.GetTable(Item);
        RecRef.SetTable(Item);
        Item.Get('RCS8');
        Check(Loaded(Item), 'Kind=No Amount=No Pic=Yes');
    end;

    [Test]
    procedure ST5_NoFullGet_ItemNet_RecRefClear()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS9');
        Item.SetLoadFields(Net);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(0);
        RecRef.SetTable(Item);
        Item.Get('RCS9');
        Check(Loaded(Item), 'Kind=No Amount=No Pic=Yes');
    end;

    [Test]
    procedure ST5_NoFullGet_ItemNet_RecRefKind()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS10');
        Item.SetLoadFields(Net);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.Get('RCS10');
        Check(Loaded(Item), 'Kind=Yes Amount=No Pic=Yes');
    end;

    [Test]
    procedure ST5_NoFullGet_ItemAmount_RecRefUntouched()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS11');
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetTable(Item);
        Item.Get('RCS11');
        Check(Loaded(Item), 'Kind=No Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_NoFullGet_ItemAmount_RecRefClear()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS12');
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(0);
        RecRef.SetTable(Item);
        Item.Get('RCS12');
        Check(Loaded(Item), 'Kind=No Amount=No Pic=Yes');
    end;

    [Test]
    procedure ST5_NoFullGet_ItemAmount_RecRefKind()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS13');
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.Get('RCS13');
        Check(Loaded(Item), 'Kind=Yes Amount=No Pic=Yes');
    end;

    [Test]
    procedure ST5_NoFullGet_ItemNone_RecRefKind()
    var
        Full: Record "NR5 Item";
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS14');
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.Get('RCS14');
        Check(Loaded(Item), 'Kind=Yes Amount=No Pic=Yes');
    end;

    [Test]
    procedure ST5_NoFullGet_ItemAmount_RecRefOpenedNoList()
    var
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS15');
        Item.SetLoadFields(Amount);
        RecRef.Open(Database::"NR5 Item");
        RecRef.SetTable(Item);
        Item.Get('RCS15');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_NoFullGet_ItemAmount_RecRefOpenedNet()
    var
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        Seed('RCS16');
        Item.SetLoadFields(Amount);
        RecRef.Open(Database::"NR5 Item");
        RecRef.SetLoadFields(7);
        RecRef.SetTable(Item);
        Item.Get('RCS16');
        Check(Loaded(Item), 'Kind=No Amount=No Pic=Yes');
    end;

    [Test]
    procedure ST5_ShareFalse_NoFullGet_ItemAmount_RecRefKind()
    var
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        // SetTable(Rec, false) is SetTable(Rec) (recordref-fieldref/P107RecRefNames.al:187-189).
        Seed('RCS17');
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item, false);
        Item.Get('RCS17');
        Check(Loaded(Item), 'Kind=Yes Amount=No Pic=Yes');
    end;

    [Test]
    procedure ST5_Temporary_ItemAmount_RecRefKind_KeepsMain()
    var
        Item: Record "NR5 Item" temporary;
        RecRef: RecordRef;
    begin
        // A temporary record loads every field whatever its list (record/load-fields/AreFieldsLoadedUnfetched.al:174-221).
        Item."No." := 'RCS18';
        Item.Insert();
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.Get('RCS18');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    // The mark `set_table_list`: taken by a fetch under the handed-on list, not by SetTable or a read of the copied buffer.
    [Test]
    procedure ST5_SetTableNoFetch_ReadsBuffer_Clean()
    var
        Item: Record "NR5 Item";
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        // The record reads the buffer SetTable copied (record/load-fields/Y67AddLoadFlow.al:1003-1030 RecordRef_NoRequest_SetFunction).
        Seed('RCS19');
        Item.SetLoadFields(Amount);
        RecRef.Open(Database::"NR5 Item");
        RecRef.SetLoadFields(2);
        FldRef := RecRef.Field(1);
        FldRef.SetRange('RCS19');
        RecRef.FindFirst();
        RecRef.SetTable(Item);
        Check(Loaded(Item), 'Kind=Yes Amount=No Pic=Yes');
    end;

    [Test]
    procedure ST5_SetTableThenOwnSetLoadFields_Clean()
    var
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        // The record's own SetLoadFields replaces the handed-on list.
        Seed('RCS20');
        Item.SetLoadFields(Net);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.SetLoadFields(Amount);
        Item.Get('RCS20');
        Check(Loaded(Item), 'Kind=No Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_SetTableThenReset_Clean()
    var
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        // Reset drops the request: the next fetch loads every field (record/ResetClearsLoadFields.al:59-179).
        Seed('RCS21');
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.Reset();
        Item.Get('RCS21');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_SetTableThenAddLoadFields()
    var
        Item: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        // AddLoadFields adds to the handed-on list (Kind), so the fetch still depends on it.
        Seed('RCS22');
        Item.SetLoadFields(Net);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item.AddLoadFields(Amount);
        Item.Get('RCS22');
        Check(Loaded(Item), 'Kind=Yes Amount=Yes Pic=Yes');
    end;

    [Test]
    procedure ST5_SetTableThenCopy()
    var
        Item: Record "NR5 Item";
        Item2: Record "NR5 Item";
        RecRef: RecordRef;
    begin
        // Copy takes the handed-on list with the rest of the load state.
        Seed('RCS23');
        Item.SetLoadFields(Amount);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Item2.Copy(Item);
        Item2.Get('RCS23');
        Check(Loaded(Item2), 'Kind=Yes Amount=No Pic=Yes');
    end;
}
