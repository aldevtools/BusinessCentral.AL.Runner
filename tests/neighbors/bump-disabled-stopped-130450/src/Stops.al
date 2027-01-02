// A codeunit on runner 130450 that stopped before it changed anything. Its rest sets a key and starts a session whose
// company open can set another one. BC takes back what the tests set, so the readers run. GlobalLanguage(-5) is the stop.

codeunit 50320 "SN Session" { trigger OnRun() begin end; }
codeunit 50321 "SN Company Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    begin
        if CurrentClientType() = ClientType::Background then
            IsolatedStorage.Set('SNOPENED', 'v', DataScope::Module);
    end;
}
codeunit 50322 "SN Stops"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    trigger OnRun() begin end;
    [Test]
    procedure Stops()
    var
        Id: Integer;
    begin
        GlobalLanguage(-5);
        IsolatedStorage.Set('SNKEY', 'v', DataScope::Module);
        StartSession(Id, Codeunit::"SN Session");
    end;
}
codeunit 50323 "SN Reader"
{
    Subtype = Test;
    [Test] procedure KeyOfTheRest() begin if IsolatedStorage.Contains('SNKEY', DataScope::Module) then Error('kept'); end;
    [Test] procedure SequenceNobodyChanged() begin if NumberSequence.Exists('SNSEQ', false) then Error('kept'); end;
}
