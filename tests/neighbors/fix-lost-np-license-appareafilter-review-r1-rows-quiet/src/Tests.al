// Review round 1 of PR 9727, H2: the cache read in the setup ask of the Test Runner's tables, which turns nothing on and leaves nothing (no stand-in backup here). Served: the base's rule for every entry of `partner_login::ROW_STEP_KEPT`.
codeunit 61530 "NL Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61531 "NL Rows Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsCache()
    var
        C: Codeunit "NL Untouched";
    begin
        if C.State() <> 'No,No,Yes,0' then
            Error('state %1', C.State());
    end;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}
