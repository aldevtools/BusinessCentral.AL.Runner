// Review round 4 flag neighbor of the wrapper cache gate (assumption partner-login-wrapper-empty-cache): at each
// session's row step the kept cache's setup subscriber reads its Checked latch in the ask of table 130450, a read head
// serves (al-testrun `suite_rows.rs` `ask_left_nothing`); its insert subscriber then writes the cache with no read on the
// runner's 130451 row, so the cache loses the entry's mark. ReadsNothing reads nothing of the cache and runs on the
// served answer: head passes it flagged through the entry (`Steps::before`, the entries `write` gives back); main refuses
// the 130450 read, so it is not run there. Rust test: `a_served_kept_read_is_given_back_after_the_rows_refuse_the_cache`
// (al-testrun `suite_rows_tests.rs`).
codeunit 61580 "NR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61581 "NR Flag Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}
