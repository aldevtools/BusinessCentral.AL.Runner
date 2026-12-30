//! The second run of a test codeunit (al-testrun `runtime/second_login.rs`, ADR-046 amendment 12) next to other codeunits:
//! what a later codeunit gets, and where the first run's result comes back. Every test here compares with
//! [`Login::Stops`]: Microsoft's login code that the runner refuses, so no second run opens and every test has the result
//! it has without this amendment. The rules for one codeunit alone are in `runtime/partner_login_tests.rs`.

use super::partner_login_strict::{app, manifest};
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun, TestDriver};

/// How Microsoft's login code ends in a test session.
#[derive(Clone, Copy)]
enum Login {
    Ends,
    /// The runner refuses it. A TryFunction, because the runner refuses what one reaches when it runs, not before.
    Stops,
}

fn sys(login: Login) -> String {
    let stop = match login {
        Login::Ends => "",
        Login::Stops => "if Session.GetExecutionContext() = ExecutionContext::Normal then H.Halt();",
    };
    format!(
        "table 154 \"Sys Log\" {{ fields {{ field(1; No; Integer) {{ }} }} }}
        codeunit 150 \"System Initialization\" {{ procedure Raise() begin OnAfterLogin(); end;
            [IntegrationEvent(false, false, false)] procedure OnAfterLogin() begin end; }}
        codeunit 151 \"System Initialization Impl.\" {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure InitCompany() var S: Codeunit \"System Initialization\"; H: Codeunit \"Sys Halt\"; L: Record \"Sys Log\";
            begin if L.Insert() then; S.Raise(); {stop} end; }}
        codeunit 153 \"Sys Halt\" {{ [TryFunction] procedure Halt() begin Debugger.Deactivate(); end; }}"
    )
}

/// The holder `Lazy`, filled on first use by the app's setup-ask subscriber or by its login subscriber (the shape of
/// corpus-pr2996:"ML T Fill Read"/T03_HoldersAnAskFillsKeepTheAsk); a record global makes the login's fill a refused one.
const PARTNER: &str = "table 60900 Other { fields { field(1; No; Code[20]) { } } }
    codeunit 60920 Lazy { SingleInstance = true; var From: Text; O: Record Other;
        procedure Fill(Who: Text) begin if From = '' then From := Who; end;
        procedure Get(): Text begin exit(From); end; }
    codeunit 60921 \"Lazy Ask\" {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
        var L: Codeunit Lazy; begin L.Fill('ask'); end; }
    codeunit 60901 DepLogin {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
        local procedure L() var L: Codeunit Lazy; begin L.Fill('login'); end; }";

const INSTALL: &str = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }";

/// More of the app of [`PARTNER`]: a second login subscriber that fills a holder per way another app can change one, and
/// then takes that way. `Asked` is changed by none of its own app's code.
const MORE_HOLDERS: &str = "table 60902 Row { fields { field(1; No; Integer) { } field(2; T; Text[10]) { } } }
    interface IWay { procedure Go(); }
    enum 60903 Way implements IWay { Extensible = true; value(0; Own) { Implementation = IWay = \"Own Way\"; } }
    codeunit 60904 \"Own Way\" implements IWay { procedure Go() begin end; }
    codeunit 60905 \"By Modify\" { SingleInstance = true; var From: Text; O: Record Other;
        procedure Add(Who: Text) begin From += Who; end; procedure Get(): Text begin exit(From); end; }
    codeunit 60906 \"By Event\" { SingleInstance = true; var From: Text; O: Record Other;
        procedure Add(Who: Text) begin From += Who; end; procedure Get(): Text begin exit(From); end; }
    codeunit 60907 \"By Interface\" { SingleInstance = true; var From: Text; O: Record Other;
        procedure Add(Who: Text) begin From += Who; end; procedure Get(): Text begin exit(From); end; }
    codeunit 60908 \"Asked\" { SingleInstance = true; var From: Text; O: Record Other;
        procedure Add(Who: Text) begin From := Who; end; procedure Get(): Text begin exit(From); end; }
    codeunit 60909 MoreLogin {
        [IntegrationEvent(false, false)] local procedure OnMore() begin end;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
        local procedure L() var M: Codeunit \"By Modify\"; E: Codeunit \"By Event\"; I: Codeunit \"By Interface\"; R: Record Row;
            W: Interface IWay; N: Integer;
        begin
            M.Add('login'); E.Add('login'); I.Add('login');
            R.No := 1; if R.Insert() then; R.T := 'x'; R.Modify();
            OnMore();
            foreach N in Enum::Way.Ordinals() do begin W := Enum::Way.FromInteger(N); W.Go(); end;
        end; }";

/// The subscribers and the interface code of the app under test that change the holders of [`MORE_HOLDERS`].
const OTHER_APP: &str = "enumextension 60940 MoreWay extends Way { value(60940; Mine) { Implementation = IWay = \"My Way\"; } }
    codeunit 60941 \"My Way\" implements IWay { procedure Go() var I: Codeunit \"By Interface\"; begin I.Add('other'); end; }
    codeunit 60942 Subs {
        [EventSubscriber(ObjectType::Table, Database::Row, 'OnAfterModifyEvent', '', false, false)]
        local procedure Modified(var Rec: Record Row) var M: Codeunit \"By Modify\"; begin M.Add('other'); end;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::MoreLogin, 'OnMore', '', false, false)]
        local procedure More() var E: Codeunit \"By Event\"; begin E.Add('other'); end;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
        var A: Codeunit Asked; begin if TableId = Database::Row then A.Add('asked'); end; }";

/// The ways of [`MORE_HOLDERS`]: the holder and a test name.
const WAYS: [(&str, &str); 3] = [("By Modify", "M"), ("By Event", "E"), ("By Interface", "I")];

fn reads(name: &str, before: &str, holder: &str, want: &str) -> String {
    format!(
        "[Test] procedure {name}() var L: Codeunit Lazy; H: Codeunit \"{holder}\"; R: Record Row;
        begin {before} if H.Get() <> '{want}' then Error('from %1', H.Get()); end;"
    )
}

// Whatever way another app's code gets to change a holder its own app's login subscriber filled, no probe has it: the
// first refusal stands. A holder that only another app's setup subscriber changed is served (corpus issue 3110).
#[test]
fn a_holder_another_app_changed_during_the_login_keeps_the_first_refusal() {
    let tests: String = (WAYS.iter())
        .map(|(holder, name)| reads(name, "", holder, "loginother"))
        .collect();
    let tests = format!(
        "{OTHER_APP} codeunit 60951 A {{ Subtype = Test; {tests} {} {} }}",
        reads("OnlyAsked", "", "Asked", "asked"),
        reads_lazy("OwnApp", "")
    );
    let (rows, without) = both(&tests, &RunOptions::default());
    for (_, test) in WAYS {
        kept(&rows, &without, test);
    }
    taken(&rows, "OnlyAsked");
    taken(&rows, "OwnApp");
}

// Without the other app's code the same holders are their own app's.
#[test]
fn a_holder_only_its_own_app_changed_comes_from_the_second_run() {
    let tests: String = (WAYS.iter())
        .map(|(holder, name)| reads(name, "", holder, "login"))
        .collect();
    let (rows, _) = both(
        &format!("codeunit 60951 A {{ Subtype = Test; {tests} }}"),
        &RunOptions::default(),
    );
    for (_, test) in WAYS {
        taken(&rows, test);
    }
}

// The second run refuses what the first one refuses for another reason than a holder it serves.
#[test]
fn a_test_that_reads_a_served_holder_and_then_a_refused_one_keeps_the_first_result() {
    let lazy = "if L.Get() = '' then;";
    let tests: String = (WAYS.iter())
        .map(|(holder, name)| reads(name, lazy, holder, "loginother"))
        .collect();
    let tests = format!(
        "{OTHER_APP} codeunit 60951 A {{ Subtype = Test; {tests} {} {} }}",
        reads("TableAfter", &format!("{lazy} if R.FindFirst() then;"), "Lazy", "ask"),
        reads_lazy("OwnApp", "")
    );
    let (rows, without) = both(&tests, &RunOptions::default());
    for test in ["M", "E", "I", "TableAfter"] {
        kept(&rows, &without, test);
    }
    taken(&rows, "OwnApp");
}

/// The body of a test that reads the holder and then runs `more`.
fn reads_lazy(name: &str, more: &str) -> String {
    format!(
        "[Test] procedure {name}() var L: Codeunit Lazy; begin if L.Get() <> 'ask' then Error('from %1', L.Get()); {more} end;"
    )
}

const TAKEN: &str = "partner-login-through-microsoft";

/// Each test with its outcome and its assumption ids.
type Rows = Vec<(String, Outcome, Vec<&'static str>)>;

fn run(login: Login, tests: &str, opts: &RunOptions) -> Rows {
    use al_sema::AppKind::{Dependency, Workspace};
    let rt = CorpusRuntime::try_run_suites_with(
        vec![
            app("main", &["dep2"], &format!("{INSTALL}\n{tests}")),
            app("dep2", &["dep"], &format!("{PARTNER}\n{MORE_HOLDERS}")),
            app("dep", &[], &sys(login)),
        ],
        vec![Workspace, Dependency, Dependency],
        &[manifest("Me"), manifest("Probe"), manifest("Microsoft")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    )
    .expect("the run starts");
    (rt.results().iter())
        .map(|r| {
            let ids = r.assumptions.iter().map(|a| a.info().id).collect();
            (r.test.clone(), r.outcome.clone(), ids)
        })
        .collect()
}

fn row<'a>(rows: &'a Rows, test: &str) -> &'a (String, Outcome, Vec<&'static str>) {
    rows.iter()
        .find(|r| r.0 == test)
        .unwrap_or_else(|| panic!("{test} has no row: {rows:?}"))
}

fn taken(rows: &Rows, test: &str) {
    let (_, outcome, ids) = row(rows, test);
    assert_eq!(*outcome, Outcome::Pass, "{rows:?}");
    assert!(ids.contains(&TAKEN), "{rows:?}");
}

/// Test `test` has the refusal on the holder, and the same row as without a second run.
fn kept(rows: &Rows, without: &Rows, test: &str) {
    let refused = |o: &Outcome| matches!(o, Outcome::NotRun(why) if why.contains("changed it before the first test"));
    assert!(refused(&row(rows, test).1), "{rows:?}");
    assert_eq!(row(rows, test), row(without, test));
}

fn both(tests: &str, opts: &RunOptions) -> (Rows, Rows) {
    (run(Login::Ends, tests, opts), run(Login::Stops, tests, opts))
}

fn strict() -> RunOptions {
    RunOptions {
        strict_order: true,
        ..Default::default()
    }
}

// Codeunit A takes a number in each of its runs. Codeunit B has the results and ids it has when A runs once.
#[test]
fn a_later_codeunit_is_the_same_after_a_codeunit_with_a_second_run() {
    let tests = format!(
        "codeunit 60951 A {{ Subtype = Test;
            [Test] procedure A1() begin
                if not NumberSequence.Exists('S') then NumberSequence.Insert('S');
                if NumberSequence.Next('S') = 0 then; end;
            {} }}
        codeunit 60952 B {{ Subtype = Test;
            [Test] procedure B1() begin if NumberSequence.Exists('S') then Error('next %1', NumberSequence.Next('S')); end;
            [Test] procedure B2() begin end; }}",
        reads_lazy("A2", "")
    );
    let (rows, without) = both(&tests, &RunOptions::default());
    taken(&rows, "A2");
    for test in ["A1", "B1", "B2"] {
        assert_eq!(row(&rows, test), row(&without, test));
    }
    assert_eq!(row(&rows, "B2").1, Outcome::Pass, "{rows:?}");
}

// A codeunit with RequiredTestIsolation = Disabled leaves a number sequence. The test that asks for it after the holder does so
// in the second run only, where the check after a carry must see it: its first result comes back. The other test's does not.
#[test]
fn a_taken_test_that_reads_what_a_disabled_codeunit_left_keeps_the_first_result() {
    let tests = format!(
        "codeunit 60951 D {{ Subtype = Test; RequiredTestIsolation = Disabled;
            [Test] procedure D1() begin NumberSequence.Insert('S'); end; }}
        codeunit 60952 A {{ Subtype = Test; {} {} }}",
        reads_lazy("ReadsLeft", "if NumberSequence.Exists('S') then;"),
        reads_lazy("ReadsNoneOfIt", "")
    );
    let opts = RunOptions {
        required_isolation: true,
        ..Default::default()
    };
    let (rows, without) = both(&tests, &opts);
    kept(&rows, &without, "ReadsLeft");
    taken(&rows, "ReadsNoneOfIt");
    assert_eq!(row(&rows, "D1"), row(&without, "D1"));
}

// The same with BcContainerHelper's discovery pass: the OnRun trigger of a later codeunit leaves the number sequence.
#[test]
fn a_taken_test_that_reads_what_the_discovery_pass_left_keeps_the_first_result() {
    let tests = format!(
        "codeunit 60951 A {{ Subtype = Test; {} {} }}
        codeunit 60952 W {{ Subtype = Test;
            trigger OnRun() begin if not NumberSequence.Exists('S') then NumberSequence.Insert('S'); end;
            [Test] procedure W1() begin end; }}",
        reads_lazy("ReadsLeft", "if NumberSequence.Exists('S') then;"),
        reads_lazy("ReadsNoneOfIt", "")
    );
    let opts = RunOptions {
        test_driver: TestDriver::BcContainerHelper,
        ..Default::default()
    };
    let (rows, without) = both(&tests, &opts);
    kept(&rows, &without, "ReadsLeft");
    taken(&rows, "ReadsNoneOfIt");
}

// Codeunit A counts in a SingleInstance codeunit in each of its runs. Codeunit B reads what A's first run left, in BC's
// order and in the runner's.
#[test]
fn a_later_codeunit_gets_the_single_instances_of_the_first_run() {
    let tests = format!(
        "codeunit 60950 Counter {{ SingleInstance = true; var N: Integer;
            procedure Next(): Integer begin N += 1; exit(N); end; }}
        codeunit 60951 A {{ Subtype = Test;
            [Test] procedure A1() var C: Codeunit Counter; begin if C.Next() = 0 then; end; {}
            [Test] procedure A3() var C: Codeunit Counter; begin Error('A3 %1', C.Next()); end; }}
        codeunit 60952 B {{ Subtype = Test;
            [Test] procedure B1() var C: Codeunit Counter; begin Error('B1 %1', C.Next()); end; }}",
        reads_lazy("A2", "")
    );
    // The note after B1's error names another test of A once A2 has a result.
    let read_by_b = |rows: &Rows| match row(rows, "B1") {
        (_, Outcome::Fail(why), ids) => (why.to_string().lines().next().map(str::to_string), ids.clone()),
        other => panic!("{other:?}"),
    };
    for opts in [RunOptions::default(), strict()] {
        let (rows, without) = both(&tests, &opts);
        taken(&rows, "A2");
        for test in ["A1", "A3"] {
            assert_eq!(row(&rows, test), row(&without, test));
        }
        assert_eq!(read_by_b(&rows), read_by_b(&without));
    }
}

// In BC's order the first codeunit gets its second run. The later one starts from the single instances it took over, and a
// second run would start without them: it keeps its first result.
#[test]
fn in_strict_order_a_codeunit_that_took_over_single_instances_keeps_the_first_result() {
    let tests = format!(
        "codeunit 60951 A {{ Subtype = Test; {} }} codeunit 60952 B {{ Subtype = Test; {} }}",
        reads_lazy("A1", ""),
        reads_lazy("B1", "")
    );
    let (rows, without) = both(&tests, &strict());
    taken(&rows, "A1");
    kept(&rows, &without, "B1");
}
