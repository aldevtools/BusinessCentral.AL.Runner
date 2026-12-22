// Review round 3 writes neighbor of the wrapper cache gate (assumption partner-login-wrapper-empty-cache): the runner's
// row inserts reach a kept cache's insert subscriber, which writes its Disabled latch, reading none of its state, before
// its table check on the rows of codeunit 61482 only. The rows of codeunit 61481 write none of it: its test passes on
// both sides. Not measured (wrapper probe W4 measures no event on the runner's rows): head writes the rows and refuses
// the cache from then on (al-testrun `suite_rows::write`), so the test's read of it is refused; main refuses the same
// read, the cache carries the Refused mark there.
codeunit 61480 "NR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61481 "NR Rows First Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}

codeunit 61482 "NR Rows Tests"
{
    Subtype = Test;

    [Test]
    procedure RunnerRowsWriteKeptCache()
    var
        C: Codeunit "NR Rows Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;
}
