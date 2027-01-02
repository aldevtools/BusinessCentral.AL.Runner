//! A codeunit whose partner login left isolated storage that the earlier logins may have left otherwise (al-runner issue
//! 10624, al-vm `login_left_storage.rs`): it runs, and a read of what is unsure is refused. Every codeunit here uses
//! isolated storage in its reach.

use crate::partner_login_later_branch::run_body;
use al_testrun::Outcome;
use al_testrun::runtime::RunOptions;

/// A login that an unlisted call (`login_touched.rs`) decides.
const UNLISTED: &str = "if Session.GetExecutionContext() <> ExecutionContext::Normal then exit;
    IsolatedStorage.Set('Stage', 'login');";

/// A call of the test that is in its reach and does not run.
const NO_READ: &str = "if N = 1 then IsolatedStorage.Get('Stage', T);";

fn outcome(login: &str, test: &str) -> Outcome {
    let rt = run_body("", "", login, &format!("{NO_READ} {test}"), &RunOptions::default());
    let [result] = rt.results() else {
        panic!("one test: {}", rt.results().len());
    };
    result.outcome.clone()
}

fn assert_refused(login: &str, test: &str, text: &str) {
    let got = outcome(login, test);
    assert!(
        matches!(&got, Outcome::NotRun(why) if why.contains(text)),
        "{login}\n{test}\n{got:?}"
    );
}

const UNSURE: &str = "a read of isolated storage after a login subscriber of a dependency app changed it";

#[test]
fn a_test_that_reads_no_key_runs() {
    assert_eq!(outcome(UNLISTED, "if 1 + 1 <> 2 then Error('sum');"), Outcome::Pass);
}

#[test]
fn a_read_of_any_key_in_any_scope_is_refused() {
    for read in [
        "IsolatedStorage.Get('Stage', T);",
        "if IsolatedStorage.Contains('Never') then;",
        "if IsolatedStorage.Delete('Stage') then;",
        "if IsolatedStorage.Get('St' + Format(N), DataScope::User, T) then;",
        "if IsolatedStorage.Contains('Stage', DataScope::Company) then;",
        "if IsolatedStorage.Contains('Stage', DataScope::CompanyAndUser) then;",
        "T := Pub.Stage();",
    ] {
        assert_refused(UNLISTED, read, UNSURE);
    }
}

#[test]
fn a_key_the_test_wrote_is_read() {
    let test = "IsolatedStorage.Set('Mine', 'x'); IsolatedStorage.Get('Mine', T); if T <> 'x' then Error(T);
        IsolatedStorage.Delete('Mine'); if IsolatedStorage.Contains('Mine') then Error('there');";
    assert_eq!(outcome(UNLISTED, test), Outcome::Pass);
}

#[test]
fn a_key_whose_write_was_taken_back_is_refused() {
    let test = "Commit(); asserterror begin IsolatedStorage.Set('Stage', 'x'); Error('back'); end;
        if IsolatedStorage.Contains('Stage') then;";
    assert_refused(UNLISTED, test, UNSURE);
}

/// A login that counts refuses at the read too, and its codeunit runs without one.
#[test]
fn a_login_that_counts_its_logins() {
    let login = "if IsolatedStorage.Get('Stage', T) then; IsolatedStorage.Set('Stage', T + 'x');";
    assert_eq!(outcome(login, ""), Outcome::Pass);
    assert_refused(login, "T := Pub.Stage();", UNSURE);
}

/// A row that only a login without a client writes is there on BC: its table refuses.
#[test]
fn a_table_that_another_login_writes() {
    let login = "if not GuiAllowed() then begin R.K := 'LOG'; if R.Insert() then; end;
        IsolatedStorage.Set('Stage', Format(SessionId()));";
    assert_refused(login, "if R.Get('LOG') then Error('there');", "Row");
}

/// The binding may hang on what an earlier login stored.
#[test]
fn a_binding_of_a_login_that_read_storage() {
    let login = "if IsolatedStorage.Contains('Other') then; H.Bind();
        if Session.GetExecutionContext() = ExecutionContext::Normal then IsolatedStorage.Set('Stage', 'login');";
    assert_refused(login, "if Pub.Raise() = '' then Error('not bound');", "not pinned");
}
