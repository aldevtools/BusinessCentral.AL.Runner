// A codeunit that stopped before its first change of a store. Its rest sets a key and starts a session, and only the
// company open of that session can draw from a number sequence. So the sequence stays known. GlobalLanguage(-5) is the stop.

codeunit 50300 "SO Session" { trigger OnRun() begin end; }
codeunit 50301 "SO Company Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        N: BigInteger;
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        if NumberSequence.Exists('SOSEQ', false) then
            N := NumberSequence.Next('SOSEQ', false);
    end;
}
codeunit 50302 "SO Stops"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    TestPermissions = Disabled;
    [Test]
    procedure Stops()
    var
        Id: Integer;
    begin
        GlobalLanguage(-5);
        IsolatedStorage.Set('SOKEY', 'v', DataScope::Module);
        StartSession(Id, Codeunit::"SO Session");
    end;
}
// A codeunit each: a refused test holds back the tests after it in its codeunit.
codeunit 50303 "SO Key Reader"
{
    Subtype = Test;
    [Test] procedure KeyOfTheRest() begin if IsolatedStorage.Contains('SOKEY', DataScope::Module) then Error('kept'); end;
}
codeunit 50304 "SO Sequence Reader"
{
    Subtype = Test;
    [Test] procedure SequenceOfTheOpen() begin if NumberSequence.Exists('SOSEQ', false) then Error('kept'); end;
}
