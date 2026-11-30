// Review round 2 answer neighbor of the wrapper cache gate (assumption partner-login-wrapper-empty-cache): an answer for the
// Test Runner's table 130450 that may come from a kept cache through another codeunit ("NR Relay" reads the cache in a
// nested event and stores the value in "NR Holder", which "NR Asker" answers from). The setup is asked once per session,
// at the first unit's row step, before any test runs; "NR Relay" reads the cache only after SwitchesRelayOn, so that ask
// reads no kept state and every unit keeps its rows (AnswerAskedBeforeRelayRead). The refused shape, the read inside the
// one ask, refuses every unit of the session on head and on main, so no test of an app next to it passes: the Rust test
// `a_runner_table_answer_from_a_kept_cache_through_another_codeunit_refuses_the_rows` (al-testrun `suite_rows_tests.rs`)
// reaches it.
codeunit 61480 "NR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61481 "NR Answer First Tests"
{
    Subtype = Test;

    // Turns on NR Relay's read of the cache for any later setup ask.
    [Test]
    procedure SwitchesRelayOn()
    var
        H: Codeunit "NR Holder";
    begin
        H.SwitchOn();
    end;
}

codeunit 61482 "NR Rows Tests"
{
    Subtype = Test;

    [Test]
    procedure AnswerAskedBeforeRelayRead()
    var
        C: Codeunit "NR Rows Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;
}
