// Corpus PR 1662 cell D3: a cache of a partner dependency app filled in the setup ask of the partner login's write, then
// +10 by a login subscriber of the app under test, which runs after the partner ones (LsLoginSubscriberTests.al).
codeunit 60986 "LS Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        B: Codeunit "LSP Bumped Cache";
    begin
        B.Add10();
    end;
}

codeunit 60981 "LS Later Tests"
{
    Subtype = Test;

    [Test]
    procedure BumpedCacheAddedByLoginOfAppUnderTest()
    var
        B: Codeunit "LSP Bumped Cache";
    begin
        // corpus PR 1662 cell D3: 11
        if B.Count() <> 11 then
            Error('bumped cache: %1', B.Count());
    end;
}

codeunit 60980 "LS Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}
