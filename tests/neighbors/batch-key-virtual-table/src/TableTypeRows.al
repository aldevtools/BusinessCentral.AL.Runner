// Rows of the Key table and the keys a RecordRef counts in a table of each TableType other than Normal: a name with a double
// quote, SQLIndex, MaintainSQLIndex, the primary key's Clustered value, a Removed key and no SystemId key (BC cells: corpus
// PR 2781, "LT Key OnPrem Rows").

table 50144 "KP Rows Crm"
{
    TableType = CRM;

    fields
    {
        field(1; PK; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; "B,C"; Integer) { }
        field(4; "Say ""Hi"""; Decimal) { }
        field(5; "Q""x,y"; Decimal) { }
    }

    keys
    {
        key(PK; PK) { }
        key(K2; Amt) { ObsoleteState = Removed; }
        key(K3; "Say ""Hi""") { SumIndexFields = "say ""hi"""; SQLIndex = "SAY ""HI"""; }
        key(K4; "B,C", PK) { SumIndexFields = "q""X,y", AMT; SQLIndex = "b,c", pk; Clustered = true; }
        key(K5; Amt, PK) { MaintainSQLIndex = false; SQLIndex = Amt; }
    }
}

table 50145 "KP Rows Cds"
{
    TableType = CDS;

    fields
    {
        field(1; PK; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; "B,C"; Integer) { }
        field(4; "Say ""Hi"""; Decimal) { }
        field(5; "Q""x,y"; Decimal) { }
    }

    keys
    {
        key(PK; PK) { }
        key(K2; Amt) { ObsoleteState = Removed; }
        key(K3; "Say ""Hi""") { SumIndexFields = "say ""hi"""; SQLIndex = "SAY ""HI"""; }
        key(K4; "B,C", PK) { SumIndexFields = "q""X,y", AMT; SQLIndex = "b,c", pk; Clustered = true; }
        key(K5; Amt, PK) { MaintainSQLIndex = false; SQLIndex = Amt; }
    }
}

table 50146 "KP Rows Sql"
{
    TableType = ExternalSQL;

    fields
    {
        field(1; PK; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; "B,C"; Integer) { }
        field(4; "Say ""Hi"""; Decimal) { }
        field(5; "Q""x,y"; Decimal) { }
    }

    keys
    {
        key(PK; PK) { }
        key(K2; Amt) { ObsoleteState = Removed; }
        key(K3; "Say ""Hi""") { SumIndexFields = "say ""hi"""; SQLIndex = "SAY ""HI"""; }
        key(K4; "B,C", PK) { SumIndexFields = "q""X,y", AMT; SQLIndex = "b,c", pk; Clustered = true; }
        key(K5; Amt, PK) { MaintainSQLIndex = false; SQLIndex = Amt; }
    }
}

table 50147 "KP Rows Exch"
{
    TableType = Exchange;

    fields
    {
        field(1; PK; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; "B,C"; Integer) { }
        field(4; "Say ""Hi"""; Decimal) { }
        field(5; "Q""x,y"; Decimal) { }
    }

    keys
    {
        key(PK; PK) { }
        key(K2; Amt) { ObsoleteState = Removed; }
        key(K3; "Say ""Hi""") { SumIndexFields = "say ""hi"""; SQLIndex = "SAY ""HI"""; }
        key(K4; "B,C", PK) { SumIndexFields = "q""X,y", AMT; SQLIndex = "b,c", pk; Clustered = true; }
        key(K5; Amt, PK) { MaintainSQLIndex = false; SQLIndex = Amt; }
    }
}

table 50148 "KP Rows Graph"
{
    TableType = MicrosoftGraph;

    fields
    {
        field(1; PK; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; "B,C"; Integer) { }
        field(4; "Say ""Hi"""; Decimal) { }
        field(5; "Q""x,y"; Decimal) { }
    }

    keys
    {
        key(PK; PK) { }
        key(K2; Amt) { ObsoleteState = Removed; }
        key(K3; "Say ""Hi""") { SumIndexFields = "say ""hi"""; SQLIndex = "SAY ""HI"""; }
        key(K4; "B,C", PK) { SumIndexFields = "q""X,y", AMT; SQLIndex = "b,c", pk; Clustered = true; }
        key(K5; Amt, PK) { MaintainSQLIndex = false; SQLIndex = Amt; }
    }
}

table 50149 "KP Rows Tmp"
{
    TableType = Temporary;

    fields
    {
        field(1; PK; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; "B,C"; Integer) { }
        field(4; "Say ""Hi"""; Decimal) { }
        field(5; "Q""x,y"; Decimal) { }
    }

    keys
    {
        key(PK; PK) { }
        key(K2; Amt) { ObsoleteState = Removed; }
        key(K3; "Say ""Hi""") { SumIndexFields = "say ""hi"""; SQLIndex = "SAY ""HI"""; }
        key(K4; "B,C", PK) { SumIndexFields = "q""X,y", AMT; SQLIndex = "b,c", pk; Clustered = true; }
        key(K5; Amt, PK) { MaintainSQLIndex = false; SQLIndex = Amt; }
    }
}

codeunit 50143 "KP Rows Per TableType"
{
    Subtype = Test;

    var
        Assert: Codeunit "KP Assert";

    [Test]
    procedure Crm_Rows()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, 50144);
        Assert.AreEqual(5, KeyRow.Count(), 'rows');
        AssertRow(50144, 1, 'PK', '', '', true, false);
        AssertRow(50144, 3, 'Say "Hi"', 'Say "Hi"', 'Say "Hi"', true, false);
        AssertRow(50144, 4, '"B,C",PK', '"Q"x,y",Amt', '"B,C",PK', true, true);
        AssertRow(50144, 5, 'Amt,PK', '', '', false, false);
        KeyRow.Get(50144, 2);
        Assert.AreEqual('Removed', Format(KeyRow.ObsoleteState), 'state');
        if KeyRow.Get(50144, 6) then
            Error('a SystemId row');
    end;

    [Test]
    procedure Crm_Ref()
    var
        TempRec: Record "KP Rows Crm" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(TempRec);
        Assert.AreEqual(4, Ref.KeyCount(), 'KeyCount');
        Assert.AreEqual('Say "Hi"', Ref.KeyIndex(2).FieldIndex(1).Name(), 'KeyIndex');
        asserterror Ref.CurrentKeyIndex(5);
        Assert.AreEqual('AL:IndexOutOfRange', GetLastErrorCode(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure Cds_Rows()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, 50145);
        Assert.AreEqual(5, KeyRow.Count(), 'rows');
        AssertRow(50145, 1, 'PK', '', '', true, false);
        AssertRow(50145, 3, 'Say "Hi"', 'Say "Hi"', 'Say "Hi"', true, false);
        AssertRow(50145, 4, '"B,C",PK', '"Q"x,y",Amt', '"B,C",PK', true, true);
        AssertRow(50145, 5, 'Amt,PK', '', '', false, false);
        KeyRow.Get(50145, 2);
        Assert.AreEqual('Removed', Format(KeyRow.ObsoleteState), 'state');
        if KeyRow.Get(50145, 6) then
            Error('a SystemId row');
    end;

    [Test]
    procedure Cds_Ref()
    var
        TempRec: Record "KP Rows Cds" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(TempRec);
        Assert.AreEqual(4, Ref.KeyCount(), 'KeyCount');
        Assert.AreEqual('Say "Hi"', Ref.KeyIndex(2).FieldIndex(1).Name(), 'KeyIndex');
        asserterror Ref.CurrentKeyIndex(5);
        Assert.AreEqual('AL:IndexOutOfRange', GetLastErrorCode(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure Sql_Rows()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, 50146);
        Assert.AreEqual(5, KeyRow.Count(), 'rows');
        AssertRow(50146, 1, 'PK', '', '', true, false);
        AssertRow(50146, 3, 'Say "Hi"', 'Say "Hi"', 'Say "Hi"', true, false);
        AssertRow(50146, 4, '"B,C",PK', '"Q"x,y",Amt', '"B,C",PK', true, true);
        AssertRow(50146, 5, 'Amt,PK', '', '', false, false);
        KeyRow.Get(50146, 2);
        Assert.AreEqual('Removed', Format(KeyRow.ObsoleteState), 'state');
        if KeyRow.Get(50146, 6) then
            Error('a SystemId row');
    end;

    [Test]
    procedure Sql_Ref()
    var
        TempRec: Record "KP Rows Sql" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(TempRec);
        Assert.AreEqual(4, Ref.KeyCount(), 'KeyCount');
        Assert.AreEqual('Say "Hi"', Ref.KeyIndex(2).FieldIndex(1).Name(), 'KeyIndex');
        asserterror Ref.CurrentKeyIndex(5);
        Assert.AreEqual('AL:IndexOutOfRange', GetLastErrorCode(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure Exch_Rows()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, 50147);
        Assert.AreEqual(5, KeyRow.Count(), 'rows');
        AssertRow(50147, 1, 'PK', '', '', true, false);
        AssertRow(50147, 3, 'Say "Hi"', 'Say "Hi"', 'Say "Hi"', true, false);
        AssertRow(50147, 4, '"B,C",PK', '"Q"x,y",Amt', '"B,C",PK', true, true);
        AssertRow(50147, 5, 'Amt,PK', '', '', false, false);
        KeyRow.Get(50147, 2);
        Assert.AreEqual('Removed', Format(KeyRow.ObsoleteState), 'state');
        if KeyRow.Get(50147, 6) then
            Error('a SystemId row');
    end;

    [Test]
    procedure Exch_Ref()
    var
        TempRec: Record "KP Rows Exch" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(TempRec);
        Assert.AreEqual(4, Ref.KeyCount(), 'KeyCount');
        Assert.AreEqual('Say "Hi"', Ref.KeyIndex(2).FieldIndex(1).Name(), 'KeyIndex');
        asserterror Ref.CurrentKeyIndex(5);
        Assert.AreEqual('AL:IndexOutOfRange', GetLastErrorCode(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure Graph_Rows()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, 50148);
        Assert.AreEqual(5, KeyRow.Count(), 'rows');
        AssertRow(50148, 1, 'PK', '', '', true, false);
        AssertRow(50148, 3, 'Say "Hi"', 'Say "Hi"', 'Say "Hi"', true, false);
        AssertRow(50148, 4, '"B,C",PK', '"Q"x,y",Amt', '"B,C",PK', true, true);
        AssertRow(50148, 5, 'Amt,PK', '', '', false, false);
        KeyRow.Get(50148, 2);
        Assert.AreEqual('Removed', Format(KeyRow.ObsoleteState), 'state');
        if KeyRow.Get(50148, 6) then
            Error('a SystemId row');
    end;

    [Test]
    procedure Graph_Ref()
    var
        TempRec: Record "KP Rows Graph" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(TempRec);
        Assert.AreEqual(4, Ref.KeyCount(), 'KeyCount');
        Assert.AreEqual('Say "Hi"', Ref.KeyIndex(2).FieldIndex(1).Name(), 'KeyIndex');
        asserterror Ref.CurrentKeyIndex(5);
        Assert.AreEqual('AL:IndexOutOfRange', GetLastErrorCode(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure Tmp_Rows()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, 50149);
        Assert.AreEqual(5, KeyRow.Count(), 'rows');
        AssertRow(50149, 1, 'PK', '', '', true, false);
        AssertRow(50149, 3, 'Say "Hi"', 'Say "Hi"', 'Say "Hi"', true, false);
        AssertRow(50149, 4, '"B,C",PK', '"Q"x,y",Amt', '"B,C",PK', true, true);
        AssertRow(50149, 5, 'Amt,PK', '', '', false, false);
        KeyRow.Get(50149, 2);
        Assert.AreEqual('Removed', Format(KeyRow.ObsoleteState), 'state');
        if KeyRow.Get(50149, 6) then
            Error('a SystemId row');
    end;

    [Test]
    procedure Tmp_Ref()
    var
        TempRec: Record "KP Rows Tmp";
        Ref: RecordRef;
    begin
        Ref.GetTable(TempRec);
        Assert.AreEqual(4, Ref.KeyCount(), 'KeyCount');
        Assert.AreEqual('Say "Hi"', Ref.KeyIndex(2).FieldIndex(1).Name(), 'KeyIndex');
        asserterror Ref.CurrentKeyIndex(5);
        Assert.AreEqual('AL:IndexOutOfRange', GetLastErrorCode(), 'CurrentKeyIndex');
    end;

    local procedure AssertRow(TableNo: Integer; KeyNo: Integer; ExpectedKey: Text; ExpectedSum: Text; ExpectedSql: Text; Maintained: Boolean; IsClustered: Boolean)
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(TableNo, KeyNo);
        Assert.AreEqual(ExpectedKey, KeyRow."Key", 'Key');
        Assert.AreEqual(ExpectedSum, KeyRow.SumIndexFields, 'SumIndexFields');
        Assert.AreEqual(ExpectedSql, KeyRow.SQLIndex, 'SQLIndex');
        Assert.AreEqual(Maintained, KeyRow.MaintainSQLIndex, 'MaintainSQLIndex');
        Assert.AreEqual(IsClustered, KeyRow.Clustered, 'Clustered');
    end;
}
