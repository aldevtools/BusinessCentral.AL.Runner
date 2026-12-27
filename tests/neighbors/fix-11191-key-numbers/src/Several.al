// Several Removed keys before the current key, and two extensions in both path orders. The expected values are the BC cells of
// those names (28.5 and 29.0 alike): N<k>aR = Normal, k Removed keys before A and one after it; T<k>aE = Temporary, A last.
// O1/O2<GL|LG>: two extensions of one app, GL = the one with only a Removed key is first by path, LG = the live one.
table 76470 "LT RKN N0R"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; Z; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KA; A) { }
        key(KZ; Z) { ObsoleteState = Removed; }
    }
}

table 76471 "LT RKN N2aR"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; Z; Integer) { }
        field(4; R1; Integer) { }
        field(5; R2; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(K1; R1) { ObsoleteState = Removed; }
        key(K2; R2) { ObsoleteState = Removed; }
        key(KA; A) { }
        key(KZ; Z) { ObsoleteState = Removed; }
    }
}

table 76472 "LT RKN N5aR"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; Z; Integer) { }
        field(4; R1; Integer) { }
        field(5; R2; Integer) { }
        field(6; R3; Integer) { }
        field(7; R4; Integer) { }
        field(8; R5; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(K1; R1) { ObsoleteState = Removed; }
        key(K2; R2) { ObsoleteState = Removed; }
        key(K3; R3) { ObsoleteState = Removed; }
        key(K4; R4) { ObsoleteState = Removed; }
        key(K5; R5) { ObsoleteState = Removed; }
        key(KA; A) { }
        key(KZ; Z) { ObsoleteState = Removed; }
    }
}

table 76473 "LT RKN T2aE"
{
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(4; R1; Integer) { }
        field(5; R2; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(K1; R1) { ObsoleteState = Removed; }
        key(K2; R2) { ObsoleteState = Removed; }
        key(KA; A) { }
    }
}

table 76480 "LT RKN O1GL"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; X; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; }
        key(KA; A) { }
    }
}

table 76481 "LT RKN O1LG"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; X; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; }
        key(KA; A) { }
    }
}

table 76482 "LT RKN O2GL"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
        key(KA; A) { }
    }
}

table 76483 "LT RKN O2LG"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
        key(KA; A) { }
    }
}

codeunit 76495 "LT RKN Several"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    local procedure Read(TableNo: Integer; Index: Integer): Integer
    var
        RR: RecordRef;
    begin
        RR.Open(TableNo, true);
        RR.CurrentKeyIndex(Index);
        exit(RR.CurrentKeyIndex());
    end;

    [Test]
    procedure N0R()
    begin
        Assert.AreEqual(2, Read(Database::"LT RKN N0R", 2), 'A');
    end;

    [Test]
    procedure N2aR()
    begin
        Assert.AreEqual(4, Read(Database::"LT RKN N2aR", 2), 'A');
    end;

    [Test]
    procedure N5aR()
    begin
        Assert.AreEqual(7, Read(Database::"LT RKN N5aR", 2), 'A');
    end;

    [Test]
    procedure T2aE()
    begin
        Assert.AreEqual(4, Read(Database::"LT RKN T2aE", 2), 'A');
    end;

    [Test]
    procedure O1GL_A()
    begin
        Assert.AreEqual(3, Read(Database::"LT RKN O1GL", 2), 'table key A');
    end;

    [Test]
    procedure O1LG_A()
    begin
        Assert.AreEqual(2, Read(Database::"LT RKN O1LG", 2), 'table key A');
    end;

    [Test]
    procedure O1GL_B()
    begin
        Assert.AreEqual(3, Read(Database::"LT RKN O1GL", 3), 'extension key B');
    end;

    [Test]
    procedure O1LG_B()
    begin
        Assert.AreEqual(4, Read(Database::"LT RKN O1LG", 3), 'extension key B');
    end;

    [Test]
    procedure O2GL_A()
    begin
        Assert.AreEqual(2, Read(Database::"LT RKN O2GL", 2), 'table key A');
    end;

    [Test]
    procedure O2LG_A()
    begin
        Assert.AreEqual(2, Read(Database::"LT RKN O2LG", 2), 'table key A');
    end;

    [Test]
    procedure O2GL_B()
    begin
        Assert.AreEqual(3, Read(Database::"LT RKN O2GL", 3), 'extension key B');
    end;

    [Test]
    procedure O2LG_B()
    begin
        Assert.AreEqual(3, Read(Database::"LT RKN O2LG", 3), 'extension key B');
    end;
}
