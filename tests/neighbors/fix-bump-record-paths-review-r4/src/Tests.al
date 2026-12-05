table 51170 "NR4 Item"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Integer) { }
        field(3; Amount; Decimal) { }
        field(4; Pic; Blob) { }
        field(5; Img; Media) { }
        field(6; Imgs; MediaSet) { }
        field(7; Net; Decimal) { FieldClass = FlowField; CalcFormula = sum("NR4 Entry".Amount where("Item No." = field("No."))); }
        field(8; DF; Date) { FieldClass = FlowFilter; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 51171 "NR4 Entry"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Item No."; Code[10]) { }
        field(3; Amount; Decimal) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

// Row cache after a full Get through another variable, for a SetLoadFields list of only FlowFields or only FlowFilters:
// every field reads loaded on BC 27, 28 and 29 (corpus PR 1951 List_FlowFieldOnly :197-210, List_FlowFilterOnly :213-226),
// served on load-fields-full-get-row. RecordRef.SetLoadFields(0) and an AddLoadFields after the list keep main's answer;
// RecordRef.SetTable hands the target the RecordRef's list; an empty one it hands on reads loaded after the full Get
// (corpus PR 1951 SetTable_AfterFullGet_ItemNet_RecRefClear; the row's name is from round 4).
// A read that main answers Yes from the fields in hand stays clean.
codeunit 51172 "NR4 RowCache"
{
    Subtype = Test;

    local procedure Check(Ok: Boolean; What: Text)
    begin
        if not Ok then
            Error('Check failed: %1', What);
    end;

    local procedure Seed(No: Code[10])
    var
        Item: Record "NR4 Item";
    begin
        Item."No." := No;
        Item.Kind := 1;
        Item.Amount := 5;
        Item.Insert();
    end;

    [Test]
    procedure RC4_FlowFieldOnly_ReadsKind()
    var
        Full: Record "NR4 Item";
        Item: Record "NR4 Item";
    begin
        Seed('D1');
        Full.Get('D1');
        Item.SetLoadFields(Net);
        Item.Get('D1');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC4_FlowFieldOnly_ReadsMedia()
    var
        Full: Record "NR4 Item";
        Item: Record "NR4 Item";
    begin
        Seed('D2');
        Full.Get('D2');
        Item.SetLoadFields(Net);
        Item.Get('D2');
        Check(Item.AreFieldsLoaded(Img, Imgs, Amount), 'Img, Imgs, Amount loaded=True');
    end;

    [Test]
    procedure RC4_FlowFilterOnly_ReadsKind()
    var
        Full: Record "NR4 Item";
        Item: Record "NR4 Item";
    begin
        Seed('D3');
        Full.Get('D3');
        Item.SetLoadFields(DF);
        Item.Get('D3');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC4_FlowFieldAndFlowFilter_ReadsAmount()
    var
        Full: Record "NR4 Item";
        Item: Record "NR4 Item";
    begin
        Seed('D4');
        Full.Get('D4');
        Item.SetLoadFields(Net, DF);
        Item.Get('D4');
        Check(Item.AreFieldsLoaded(Amount), 'Amount loaded=True');
    end;

    [Test]
    procedure RC4_FlowFieldOnly_CopiedList_ReadsKind()
    var
        Full: Record "NR4 Item";
        Source: Record "NR4 Item";
        Item: Record "NR4 Item";
    begin
        Seed('D5');
        Full.Get('D5');
        Source.SetLoadFields(Net);
        Item.Copy(Source);
        Item.Get('D5');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC4_FlowFieldOnly_NoFullGet_KeepsMain()
    var
        Item: Record "NR4 Item";
    begin
        Seed('D6');
        Item.SetLoadFields(Net);
        Item.Get('D6');
        Check(not Item.AreFieldsLoaded(Kind), 'Kind loaded=False');
    end;

    [Test]
    procedure RC4_FlowFieldThenAddFlowFilter_KeepsMain()
    var
        Full: Record "NR4 Item";
        Item: Record "NR4 Item";
        Added: Boolean;
    begin
        Seed('D7');
        Full.Get('D7');
        Item.SetLoadFields(Net);
        Added := Item.AddLoadFields(DF);
        Item.Get('D7');
        Check(not Added, 'AddLoadFields(DF)=False');
        Check(not Item.AreFieldsLoaded(Kind), 'Kind loaded=False');
    end;

    [Test]
    procedure RC4_RecRefZero_FindFirst_KeepsMain()
    var
        Full: Record "NR4 Item";
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        Seed('D8');
        Full.Get('D8');
        RecRef.Open(Database::"NR4 Item");
        RecRef.SetLoadFields(0);
        FldRef := RecRef.Field(1);
        FldRef.SetRange('D8');
        RecRef.FindFirst();
        Check(not RecRef.AreFieldsLoaded(2), 'Kind loaded=False');
    end;

    [Test]
    procedure RC4_RecRefZero_GetRecordId_KeepsMain()
    var
        Full: Record "NR4 Item";
        RecRef: RecordRef;
    begin
        Seed('D12');
        Full.Get('D12');
        RecRef.Open(Database::"NR4 Item");
        RecRef.SetLoadFields(0);
        RecRef.Get(Full.RecordId);
        Check(RecRef.AreFieldsLoaded(2), 'Kind loaded=True');
    end;

    [Test]
    procedure RC4_FlowFieldThenRecRefSetTable_TargetKeepsList()
    var
        Full: Record "NR4 Item";
        Item: Record "NR4 Item";
        RecRef: RecordRef;
    begin
        Seed('D9');
        Full.Get('D9');
        Item.SetLoadFields(Net);
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(0);
        RecRef.SetTable(Item);
        Item.Get('D9');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC4_Amount_ReadsNetOnly_Clean()
    var
        Full: Record "NR4 Item";
        Item: Record "NR4 Item";
    begin
        Seed('D10');
        Full.Get('D10');
        Item.SetLoadFields(Amount);
        Item.Get('D10');
        Check(Item.AreFieldsLoaded(Net, DF), 'Net, DF loaded=True');
    end;

    [Test]
    procedure RC4_Amount_ReadsAmountAndKey_Clean()
    var
        Full: Record "NR4 Item";
        Item: Record "NR4 Item";
    begin
        Seed('D11');
        Full.Get('D11');
        Item.SetLoadFields(Amount);
        Item.Get('D11');
        Check(Item.AreFieldsLoaded("No.", Amount, Pic), 'No., Amount, Pic loaded=True');
    end;
}
