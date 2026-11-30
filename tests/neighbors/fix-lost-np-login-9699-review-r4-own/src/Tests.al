// Review round 4 own-effect neighbor of the wrapper cache gate (assumption partner-login-wrapper-empty-cache): at each
// session's row step the kept cache's setup subscriber reads its Checked latch and a database row in the asks of tables
// 130450 and 130451. Only the two rows of the ask's own effect change (al-testrun `suite_rows.rs` `BeforeAsk::own_effect`:
// the setup it caches, and the open transaction by its count of database reads, which the step's own Commit closes), so
// head serves the read: ReadsNothing passes flagged through the entry; main refuses the read, so it is not run there.
// Rust test: `a_runner_table_ask_that_reads_a_kept_global_and_database_rows_writes_the_rows` (al-testrun
// `suite_rows_tests.rs`).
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
