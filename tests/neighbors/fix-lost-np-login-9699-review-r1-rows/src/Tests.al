// Review round 1 rows neighbor of the wrapper cache gate (assumption partner-login-wrapper-empty-cache): a kept cache whose
// own setup subscriber turns on an event of the Test Runner's table 130450 without reading its state. The runner's rows are
// written on that answer as on main (al-testrun `suite_rows::write` refuses only an answer read from the kept state; that
// shape is refused at the same step on main too, so no app can compare it: Rust tests in `suite_rows_tests.rs`).
codeunit 61480 "NR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61481 "NR Rows Tests"
{
    Subtype = Test;

    [Test]
    procedure AnswersRunnerTableWithoutState()
    var
        C: Codeunit "NR Rows Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}
