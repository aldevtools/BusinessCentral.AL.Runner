//! A codeunit whose partner login left isolated storage that the earlier logins may have left otherwise (al-runner issue
//! 10624, al-vm `login_left_storage.rs`): it runs, and a read of what is unsure is refused. Every codeunit here uses
//! isolated storage in its reach.

use crate::partner_login_later_branch::{run_body, run_codeunit};
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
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

/// What the second test of a codeunit answers when it reads the key the login writes, which the first test wrote.
fn next_test(properties: &str, opts: &RunOptions) -> Outcome {
    let codeunit = format!(
        "Subtype = Test; {properties}
        [Test] procedure A1() begin IsolatedStorage.Set('Stage', 'x'); end;
        [Test] procedure A2() var T: Text; begin if IsolatedStorage.Get('Stage', T) then; end;"
    );
    let rt = run_codeunit("", "", UNLISTED, &codeunit, opts);
    let [first, second] = rt.results() else {
        panic!("two tests: {}", rt.results().len());
    };
    assert_eq!(first.outcome, Outcome::Pass);
    second.outcome.clone()
}

#[test]
fn the_next_test_reads_a_key_only_where_the_write_stays() {
    let refused = |got: Outcome| matches!(&got, Outcome::NotRun(why) if why.contains(UNSURE));
    // TestIsolation Codeunit, the default, keeps the write.
    assert_eq!(next_test("", &RunOptions::default()), Outcome::Pass);
    let taken_back = RunOptions {
        isolation: Some(TestIsolation::Function),
        ..RunOptions::default()
    };
    assert!(refused(next_test("", &taken_back)));
    // The hub's Function isolation puts the login's value over the key: that value is unsure too.
    let hub = RunOptions {
        required_isolation: true,
        strict_order: true,
        ..RunOptions::default()
    };
    assert!(refused(next_test("RequiredTestIsolation = Function;", &hub)));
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

/// No login these runs make reaches the tenth, but the login code names the table it then writes.
#[test]
fn a_table_that_only_an_unseen_login_writes() {
    let login =
        "if IsolatedStorage.Get('Count', T) then Evaluate(N, T); N += 1; IsolatedStorage.Set('Count', Format(N));
        if N >= 10 then begin R.K := 'TEN'; if R.Insert() then; end;";
    assert_refused(login, "if R.Get('TEN') then Error('there');", "table Row");
}

/// A row an unseen login wrote through a RecordRef is not detected, so no pass of such a codeunit is a clean one.
#[test]
fn every_test_of_the_codeunit_is_marked() {
    let rt = run_body("", "", UNLISTED, NO_READ, &RunOptions::default());
    let ids: Vec<_> = rt.results()[0].assumptions.iter().map(|a| a.info().id).collect();
    assert_eq!(ids, ["partner-login-isolated-storage"]);
}

/// What only a later login leaves, each read by a test that reads no key (`partner_login_later_branch.rs` has the same
/// shapes behind the read of a key).
#[test]
fn what_else_a_later_login_leaves_is_refused_by_itself() {
    let shapes = [
        (
            "R.K := 'NEW'; if R.Insert() then;",
            "if not R.Get('NEW') then Error('no row');",
        ),
        ("H.Bind();", "if Pub.Raise() <> 'x' then Error('not bound');"),
        (
            "R.FilterGroup(1); R.SetRange(V, 1); R.FilterGroup(0);",
            "R.FilterGroup(1); if R.GetFilter(V) <> '1' then Error('no filter');",
        ),
        ("Randomize(5);", "N := Random(10);"),
    ];
    let ran: Vec<_> = shapes
        .into_iter()
        .filter_map(|(later, test)| {
            let login = format!(
                "if IsolatedStorage.Contains('Init') then begin {later} end else IsolatedStorage.Set('Init', '1');"
            );
            let got = outcome(&login, test);
            let by_itself = matches!(&got, Outcome::NotRun(why) if !why.contains(UNSURE));
            (!by_itself).then(|| format!("{later}: {got:?}"))
        })
        .collect();
    assert_eq!(ran, Vec::<String>::new());
}

/// `body` in a codeunit that reads no key, beside the test app objects `objects`, is refused by another rule than the one
/// of the read.
fn assert_refused_without_a_read(objects: &str, login: &str, body: &str) {
    let rt = run_body("", objects, login, &format!("{NO_READ} {body}"), &RunOptions::default());
    let [result] = rt.results() else {
        panic!("one test: {}", rt.results().len());
    };
    assert!(
        matches!(&result.outcome, Outcome::NotRun(why) if !why.contains(UNSURE)),
        "{login}\n{body}\n{:?}",
        result.outcome
    );
}

#[test]
fn a_modified_row_work_date_or_language_of_a_later_login_is_refused_by_itself() {
    let later = |later: &str| {
        format!("if IsolatedStorage.Contains('Init') then begin {later} end else IsolatedStorage.Set('Init', '1');")
    };
    let row = "codeunit 60950 Inst { Subtype = Install;
        trigger OnInstallAppPerCompany() var R: Record Row; begin R.K := 'OLD'; R.Insert(); end; }";
    assert_refused_without_a_read(
        row,
        &format!("if R.Get('OLD') then begin {} end;", later("R.V := 1; R.Modify();")),
        "R.Get('OLD'); if R.V <> 1 then Error('V %1', R.V);",
    );
    assert_refused_without_a_read("", &later("WorkDate(20200101D);"), "if WorkDate() = 0D then;");
    assert_refused_without_a_read("", &later("GlobalLanguage(1030);"), "if GlobalLanguage() = 0 then;");
}

/// The app under test counts the logins in a table, by its rows or by its AutoIncrement key.
#[test]
fn a_count_of_the_app_under_test_refuses_its_table() {
    for (fields, count, used) in [
        (
            "field(1; No; Integer) { } field(2; V; Integer) { }",
            "if not C.Get(1) then begin C.No := 1; C.Insert(); end; C.V += 1; C.Modify();",
            "if C.Get(1) then;",
        ),
        (
            "field(1; No; Integer) { AutoIncrement = true; }",
            "C.Insert(); C.Delete();",
            "C.Insert();",
        ),
    ] {
        let objects = format!(
            "table 60960 Cnt {{ fields {{ {fields} }} }}
            codeunit 60950 Own {{
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
                local procedure L() var C: Record Cnt; begin {count} end; }}
            codeunit 60961 Uses {{ trigger OnRun() var C: Record Cnt; begin {used} end; }}"
        );
        assert_refused_without_a_read(&objects, "IsolatedStorage.Set('Fixed', '1');", "Codeunit.Run(60961);");
    }
}

#[test]
fn what_else_of_the_session_an_unsure_codeunit_meets() {
    let global = "codeunit 60910 G { SingleInstance = true; var V: Text; procedure S(X: Text) begin V := X; end;
            procedure Get(): Text begin exit(V); end; }
        codeunit 60911 Fill { trigger OnRun() var G: Codeunit G; T: Text; begin if IsolatedStorage.Get('K', T) then; G.S('x' + T); end; }
        codeunit 60912 Use { trigger OnRun() var G: Codeunit G; begin if G.Get() = '' then Error('empty'); end; }";
    let reader =
        "codeunit 60913 Reader { trigger OnRun() var T: Text; begin if IsolatedStorage.Get('Stage', T) then; end; }";
    let session = format!(
        "{reader} codeunit 60914 Starts {{ trigger OnRun() var S: Integer; begin StartSession(S, 60913); end; }}"
    );
    let task = format!(
        "{reader} page 60916 Pg {{ trigger OnOpenPage() var Id: Integer; begin CurrPage.EnqueueBackgroundTask(Id, 60913); end; }}
        codeunit 60915 Opens {{ trigger OnRun() var P: TestPage Pg; begin P.OpenView(); P.Close(); end; }}"
    );
    let filtering = "R.SecurityFiltering(SecurityFilter::Filtered); IsolatedStorage.Set('Stage', 'login');";
    let global_login = format!("Codeunit.Run(Codeunit::Fill); {UNLISTED}");
    let run = |more: &str, objects: &str, login: &str, body: &str| {
        let rt = run_body(
            more,
            objects,
            login,
            &format!("{NO_READ} {body}"),
            &RunOptions::default(),
        );
        let [result] = rt.results() else {
            panic!("one test: {}", rt.results().len());
        };
        result.outcome.clone()
    };
    let read = run(global, "", &global_login, "Codeunit.Run(Codeunit::Use);");
    assert!(
        matches!(&read, Outcome::NotRun(why) if why.contains("SingleInstance")),
        "{read:?}"
    );
    let unread = run(global, "", &global_login, "if N = 1 then Codeunit.Run(Codeunit::Use);");
    assert_eq!(unread, Outcome::Pass);
    // Base Application's login calls Record.SecurityFiltering, which is listed: the logins compare and settle.
    let own = "T := Pub.Stage(); if T <> 'login' then Error(T);";
    assert_eq!(run("", "", filtering, own), Outcome::Pass);
    let task = run("", &task, UNLISTED, "Codeunit.Run(60915);");
    assert!(
        matches!(&task, Outcome::NotRun(why) if why.contains(UNSURE)),
        "{task:?}"
    );
    let session = run("", &session, UNLISTED, "Codeunit.Run(60914);");
    assert!(
        matches!(&session, Outcome::Fail(why) if why.contains("TestIsolation set to Disabled")),
        "{session:?}"
    );
}

#[test]
fn a_table_whose_row_a_later_login_deletes() {
    let login = "if IsolatedStorage.Contains('Init') then R.DeleteAll()
        else begin IsolatedStorage.Set('Init', '1'); R.K := 'OLD'; R.Insert(); end;";
    // The whole codeunit is not run, as before the rule of the read.
    assert_refused(
        login,
        "if R.Get('OLD') then Error('there');",
        "not a row the run can watch",
    );
}

/// The binding may hang on what an earlier login stored.
#[test]
fn a_binding_of_a_login_that_read_storage() {
    let login = "if IsolatedStorage.Contains('Other') then; H.Bind();
        if Session.GetExecutionContext() = ExecutionContext::Normal then IsolatedStorage.Set('Stage', 'login');";
    assert_refused(login, "if Pub.Raise() = '' then Error('not bound');", "not pinned");
}
