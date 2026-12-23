// Review round 3, HIGH 1: an Insert and a Commit, then an empty AutoRollback test. The next codeunit reads the sequence.
codeunit 53950 "NRB Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Writes()
    begin
        NumberSequence.Insert('NRB-S', 100, 1);
        Commit();
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RollsBack()
    begin

    end;
}

codeunit 53951 "NRB Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsAfterWriter()
    begin
        if NumberSequence.Exists('NRB-S') then;
    end;
}
