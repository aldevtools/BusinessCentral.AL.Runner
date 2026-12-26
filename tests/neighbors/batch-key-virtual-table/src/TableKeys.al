// Which keys a RecordRef counts, by the TableType of its table and by how the RecordRef was opened (BC cells: corpus PR 2781).
codeunit 50106 "KP Table Keys"
{
    Subtype = Test;

    var
        Assert: Codeunit "KP Assert";

    [Test]
    procedure Temp_OpenTemporary()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP T", true);
        CheckNoSystemIdKey(Ref, 17);
    end;

    [Test]
    procedure Temp_GetTable()
    var
        Rec: Record "KP T" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(Rec);
        CheckNoSystemIdKey(Ref, 17);
    end;

    [Test]
    procedure Temp_SortedBySystemId()
    var
        Rec: Record "KP T" temporary;
        Ref: RecordRef;
    begin
        Rec.SetCurrentKey(SystemId);
        Ref.GetTable(Rec);
        Assert.AreEqual(-1, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure Temp_TwoAboveTheCount()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP T", true);
        asserterror Ref.CurrentKeyIndex(19);
        Assert.ExpectedError('does not have an active key at index 19');
    end;

    [Test]
    procedure Crm_OpenTemporary()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP Crm", true);
        CheckNoSystemIdKey(Ref, 2);
    end;

    [Test]
    procedure Crm_GetTable()
    var
        Rec: Record "KP Crm" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(Rec);
        CheckNoSystemIdKey(Ref, 2);
    end;

    [Test]
    procedure Crm_SortedBySystemId()
    var
        Rec: Record "KP Crm" temporary;
        Ref: RecordRef;
    begin
        Rec.SetCurrentKey(SystemId);
        Ref.GetTable(Rec);
        Assert.AreEqual(-1, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure Crm_TwoAboveTheCount()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP Crm", true);
        asserterror Ref.CurrentKeyIndex(4);
        Assert.ExpectedError('does not have an active key at index 4');
    end;

    [Test]
    procedure Cds_OpenTemporary()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP Cds", true);
        CheckNoSystemIdKey(Ref, 2);
    end;

    [Test]
    procedure Cds_GetTable()
    var
        Rec: Record "KP Cds" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(Rec);
        CheckNoSystemIdKey(Ref, 2);
    end;

    [Test]
    procedure Cds_SortedBySystemId()
    var
        Rec: Record "KP Cds" temporary;
        Ref: RecordRef;
    begin
        Rec.SetCurrentKey(SystemId);
        Ref.GetTable(Rec);
        Assert.AreEqual(-1, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure Cds_TwoAboveTheCount()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP Cds", true);
        asserterror Ref.CurrentKeyIndex(4);
        Assert.ExpectedError('does not have an active key at index 4');
    end;

    [Test]
    procedure Ordinary_OpenTemporary()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP Flow", true);
        CheckSystemIdKey(Ref);
    end;

    [Test]
    procedure Ordinary_GetTable()
    var
        Rec: Record "KP Flow" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(Rec);
        CheckSystemIdKey(Ref);
    end;

    local procedure CheckNoSystemIdKey(var Ref: RecordRef; Declared: Integer)
    begin
        Assert.AreEqual(Declared, Ref.KeyCount(), 'KeyCount');
        asserterror Ref.KeyIndex(Declared + 1);
        Assert.ExpectedError('Index out of bounds');
        asserterror Ref.CurrentKeyIndex(Declared + 1);
        Assert.ExpectedError('does not have an active key at index ' + Format(Declared + 1));
        Assert.AreEqual(1, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
    end;

    local procedure CheckSystemIdKey(var Ref: RecordRef)
    begin
        Assert.AreEqual(2, Ref.KeyCount(), 'KeyCount');
        Assert.AreEqual('$systemId', Ref.KeyIndex(2).FieldIndex(1).Name(), 'the fields of the last key');
        Ref.CurrentKeyIndex(2);
        Assert.AreEqual(2, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
    end;
}

table 50136 "KP Cds"
{
    TableType = CDS;
    ExternalName = 'kp_cds';

    fields
    {
        field(1; Id; Guid) { ExternalName = 'kp_id'; ExternalType = 'Uniqueidentifier'; }
        field(2; Name; Code[10]) { ExternalName = 'kp_name'; ExternalType = 'String'; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; Name) { }
    }
}
