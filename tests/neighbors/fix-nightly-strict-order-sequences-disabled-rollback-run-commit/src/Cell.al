// Review round 3, HIGH 1: an Insert that the commit of a guarded Codeunit.Run kept, not a Commit statement. The next codeunit reads the sequence.
codeunit 53950 "NRB Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Writes()
    begin
        if Codeunit.Run(Codeunit::"NRB Helper") then;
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

codeunit 53952 "NRB Helper"
{
    trigger OnRun()
    begin
        NumberSequence.Insert('NRB-S', 100, 1);
    end;
}
