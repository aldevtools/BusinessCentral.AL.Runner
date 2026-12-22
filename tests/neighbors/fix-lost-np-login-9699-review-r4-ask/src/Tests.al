// Review round 4 ask neighbor of the wrapper cache gate (assumption partner-login-wrapper-empty-cache): the setup ask of
// the Test Runner's table 130450 at each session's row step reaches a kept cache's setup subscriber, which reads its
// Checked latch there and leaves: it turns nothing on and leaves the session as it found it, so head serves the read
// (al-testrun `suite_rows.rs` `ask_left_nothing`) and AskReadsKeptLatchOnly passes through the entry; main refuses the
// read, the cache carries the Refused mark there. The same ask that besides the read stores the value in another
// codeunit, turns on an event, writes any global, a row or session state, or runs next to a live manual binding refuses
// every unit of the session on head and on main, so no test of an app next to it passes and the runs cannot be compared
// (`tools/compare_junit.py`: no test ran on either side); the Rust test
// `a_runner_table_ask_that_reads_a_kept_global_and_leaves_anything_refuses_the_rows` (al-testrun `suite_rows_tests.rs`)
// reaches each of those shapes.
codeunit 61580 "NR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61581 "NR Ask Tests"
{
    Subtype = Test;

    [Test]
    procedure AskReadsKeptLatchOnly()
    var
        C: Codeunit "NR Rows Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;
}
