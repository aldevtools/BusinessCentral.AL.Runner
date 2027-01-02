// Which answers of a table with TableType = Temporary rest on the rule that it has no SystemId key: only those that reach
// that key carry the mark. The last test is the control, a table of another TableType.
codeunit 76441 "LT RKN Marks"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure Temp_KeyIndexOne()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"LT RKN TempNone");
        Assert.AreEqual(1, RR.KeyIndex(1).FieldCount(), 'fields of the first key');
    end;

    [Test]
    procedure Temp_SelectAndReadAKeyBeforeTheLast()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"LT RKN TempNone");
        RR.CurrentKeyIndex(1);
        Assert.AreEqual(1, RR.CurrentKeyIndex(), 'the first key');
    end;

    [Test]
    procedure Temp_KeyCount()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"LT RKN TempNone");
        Assert.AreEqual(2, RR.KeyCount(), 'declared keys only');
    end;

    [Test]
    procedure Temp_KeyIndexPastTheLast()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"LT RKN TempNone");
        asserterror RR.KeyIndex(3);
    end;

    [Test]
    procedure Temp_SelectPastTheLast()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"LT RKN TempNone");
        asserterror RR.CurrentKeyIndex(3);
    end;

    [Test]
    procedure Temp_SystemIdCurrent()
    var
        Row: Record "LT RKN TempNone";
        RR: RecordRef;
    begin
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Assert.AreEqual(-1, RR.CurrentKeyIndex(), 'no SystemId key');
    end;

    [Test]
    procedure Temp_KeyRows()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"LT RKN TempNone");
        Assert.AreEqual(2, KeyRow.Count(), 'rows of the declared keys');
    end;

    [Test]
    procedure Temp_KeyRowsFilteredToTheSystemIdKey()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"LT RKN TempNone");
        KeyRow.SetRange("Key", '$systemId');
        Assert.AreEqual(true, KeyRow.IsEmpty(), 'no row');
    end;

    [Test]
    procedure Temp_FirstKeyRow()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"LT RKN TempNone", 1);
        Assert.AreEqual(1, KeyRow."No.", 'the first row');
    end;

    [Test]
    procedure Normal_KeyCountAndRows()
    var
        KeyRow: Record "Key";
        RR: RecordRef;
    begin
        RR.Open(Database::"LT RKN None");
        KeyRow.SetRange(TableNo, Database::"LT RKN None");
        Assert.AreEqual(RR.KeyCount(), KeyRow.Count(), 'declared keys and the SystemId key');
    end;
}
