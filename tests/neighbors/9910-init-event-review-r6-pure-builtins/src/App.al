// Review of PR 9925, round 5, the other side of the session reads: an OnAfterInitialization subscriber calls only pure
// builtins (text, list and record operations of a known table that 151 does not write) and keeps its result in a
// SingleInstance codeunit. The reach is inside the allow-list (login_init.rs): raised, a flagged pass under
// test-session-after-initialization. A test that reads nothing of the raise stays main's clean pass.
codeunit 50150 "IE Pure"
{
    SingleInstance = true;

    var
        Kept: Text;

    procedure KeptText(): Text
    begin
        exit(Kept);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    var
        Parts: List of [Text];
        Part: Text;
    begin
        Parts := 'B;A'.Split(';');
        Parts.Reverse();
        foreach Part in Parts do
            Kept += CopyStr(Part, 1, 1);
        Kept := Kept.Replace('A', 'x');
    end;
}

codeunit 50160 "IE R6 Pure Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Reads what the subscriber kept: raised.
    [Test]
    procedure ReadsWhatThePureSubscriberKept()
    var
        Pure: Codeunit "IE Pure";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('xB', Pure.KeptText(), 'kept');
    end;

    // Reads nothing of the raise.
    [Test]
    procedure ReadsNothing()
    var
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('a', 'a', 'nothing of the raise');
    end;
}

codeunit 50165 "IE Assert"
{
    procedure Equal(Expected: Text; Actual: Text; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}
