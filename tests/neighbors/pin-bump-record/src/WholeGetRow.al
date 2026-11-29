// The shapes next to record/filters/ByValueOwnTableViewFacts.al:1024-1038 (a SetLoadFields Get of a row a plain Get read
// whole just before, by a fresh record, comes back whole). Every test ends with Error(<what it saw>), so a different
// answer shows as a different failure message.

table 98800 "WGR Item"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Amount; Decimal) { }
        field(3; Kind; Integer) { }
        field(4; Tag; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 98801 "WGR Two"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Line; Integer) { }
        field(3; Amount; Decimal) { }
        field(4; Kind; Integer) { }
    }
    keys
    {
        key(PK; "No.", Line) { Clustered = true; }
    }
}

table 98802 "WGR Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; Kind; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 98800 "WGR Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Item: Record "WGR Item";
        Two: Record "WGR Two";
        IntRow: Record "WGR Int";
    begin
        Item.DeleteAll();
        Two.DeleteAll();
        IntRow.DeleteAll();
        Item."No." := 'L1';
        Item.Amount := 5;
        Item.Kind := 3;
        Item.Insert();
        Item."No." := 'L2';
        Item.Insert();
        Two."No." := 'L1';
        Two.Line := 1;
        Two.Amount := 5;
        Two.Kind := 3;
        Two.Insert();
        IntRow.Id := 1;
        IntRow.Amount := 5;
        IntRow.Kind := 3;
        IntRow.Insert();
    end;

    local procedure Seen(var Item: Record "WGR Item")
    begin
        Error('Kind=%1 Amount=%2', Item.AreFieldsLoaded(Kind), Item.AreFieldsLoaded(Amount));
    end;

    [Test]
    procedure PinShape_GetAfterFullGet()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure WholeFindFirst_ThenPartialGet()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.SetRange("No.", 'L1');
        Full.FindFirst();
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure WholeGet_ThenPartialFindFirst()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Item.SetRange("No.", 'L1');
        Item.SetLoadFields(Amount);
        Item.FindFirst();
        Seen(Item);
    end;

    [Test]
    procedure WriteBetween()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
        Other: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Other."No." := 'L3';
        Other.Insert();
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure ReadOfOtherTableBetween()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
        IntRow: Record "WGR Int";
    begin
        Seed();
        Full.Get('L1');
        IntRow.Get(1);
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure CommitBetween()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Commit();
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure SelectLatestVersionBetween()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        SelectLatestVersion();
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure WholeGetThroughRecordRef()
    var
        Item: Record "WGR Item";
        Ref: RecordRef;
    begin
        Seed();
        Ref.Open(Database::"WGR Item");
        Ref.Field(1).SetRange('L1');
        Ref.FindFirst();
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure PartialGetThroughRecordRef()
    var
        Full: Record "WGR Item";
        Ref: RecordRef;
    begin
        Seed();
        Full.Get('L1');
        Ref.Open(Database::"WGR Item");
        Ref.SetLoadFields(2);
        Ref.Field(1).SetRange('L1');
        Ref.FindFirst();
        Error('Kind=%1 Amount=%2', Ref.AreFieldsLoaded(3), Ref.AreFieldsLoaded(2));
    end;

    [Test]
    procedure PartialRecordChangedCompany()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Item.ChangeCompany(CompanyName());
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure PartialRecordHeldBuffer()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Item.SetLoadFields(Amount);
        Item.Get('L2');
        Full.Get('L1');
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure SameVariableTwice()
    var
        Item: Record "WGR Item";
    begin
        Seed();
        Item.Get('L1');
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure PartialGetBySystemId()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Item.SetLoadFields(Amount);
        Item.GetBySystemId(Full.SystemId);
        Seen(Item);
    end;

    [Test]
    procedure LoadFieldsTwoFields()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Item.SetLoadFields(Amount, Tag);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure LoadFieldsCodeField()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Item.SetLoadFields(Tag);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure LoadFieldsKeyField()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Item.SetLoadFields("No.");
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure PartialRecordFiltered()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Item.SetRange(Kind, 3);
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure WholeRecordFiltered()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.SetRange(Kind, 3);
        Full.Get('L1');
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure OtherRowGetBefore()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L2');
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;

    [Test]
    procedure TwoFieldKey()
    var
        Full: Record "WGR Two";
        Two: Record "WGR Two";
    begin
        Seed();
        Full.Get('L1', 1);
        Two.SetLoadFields(Amount);
        Two.Get('L1', 1);
        Error('Kind=%1 Amount=%2', Two.AreFieldsLoaded(Kind), Two.AreFieldsLoaded(Amount));
    end;

    [Test]
    procedure IntegerKey()
    var
        Full: Record "WGR Int";
        IntRow: Record "WGR Int";
    begin
        Seed();
        Full.Get(1);
        IntRow.SetLoadFields(Amount);
        IntRow.Get(1);
        Error('Kind=%1 Amount=%2', IntRow.AreFieldsLoaded(Kind), IntRow.AreFieldsLoaded(Amount));
    end;

    [Test]
    procedure PartialRecordAutoCalc()
    var
        Full: Record "WGR Item";
        Item: Record "WGR Item";
    begin
        Seed();
        Full.Get('L1');
        Item.SetAutoCalcFields();
        Item.SetCurrentKey("No.");
        Item.Ascending(false);
        Item.SetLoadFields(Amount);
        Item.Get('L1');
        Seen(Item);
    end;
}
