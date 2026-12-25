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

    [Test]
    procedure TwoAboveTheDeclaredKeys()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KVT T");
        asserterror Ref.CurrentKeyIndex(4);
        Assert.AreEqual('The KVT T table does not have an active key at index 4.', GetLastErrorText(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure CountWithAnotherClusteredKey()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"KVT Other");
        Assert.AreEqual(3, KeyRow.Count(), 'rows');
    end;

    [Test]
    procedure OtherColumnsOfThePrimaryKey()
    var
        KeyRow: Record "Key";
        Names: Text;
    begin
        KeyRow.SetRange(TableNo, Database::"KVT Other");
        KeyRow.FindSet();
        repeat
            Names += KeyRow."Key" + '|';
        until KeyRow.Next() = 0;
        Assert.AreEqual('Id|Name|$systemId|', Names, 'Key');
    end;

    [Test]
    procedure ClusteredOfTheOtherKeys()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KVT Other", 2);
        Assert.IsTrue(KeyRow.Clustered, 'the key that says true');
        KeyRow.Get(Database::"KVT Copy", 1);
        Assert.IsTrue(KeyRow.Clustered, 'the primary key of a table where no key says true');
    end;

    [Test]
    procedure SumIndexFieldsInTheDeclaredSpelling()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KVT Sum", 3);
        Assert.AreEqual('Amt,Qty', KeyRow.SumIndexFields, 'SumIndexFields');
        Assert.AreEqual('Name,Id', KeyRow."Key", 'Key');
    end;

    [Test]
    procedure ValuesALWroteIntoATemporaryRow()
    var
        TempKey: Record "Key" temporary;
    begin
        TempKey.TableNo := Database::"KVT Crm";
        TempKey."No." := 1;
        TempKey.Insert();
        TempKey.SetRange(Clustered, false);
        TempKey.FindFirst();
        Assert.IsFalse(TempKey.Clustered, 'Clustered');
    end;

    [Test]
    procedure CountWithAQuotedName()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"KVT S");
        Assert.AreEqual(4, KeyRow.Count(), 'rows');
    end;
}

codeunit 50104 "KVT Clustered"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure Named()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KVT Crm", 1);
        Assert.IsFalse(KeyRow.Clustered, 'Clustered');
    end;

    [Test]
    procedure ByFieldRef()
    var
        KeyRow: Record "Key";
        Ref: RecordRef;
        Shown: Text;
    begin
        KeyRow.Get(Database::"KVT Crm", 1);
        Ref.GetTable(KeyRow);
        Shown := Format(Ref.Field(KeyRow.FieldNo(Clustered)).Value, 0, 9);
        Assert.AreEqual('false', Shown, 'Clustered');
    end;

    [Test]
    procedure OfATemporaryCopy()
    var
        KeyRow: Record "Key";
        TempKey: Record "Key" temporary;
    begin
        KeyRow.Get(Database::"KVT Crm", 1);
        TempKey := KeyRow;
        TempKey.Insert();
        Clear(TempKey);
        TempKey.FindFirst();
        Assert.IsFalse(TempKey.Clustered, 'Clustered');
    end;

    [Test]
    procedure ByAFilterOfATemporaryCopy()
    var
        KeyRow: Record "Key";
        TempKey: Record "Key" temporary;
    begin
        KeyRow.Get(Database::"KVT Crm", 1);
        TempKey := KeyRow;
        TempKey.Insert();
        TempKey.SetRange(Clustered, true);
        Assert.IsTrue(TempKey.IsEmpty(), 'IsEmpty');
    end;

    [Test]
    procedure OfATemporaryCopyUnderAnotherNumber()
    var
        KeyRow: Record "Key";
        TempKey: Record "Key" temporary;
    begin
        KeyRow.Get(Database::"KVT Crm", 1);
        TempKey := KeyRow;
        TempKey."No." := 99;
        TempKey.Insert();
        TempKey.FindFirst();
        Assert.IsFalse(TempKey.Clustered, 'Clustered');
    end;

    [Test]
    procedure SqlIndexFilterOfATemporaryCopy()
    var
        KeyRow: Record "Key";
        TempKey: Record "Key" temporary;
        Ref: RecordRef;
    begin
        KeyRow.Get(Database::"KVT S", 2);
        TempKey := KeyRow;
        TempKey.Insert();
        Ref.GetTable(TempKey);
        Ref.Field(6).SetRange('City,Name');
        Assert.AreEqual(1, Ref.Count(), 'rows');
    end;

    [Test]
    procedure SumIndexFieldsInAnotherCase()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KVT Sum", 2);
        Assert.AreEqual('Amt', KeyRow.SumIndexFields, 'SumIndexFields');
    end;

    [Test]
    procedure NameWithAQuote()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KVT Sum", 4);
        Assert.AreEqual('Say "Hi"', KeyRow.SumIndexFields, 'SumIndexFields');
    end;

    [Test]
    procedure AfterTransferFields()
    var
        KeyRow: Record "Key";
        TempKey: Record "Key" temporary;
    begin
        KeyRow.Get(Database::"KVT Crm", 1);
        TempKey.TransferFields(KeyRow, false);
        Assert.IsFalse(TempKey.Clustered, 'Clustered');
    end;

    [Test]
    procedure ByAFilter()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"KVT Crm");
        KeyRow.SetRange(Clustered, true);
        Assert.AreEqual(1, KeyRow.Count(), 'rows');
    end;

    [Test]
    procedure QuotedName()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KVT S", 3);
        Assert.AreEqual('"Amount, LCY"', KeyRow."Key", 'Key');
    end;
}

table 50104 "KVT Other"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
    }
    keys
    {
        key(PK; Id) { }
        key(K2; Name) { Clustered = true; }
    }
}

table 50105 "KVT Sum"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
        field(3; Amt; Decimal) { }
        field(4; Qty; Decimal) { }
        field(5; "Say ""Hi"""; Decimal) { }
    }
    keys
    {
        key(PK; Id) { }
        key(K2; Name) { SumIndexFields = AMT; }
        key(K3; Name, Id) { SumIndexFields = Amt, Qty; }
        key(K4; Id, Name) { SumIndexFields = "Say ""Hi"""; }
    }
}

table 50104 "KVT Sql"
{
    TableType = ExternalSQL;

    fields
    {
        field(1; PK; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; "B,C"; Integer) { }
        field(4; "S,T"; Decimal) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
        key(K2; "B,C") { }
        key(K3; "B,C", PK) { SumIndexFields = AMT, "S,T"; }
        key(K4; aMT) { SumIndexFields = amt; }
    }
}

table 50105 "KVT Exch"
{
    TableType = Exchange;

    fields
    {
        field(1; PK; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; "B,C"; Integer) { }
        field(4; "S,T"; Decimal) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
        key(K2; "B,C") { }
        key(K3; "B,C", PK) { SumIndexFields = AMT, "S,T"; }
        key(K4; aMT) { SumIndexFields = amt; }
    }
}

table 50106 "KVT Graph"
{
    TableType = MicrosoftGraph;

    fields
    {
        field(1; PK; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; "B,C"; Integer) { }
        field(4; "S,T"; Decimal) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
        key(K2; "B,C") { }
        key(K3; "B,C", PK) { SumIndexFields = AMT, "S,T"; }
        key(K4; aMT) { SumIndexFields = amt; }
    }
}

codeunit 50120 "KVT OnPrem Types"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure ExternalSQL_KeyAndSumIndexFieldsLists()
    begin
        AssertKey(Database::"KVT Sql", 2, '"B,C"', '');
        AssertKey(Database::"KVT Sql", 3, '"B,C",PK', 'Amt,"S,T"');
        AssertKey(Database::"KVT Sql", 4, 'Amt', 'Amt');
    end;

    [Test]
    procedure Exchange_KeyAndSumIndexFieldsLists()
    begin
        AssertKey(Database::"KVT Exch", 2, '"B,C"', '');
        AssertKey(Database::"KVT Exch", 3, '"B,C",PK', 'Amt,"S,T"');
        AssertKey(Database::"KVT Exch", 4, 'Amt', 'Amt');
    end;

    [Test]
    procedure MicrosoftGraph_KeyAndSumIndexFieldsLists()
    begin
        AssertKey(Database::"KVT Graph", 2, '"B,C"', '');
        AssertKey(Database::"KVT Graph", 3, '"B,C",PK', 'Amt,"S,T"');
        AssertKey(Database::"KVT Graph", 4, 'Amt', 'Amt');
    end;

    local procedure AssertKey(TableNo: Integer; KeyNo: Integer; ExpectedKey: Text; ExpectedSum: Text)
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(TableNo, KeyNo);
        Assert.AreEqual(ExpectedKey, KeyRow."Key", 'Key');
        Assert.AreEqual(ExpectedSum, KeyRow.SumIndexFields, 'SumIndexFields');
    end;
}
