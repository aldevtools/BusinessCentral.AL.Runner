table 51110 "NR3 Item"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Integer) { }
        field(3; Amount; Decimal) { }
        field(4; Pic; Blob) { }
        field(5; Img; Media) { }
        field(6; Imgs; MediaSet) { }
        field(7; Net; Decimal) { FieldClass = FlowField; CalcFormula = sum("NR3 Entry".Amount where("Item No." = field("No."))); }
        field(8; DF; Date) { FieldClass = FlowFilter; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 51111 "NR3 Entry"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Item No."; Code[10]) { }
        field(3; Amount; Decimal) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 51112 "NR3 Item Ext" extends "NR3 Item"
{
    fields
    {
        field(51112; ExtF; Text[30]) { }
        field(51113; ExtPic; Blob) { }
    }
}

tableextension 51113 "NR3 Other Item Ext" extends "NR3 Other Item"
{
    fields { field(51114; OtherExt; Text[30]) { } }
}

// Row cache after a full Get, by SetLoadFields list and by the field AreFieldsLoaded reads. Measured lists and reads are
// load-fields-full-get-row (corpus PR 1638, corpus PR 1951: every field loaded on BC 27.5, 28.5, 29.0); the three system
// lists of P81LoadFields.al:451-555 are pinned; a FlowField-only list is load-fields-full-get-row too; a table extension Blob keeps main's answer.
codeunit 51120 "NR3 RowCache"
{
    Subtype = Test;

    local procedure Check(Ok: Boolean; What: Text)
    begin
        if not Ok then
            Error('Check failed: %1', What);
    end;

    local procedure Seed(No: Code[10])
    var
        Item: Record "NR3 Item";
    begin
        Item."No." := No;
        Item.Kind := 1;
        Item.Amount := 5;
        Item.ExtF := 'E';
        Item.Insert();
    end;

    [Test]
    procedure RC3_KeyFieldOnly_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C0');
        Full.Get('C0');
        Item.SetLoadFields("No.");
        Item.Get('C0');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_BlobOnly_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C1');
        Full.Get('C1');
        Item.SetLoadFields(Pic);
        Item.Get('C1');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_MediaOnly_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C2');
        Full.Get('C2');
        Item.SetLoadFields(Img);
        Item.Get('C2');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_MediaSetOnly_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C3');
        Full.Get('C3');
        Item.SetLoadFields(Imgs);
        Item.Get('C3');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_ExtFieldOnly_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C4');
        Full.Get('C4');
        Item.SetLoadFields(ExtF);
        Item.Get('C4');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_Amount_ReadsExtField()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C5');
        Full.Get('C5');
        Item.SetLoadFields(Amount);
        Item.Get('C5');
        Check(Item.AreFieldsLoaded(ExtF), 'ExtF loaded=True');
    end;

    [Test]
    procedure RC3_Amount_ReadsMedia()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C6');
        Full.Get('C6');
        Item.SetLoadFields(Amount);
        Item.Get('C6');
        Check(Item.AreFieldsLoaded(Img), 'Img loaded=True');
    end;

    [Test]
    procedure RC3_TwoOwnFields_ReadsMedia()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C7');
        Full.Get('C7');
        Item.SetLoadFields(Amount, Kind);
        Item.Get('C7');
        Check(Item.AreFieldsLoaded(Img), 'Img loaded=True');
    end;

    [Test]
    procedure RC3_OwnAndSystemId_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C8');
        Full.Get('C8');
        Item.SetLoadFields(Amount, SystemId);
        Item.Get('C8');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_SystemIdAndCreatedAt_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C9');
        Full.Get('C9');
        Item.SetLoadFields(SystemId, SystemCreatedAt);
        Item.Get('C9');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_CreatedAtOnly_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C10');
        Full.Get('C10');
        Item.SetLoadFields(SystemCreatedAt);
        Item.Get('C10');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_FlowFieldAndExt_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C11');
        Full.Get('C11');
        Item.SetLoadFields(Net, ExtF);
        Item.Get('C11');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_SystemIdOnly_ReadsExtField()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C12');
        Full.Get('C12');
        Item.SetLoadFields(SystemId);
        Item.Get('C12');
        Check(Item.AreFieldsLoaded(ExtF), 'ExtF loaded=True');
    end;

    [Test]
    procedure RC3_SystemIdOnly_ReadsMedia()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C13');
        Full.Get('C13');
        Item.SetLoadFields(SystemId);
        Item.Get('C13');
        Check(Item.AreFieldsLoaded(Img), 'Img loaded=True');
    end;

    [Test]
    procedure RC3_FlowFieldOnly_ReadsKind()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C14');
        Full.Get('C14');
        Item.SetLoadFields(Net);
        Item.Get('C14');
        Check(Item.AreFieldsLoaded(Kind), 'Kind loaded=True');
    end;

    [Test]
    procedure RC3_ExtBlobOnly_ReadsKind_KeepsMain()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C15');
        Full.Get('C15');
        Item.SetLoadFields(ExtPic);
        Item.Get('C15');
        Check(not Item.AreFieldsLoaded(Kind), 'Kind loaded=False');
    end;

    [Test]
    procedure RC3_Amount_ReadsExtFieldAndExtBlob_KeepsMain()
    var
        Full: Record "NR3 Item";
        Item: Record "NR3 Item";
    begin
        Seed('C16');
        Full.Get('C16');
        Item.SetLoadFields(Amount);
        Item.Get('C16');
        Check(not Item.AreFieldsLoaded(ExtF, ExtPic), 'ExtF, ExtPic loaded=False');
    end;

    [Test]
    procedure RC3_OtherAppExtField_ReadsBase()
    var
        Seeded: Record "NR3 Other Item";
        Full: Record "NR3 Other Item";
        Other: Record "NR3 Other Item";
    begin
        Seeded.Code := 'OA1';
        Seeded.Description := 'D';
        Seeded.OtherExt := 'E';
        Seeded.Insert();
        Full.Get('OA1');
        Other.SetLoadFields(OtherExt);
        Other.Get('OA1');
        Check(Other.AreFieldsLoaded(Description), 'Description loaded');
    end;

    [Test]
    procedure RC3_OtherAppBaseField_ReadsExt()
    var
        Seeded: Record "NR3 Other Item";
        Full: Record "NR3 Other Item";
        Other: Record "NR3 Other Item";
    begin
        Seeded.Code := 'OA2';
        Seeded.Description := 'D';
        Seeded.OtherExt := 'E';
        Seeded.Insert();
        Full.Get('OA2');
        Other.SetLoadFields(Description);
        Other.Get('OA2');
        Check(Other.AreFieldsLoaded(OtherExt), 'OtherExt loaded');
    end;
}
