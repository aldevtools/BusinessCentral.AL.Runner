// Review round 3, HIGH 1: an Insert, a Commit, then the test fails. The next codeunit reads the sequence.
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
        Error('x');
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

// A test that passes on both sides, so that the two runs are compared.
codeunit 53940 "NRB Bystander"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Passes()
    begin
    end;
}
