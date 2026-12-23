// Review round 3, HIGH 1: the pin: OnRun inserts and commits, the test only runs. The next codeunit reads the sequence.
codeunit 53950 "NRB Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        NumberSequence.Insert('NRB-S', 100, 1);
        Commit();
    end;

    [Test]
    procedure OnlyRuns()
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
        if NumberSequence.Next('NRB-S') <> 100 then
            Error('wrong');
    end;
}
