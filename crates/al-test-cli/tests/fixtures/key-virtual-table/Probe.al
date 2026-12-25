table 50100 "KVT T"
{
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[10]) { }
        field(3; City; Code[10]) { }
    }

    keys
    {
        key(PK; Id) { }
        key(K2; Name, City) { }
    }
}

table 50101 "KVT S"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[10]) { }
        field(3; City; Code[10]) { }
        field(4; "Amount, LCY"; Decimal) { }
    }

    keys
    {
        key(PK; Id) { }
        key(K2; NAME, city) { SQLIndex = city, NAME; }
        key(K3; "Amount, LCY") { SQLIndex = "amount, lcy"; }
    }
}

table 50102 "KVT Crm"
{
    TableType = CRM;
    ExternalName = 'kvt_crm';

    fields
    {
        field(1; Id; Guid) { ExternalName = 'kvt_id'; ExternalType = 'Uniqueidentifier'; }
        field(2; Name; Code[10]) { ExternalName = 'kvt_name'; ExternalType = 'String'; }
    }

    keys
    {
        key(PK; Id) { Clustered = false; }
        key(K2; Name) { Clustered = true; }
    }
}

table 50103 "KVT Copy"
{
    fields
    {
        field(1; TableNo; Integer) { }
        field(6; SqlIdx; Text[250]) { }
        field(8; Maintain; Boolean) { }
    }

    keys
    {
        key(PK; TableNo) { }
    }
}

codeunit 50100 "KVT SystemId"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure CurrentKeyIndexAfterSetViewOnSystemId()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KVT T");
        Ref.SetView('SORTING(SystemId)');
        Assert.AreEqual(1, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
        Assert.AreEqual('VERSION(1) SORTING(Field1)', Ref.GetView(false), 'view');
    end;

    [Test]
    procedure CurrentKeyIndexAfterSetCurrentKeyOnSystemId()
    var
        Rec: Record "KVT T";
        Ref: RecordRef;
    begin
        Rec.SetCurrentKey(SystemId);
        Ref.GetTable(Rec);
        Assert.AreEqual(-1, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure IndexAboveTheDeclaredKeys()
    var
        Ref: RecordRef;
        KRef: KeyRef;
    begin
        Ref.Open(Database::"KVT T");
        asserterror Ref.CurrentKeyIndex(3);
        Assert.AreEqual('The KVT T table does not have an active key at index 3.', GetLastErrorText(), 'CurrentKeyIndex');
        asserterror KRef := Ref.KeyIndex(3);
        Assert.AreEqual('Index out of bounds.', GetLastErrorText(), 'KeyIndex');
    end;
}

codeunit 50101 "KVT Reads"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    local procedure Open(var Ref: RecordRef)
    begin
        Ref.Open(Database::"Key");
        Ref.Field(1).SetRange(Database::"KVT S");
        Ref.Field(2).SetRange(2);
    end;

    [Test]
    procedure FieldRefValue()
    var
        Ref: RecordRef;
    begin
        Open(Ref);
        Ref.FindFirst();
        Assert.AreEqual('City,Name', Format(Ref.Field(6).Value), 'SQLIndex');
    end;

    [Test]
    procedure FieldRefFilter()
    var
        Ref: RecordRef;
    begin
        Open(Ref);
        Ref.Field(8).SetRange(false);
        Assert.AreEqual(0, Ref.Count(), 'MaintainSQLIndex');
    end;

    [Test]
    procedure TransferFieldsToAnotherTable()
    var
        KeyRow: Record "Key";
        Copy: Record "KVT Copy";
    begin
        KeyRow.Get(Database::"KVT S", 2);
        Copy.TransferFields(KeyRow);
        Assert.AreEqual('City,Name', Copy.SqlIdx, 'SQLIndex');
    end;
}

codeunit 50102 "KVT Rows"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure SystemIdRowIsEmpty()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"KVT T");
        KeyRow.SetRange("Key", '$systemId');
        Assert.IsTrue(KeyRow.IsEmpty(), 'IsEmpty');
    end;

    [Test]
    procedure SystemIdRowIsNotGot()
    var
        KeyRow: Record "Key";
    begin
        Assert.IsFalse(KeyRow.Get(Database::"KVT T", 3), 'Get');
    end;

    [Test]
    procedure DeclaredNames()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KVT S", 2);
        Assert.AreEqual('Name,City', KeyRow."Key", 'Key');
        Assert.AreEqual('City,Name', KeyRow.SQLIndex, 'SQLIndex');
        KeyRow.Get(Database::"KVT S", 3);
        Assert.AreEqual('"Amount, LCY"', KeyRow."Key", 'quoted Key');
        Assert.AreEqual('"Amount, LCY"', KeyRow.SQLIndex, 'quoted SQLIndex');
    end;

    [Test]
    procedure CrmHasNoSystemIdRow()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"KVT Crm");
        Assert.AreEqual(2, KeyRow.Count(), 'rows');
        KeyRow.Get(Database::"KVT Crm", 1);
        Assert.IsFalse(KeyRow.Clustered, 'primary key');
    end;
}

codeunit 50103 "KVT Unmarked"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure FirstKeyOfATemporaryType()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KVT T");
        Assert.AreEqual(1, Ref.KeyIndex(1).FieldCount(), 'KeyIndex');
        Ref.CurrentKeyIndex(2);
        Assert.AreEqual(2, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure CountOfATableWithoutSuchNames()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"KVT Copy");
        Assert.AreEqual(2, KeyRow.Count(), 'rows');
    end;

}
