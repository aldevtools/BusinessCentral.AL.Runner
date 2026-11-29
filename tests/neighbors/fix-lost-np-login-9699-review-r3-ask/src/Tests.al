// Review round 3 ask neighbor of the wrapper cache gate (assumption partner-login-wrapper-empty-cache): the setup ask of
// the Test Runner's table 130450 at each session's row step reaches a kept cache's setup subscriber, which writes its
// Disabled latch there, reading none of its state and turning nothing on. Not measured (wrapper probe W4 leaves the count
// of these asks to the test runner): head writes the rows and refuses the cache from then on (al-testrun
// `suite_rows::write`), so a test that reads nothing of it passes (ReadsNothing) and AskWritesKeptGlobal's read is
// refused; main refuses the same read, the cache carries the Refused mark there. The shapes whose ask reads the kept
// cache (it stores the value in another codeunit, or flips a global of the cache from it) refuse every unit of the
// session on head and on main, so no test of an app next to them passes and the runs cannot be compared: the Rust tests
// `a_runner_table_ask_that_stores_a_kept_read_elsewhere_and_turns_nothing_on_refuses_the_rows` and
// `a_runner_table_ask_that_flips_a_kept_global_and_turns_nothing_on_refuses_the_rows` (al-testrun `suite_rows_tests.rs`)
// reach them.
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
    procedure AskWritesKeptGlobal()
    var
        C: Codeunit "NR Rows Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;
}
