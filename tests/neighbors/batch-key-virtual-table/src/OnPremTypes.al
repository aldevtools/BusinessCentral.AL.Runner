// Key and SumIndexFields lists of the table types only a Target = OnPrem app may use (BC cells: corpus PR 2781).
table 50140 "KP OnPrem Sql"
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

table 50141 "KP OnPrem Exch"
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

table 50142 "KP OnPrem Graph"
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

codeunit 50140 "KP OnPrem Types"
{
    Subtype = Test;

    var
        Assert: Codeunit "KP Assert";

    [Test]
    procedure ExternalSQL_KeyAndSumIndexFieldsLists()
    begin
        AssertKey(Database::"KP OnPrem Sql", 2, '"B,C"', '');
        AssertKey(Database::"KP OnPrem Sql", 3, '"B,C",PK', 'Amt,"S,T"');
        AssertKey(Database::"KP OnPrem Sql", 4, 'Amt', 'Amt');
    end;

    [Test]
    procedure Exchange_KeyAndSumIndexFieldsLists()
    begin
        AssertKey(Database::"KP OnPrem Exch", 2, '"B,C"', '');
        AssertKey(Database::"KP OnPrem Exch", 3, '"B,C",PK', 'Amt,"S,T"');
        AssertKey(Database::"KP OnPrem Exch", 4, 'Amt', 'Amt');
    end;

    [Test]
    procedure MicrosoftGraph_KeyAndSumIndexFieldsLists()
    begin
        AssertKey(Database::"KP OnPrem Graph", 2, '"B,C"', '');
        AssertKey(Database::"KP OnPrem Graph", 3, '"B,C",PK', 'Amt,"S,T"');
        AssertKey(Database::"KP OnPrem Graph", 4, 'Amt', 'Amt');
    end;

    [Test]
    procedure ExternalSQL_NoSystemIdKey()
    var
        KeyRow: Record "Key";
        TempRec: Record "KP OnPrem Sql" temporary;
        Ref: RecordRef;
    begin
        KeyRow.SetRange(TableNo, Database::"KP OnPrem Sql");
        Assert.AreEqual(4, KeyRow.Count(), 'rows');
        if KeyRow.Get(Database::"KP OnPrem Sql", 5) then
            Error('a SystemId row');
        Ref.GetTable(TempRec);
        Assert.AreEqual(4, Ref.KeyCount(), 'KeyCount');
        asserterror Ref.CurrentKeyIndex(5);
        Assert.AreEqual('DB:KeyNotFound', GetLastErrorCode(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure Exchange_NoSystemIdKey()
    var
        KeyRow: Record "Key";
        TempRec: Record "KP OnPrem Exch" temporary;
        Ref: RecordRef;
    begin
        KeyRow.SetRange(TableNo, Database::"KP OnPrem Exch");
        Assert.AreEqual(4, KeyRow.Count(), 'rows');
        if KeyRow.Get(Database::"KP OnPrem Exch", 5) then
            Error('a SystemId row');
        Ref.GetTable(TempRec);
        Assert.AreEqual(4, Ref.KeyCount(), 'KeyCount');
        asserterror Ref.CurrentKeyIndex(5);
        Assert.AreEqual('DB:KeyNotFound', GetLastErrorCode(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure MicrosoftGraph_NoSystemIdKey()
    var
        KeyRow: Record "Key";
        TempRec: Record "KP OnPrem Graph" temporary;
        Ref: RecordRef;
    begin
        KeyRow.SetRange(TableNo, Database::"KP OnPrem Graph");
        Assert.AreEqual(4, KeyRow.Count(), 'rows');
        if KeyRow.Get(Database::"KP OnPrem Graph", 5) then
            Error('a SystemId row');
        Ref.GetTable(TempRec);
        Assert.AreEqual(4, Ref.KeyCount(), 'KeyCount');
        asserterror Ref.CurrentKeyIndex(5);
        Assert.AreEqual('DB:KeyNotFound', GetLastErrorCode(), 'CurrentKeyIndex');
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
