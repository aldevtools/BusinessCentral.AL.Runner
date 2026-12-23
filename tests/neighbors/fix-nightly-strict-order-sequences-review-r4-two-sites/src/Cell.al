// Review round 4, HIGH 3: the Insert runs in OnRun and the Commit statement in a test method. Neither the pinned cell
// (both in OnRun) nor the probed one (both in one test method): the later reader keeps main's answer.
codeunit 53930 "NR4C Inserts In OnRun"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        NumberSequence.Insert('NR4C-S', 100, 1);
    end;

    [Test]
    procedure CommitsInTest()
    begin
        Commit();
    end;
}

codeunit 53931 "NR4C Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsAfterWriter()
    begin
        if NumberSequence.Next('NR4C-S') <> 100 then
            Error('wrong');
    end;
}
