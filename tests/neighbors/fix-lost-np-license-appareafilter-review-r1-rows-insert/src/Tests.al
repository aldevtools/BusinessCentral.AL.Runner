// Review round 1 of PR 9727, H2: the cache read by an insert subscriber on the Test Runner's rows. Main's refusal of the unit's rows.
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

codeunit 61532 "NL Rows Tests B"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothingB()
    begin
    end;
}
