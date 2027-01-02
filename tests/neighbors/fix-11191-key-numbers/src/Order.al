// Neighbors of the number read on a declared key: a TableType whose read is not measured keeps the position, and a table
// whose Removed row stands where the extensions' order puts it carries the order mark.
table 76460 "LT RKN Ordered"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KA; A) { }
    }
}

table 76461 "LT RKN Crm"
{
    TableType = CRM;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; A; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
    }
}

codeunit 76464 "LT RKN Order"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure Ordered_DeclaredKeyBeforeAnExtensionsRemovedKey()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"LT RKN Ordered");
        RR.CurrentKeyIndex(2);
        Assert.AreEqual(2, RR.CurrentKeyIndex(), 'the key on A');
    end;

    [Test]
    procedure Crm_DeclaredKeyAfterARemovedKey()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"LT RKN Crm", true);
        RR.CurrentKeyIndex(2);
        Assert.AreEqual(2, RR.CurrentKeyIndex(), 'the last declared key');
    end;
}
