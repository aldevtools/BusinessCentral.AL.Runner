codeunit 53901 "NP Inserts With Refused Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure MakesSequence()
    begin
        NumberSequence.Insert('NP-INSERTED', 100, 1);
        Commit();
    end;

    [Test]
    procedure RangePastBigIntegerIsRefused()
    var
        Increment: BigInteger;
    begin
        NumberSequence.Insert('NP-BIG', 1, 4000000000000000000L);
        NumberSequence.Range('NP-BIG', 10, Increment);
    end;
}

codeunit 53902 "NP Reads Inserted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsInserted()
    begin
        NumberSequence.Next('NP-INSERTED');
    end;
}
