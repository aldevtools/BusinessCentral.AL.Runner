//! The partner dependency apps' login subscribers in the test session (al-runner issue 8115, scenario s09;
//! `partner_login.rs`; pinned: corpus:"LT G1S Install Session Tests"/G1S_LoginFilter_ClearedInInstallCode and PlLoginSingleTests.al:54-128).
use super::app_outcomes_tests::{LIBRARY_ASSERT, OutcomesAndHits, outcomes_and_hits_with, stand_ins};
use super::second_login::APPS_WITH_BASE_APPLICATION;
use super::*;

/// System Application's login code (app `dep`, publisher Microsoft): "System Initialization Impl." raises
/// "System Initialization".OnAfterLogin from Company Triggers OnCompanyOpenCompleted, after a write of its own, and then
/// runs `stop`; `isolated` is the event's third IntegrationEvent argument.
fn login_code(isolated: bool, stop: &str) -> String {
    format!(
        "table 154 \"Sys Log\" {{ fields {{ field(1; No; Integer) {{ }} }} }}
        codeunit 150 \"System Initialization\" {{ procedure Raise() begin OnAfterLogin(); end;
            [IntegrationEvent(false, false, {isolated})] procedure OnAfterLogin() begin end; }}
        codeunit 151 \"System Initialization Impl.\" {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure InitCompany() var S: Codeunit \"System Initialization\"; H: Codeunit \"Sys Halt\"; L: Record \"Sys Log\";
            begin if L.Insert() then; S.Raise(); {stop} end; }}
        codeunit 153 \"Sys Halt\" {{ [TryFunction] procedure Halt() begin Debugger.Deactivate(); end; }}
        "
    )
}

/// Microsoft's login code that the runner refuses, so that the second run (`second_login.rs`) does not open and every
/// test keeps the first run's result: what most tests here are for. `Halt` is a TryFunction because the runner refuses
/// what one reaches when it runs, not before (`blocked_site`); the condition lets the install sessions' login end.
const REFUSES: &str = "if Session.GetExecutionContext() = ExecutionContext::Normal then H.Halt();";

/// [`login_code`] that [`REFUSES`], and a SingleInstance codeunit of the same app.
fn sys(isolated: bool) -> String {
    format!("{}{SYS_CACHE}", login_code(isolated, REFUSES))
}

const SYS_CACHE: &str =
    "codeunit 152 \"Sys Cache\" { SingleInstance = true; var N: Integer; procedure Set() begin N := 1; end;
        procedure Bump() begin N += 1; end; procedure Get(): Integer begin exit(N); end; }";

/// A partner dependency app (`dep2`): table `Other`, a SingleInstance `Cache` of the measured shape (two Integers, a list of
/// Text and a Text, corpus:"LT PL XA Singles"), SingleInstance codeunits of other shapes: `Counter` (one Integer), `Wider`
/// (the measured globals and one Text more), `Flags` (a Boolean and a record global) and `Env Memo` (two Booleans, filled
/// on first use as Environment Information Impl. keeps IsSaaS),
/// a manual subscriber `Hook`, and the OnAfterLogin subscriber with body `login`.
fn partner(login: &str) -> String {
    format!(
        "table 60900 Other {{ fields {{ field(1; No; Code[20]) {{ }} field(2; Blocked; Boolean) {{ }} }} }}
        codeunit 60904 Cache {{ SingleInstance = true; var Cnt: Integer; Log: List of [Text]; Txt: Text; Calls: Integer;
            procedure Set(N: Integer) begin Cnt := N; end; procedure Bump() begin Cnt += 1; end;
            procedure GetCount(): Integer begin exit(Cnt); end; procedure AddTxt(T: Text) begin Txt += T; end;
            procedure SetTxt(T: Text) begin Txt := T; end; procedure GetTxt(): Text begin exit(Txt); end;
            procedure AddLog(T: Text) begin Log.Add(T); end; procedure LogCount(): Integer begin exit(Log.Count()); end; }}
        codeunit 60909 Counter {{ SingleInstance = true; var N: Integer; procedure Put() begin N := 1; end;
            procedure Get(): Integer begin exit(N); end; }}
        codeunit 60903 Wider {{ SingleInstance = true; var Cnt: Integer; Log: List of [Text]; Txt: Text; Calls: Integer; More: Text;
            procedure Put() begin Cnt := 1; end; procedure Get(): Integer begin exit(Cnt); end; }}
        codeunit 60908 Flags {{ SingleInstance = true; var On: Boolean; Row: Record Other;
            procedure Put() begin On := true; end; procedure Sort() begin Row.SetCurrentKey(Blocked); end;
            procedure IsOn(): Boolean begin exit(On); end; }}
        codeunit 60905 \"Env Memo\" {{ SingleInstance = true; var Known: Boolean; SaaS: Boolean;
            procedure IsSaaS(): Boolean begin if not Known then begin SaaS := false; Known := true; end; exit(SaaS); end; }}
        codeunit 60906 Pub {{ procedure Ask(): Integer var N: Integer; begin N := 1; OnAsk(N); exit(N); end;
            [IntegrationEvent(false, false)] local procedure OnAsk(var N: Integer) begin end; }}
        codeunit 60907 Hook {{ SingleInstance = true; EventSubscriberInstance = Manual;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnAsk', '', false, false)]
            local procedure H(var N: Integer) begin N := 2; end; }}
        codeunit 60901 DepLogin {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() {login} }}"
    )
}

/// A row of `Other` with a key of its own in each session (the install sessions raise the login too).
const INSERTS: &str = "var G: Record Other; begin G.No := Format(G.Count()); if G.Insert() then; end;";

/// Scenario s09 (corpus:"LT G1S XA Log"/OnAfterLogin): a group 1 filter on `Other`.
const SETS_FILTER: &str =
    "var G: Record Other; begin G.FilterGroup(1); G.SetRange(Blocked, true); G.FilterGroup(0); end;";

/// The app under test: install code (so the compile holds the login code, al-sema `reach_install_events`); a test that
/// counts `Other` with the filter it expects, one that reads the cache, one on its own table, one on no table.
const TESTS: &str = "table 60910 Mine { fields { field(1; K; Code[10]) { } } }
    codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
    codeunit 60912 T { Subtype = Test;
        [Test] procedure CountOther() var O: Record Other; begin O.No := 'A'; O.Insert(); O.No := 'B'; O.Blocked := true; O.Insert(); if O.Count() <> 1 then Error('rows %1', O.Count()); end;
        [Test] procedure CacheIsZero() var C: Codeunit Cache; begin if C.GetCount() <> 0 then Error('count %1', C.GetCount()); end;
        [Test] procedure OtherTable() var M: Record Mine; begin M.K := 'X'; M.Insert(); end;
        [Test] procedure NoTable() begin end; }";

fn run_with(publisher: &str, login: &str, tests: &str, isolated: bool, isolation: TestIsolation) -> OutcomesAndHits {
    run_codeunit(publisher, login, tests, isolated, isolation, "T")
}

fn run_codeunit(
    publisher: &str,
    login: &str,
    tests: &str,
    isolated: bool,
    isolation: TestIsolation,
    codeunit: &str,
) -> OutcomesAndHits {
    outcomes_and_hits_with(
        &[
            ("dep", &[], &sys(isolated)),
            ("dep2", &["dep"], &partner(login)),
            ("main", &["dep2"], tests),
        ],
        &[("dep", "Microsoft"), ("dep2", publisher)],
        codeunit,
        isolation,
    )
}

fn run(login: &str) -> OutcomesAndHits {
    run_with("Probe", login, TESTS, false, TestIsolation::Codeunit)
}

/// The apps of the second run's tests: Microsoft's login code that runs `stop` at its end, and a partner app whose holder
/// `Lazy` (with a record global, so a login subscriber's fill is refused) is filled on first use by the app's setup-ask
/// subscriber or by its login subscriber (the shape of corpus-pr2996:"ML T Fill Read"/T03_HoldersAnAskFillsKeepTheAsk).
fn lazy_apps(stop: &str) -> [String; 2] {
    let lazy = "codeunit 60920 Lazy { SingleInstance = true; var From: Text; O: Record Other;
            procedure Fill(Who: Text) begin if From = '' then From := Who; end;
            procedure Get(): Text begin exit(From); end; }
        codeunit 60921 \"Lazy Ask\" {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
            local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
            var L: Codeunit Lazy; begin L.Fill('ask'); end; }";
    let login = partner("var L: Codeunit Lazy; begin L.Fill('login'); end;");
    [login_code(false, stop), format!("{login}\n{lazy}")]
}

/// A test codeunit `T` with `tests`, after install code.
fn lazy_tests(tests: &str) -> String {
    format!(
        "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60912 T {{ Subtype = Test; {tests} }}"
    )
}

const READS_LAZY: &str =
    "[Test] procedure Reads() var L: Codeunit Lazy; begin if L.Get() <> 'ask' then Error('from %1', L.Get()); end;";
const READS_NOTHING: &str = "[Test] procedure Nothing() begin end;";

fn run_lazy(stop: &str, tests: &[&str]) -> OutcomesAndHits {
    let [sys, partner] = lazy_apps(stop);
    run_apps(&sys, &partner, &lazy_tests(&tests.concat()))
}

// The second run asks the setup of the tables BC asks before the login, each once and in BC's order, whether the program
// holds the table (154 below, which this login code writes) or not (corpus PR 3102,
// "LFS T First Session"/T01_TablesAskedBeforeTheLogin).
#[test]
fn a_holder_sees_every_setup_ask_before_the_login_once_and_in_order() {
    let [sys, partner] = lazy_apps("");
    let run = |ask: &str, want: &str| {
        let partner = partner
            .replace(
                "From := Who; end;",
                "From := Who; end; procedure Add(Id: Integer) begin From += Format(Id, 0, 9) + ' '; end;",
            )
            .replace("begin L.Fill('ask'); end; }", &format!("begin {ask} end; }}"));
        let reads = READS_LAZY.replace("'ask'", want);
        run_apps(&sys, &partner, &lazy_tests(&reads)).0
    };
    let o = run("L.Add(TableId);", "'2000000073 9008 154 '");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    let o = run("if TableId = 154 then L.Fill('ask');", "'ask'");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// A holder that fills on the ask for a table BC asks only with the Base Application (9150) holds "ask" in a program that
// loads that app and "login" in one that does not (corpus PR 3102, "LFH T First Session"/T03_HolderTheAskForTable9150Fills
// and "LFS T First Session"/T03_HolderTheAskForTable9150Fills). BC asks for 2000000073 in both. An app without code on the
// way to the login changes neither answer. With any other app that has such code, or without one of the measured ones that
// have it, what BC asks is not measured: the first refusal stands.
#[test]
fn a_holder_only_a_base_application_ask_fills_depends_on_that_app() {
    let run_with = |asked: &str, base: &[(&str, &[&str], &str)], after: &str| {
        let [sys, partner] = lazy_apps("");
        // Its login code runs the implementation of an enum that another app can extend, and writes a table through a
        // `RecordRef` whose table only the run knows.
        let sys = sys
            .replace(
                "L: Record \"Sys Log\";",
                "L: Record \"Sys Log\"; I: Interface ISys; K: Enum \"Sys Kind\"; Ref: RecordRef; Id: Integer;",
            )
            .replace(
                "begin if L.Insert() then;",
                "begin if L.Insert() then; I := K; I.P(); Id := L.RecordId().TableNo(); Ref.Open(Id); if Ref.Insert() then;",
            )
            + "interface ISys { procedure P(); }
            codeunit 156 \"Sys Kind A\" implements ISys { procedure P() begin end; }
            enum 157 \"Sys Kind\" implements ISys { Extensible = true; value(0; A) { Implementation = ISys = \"Sys Kind A\"; } }";
        let partner = partner.replace(
            "begin L.Fill('ask');",
            &format!("begin if TableId in [{asked}] then L.Fill('ask');"),
        );
        let tests = lazy_tests(READS_LAZY);
        let mut apps = base.to_vec();
        apps.extend([("dep", &[][..], &*sys), ("dep2", &["dep"], &partner)]);
        if !after.is_empty() {
            apps.push((LIBRARY_ASSERT, &["dep"], after));
        }
        apps.push(("main", &["dep2"], &tests));
        let publishers = [("dep", "Microsoft"), ("dep2", "Probe"), (LIBRARY_ASSERT, "Microsoft")];
        let mut o = outcomes_and_hits_with(&apps, &publishers, "T", TestIsolation::Codeunit).0;
        o.remove(0).1
    };
    let run = |asked: &str, base: &[(&str, &[&str], &str)]| run_with(asked, base, "");
    let ids = APPS_WITH_BASE_APPLICATION;
    let base = &stand_ins(&ids);
    let mut others: Vec<Vec<&str>> = (0..ids.len()).map(|i| [&ids[..i], &ids[i + 1..]].concat()).collect();
    others.extend([ids[..1].to_vec(), ids[1..2].to_vec()]);
    for set in others {
        let o = run("2000000073", &stand_ins(&set));
        assert!(matches!(&o, Outcome::NotRun(_)), "{set:?} {o:?}");
    }
    // A further Microsoft app without code that runs uncalled: nothing but procedures, a manual subscriber, a table extension
    // without a trigger.
    let subscriber = |properties: &str, publisher: &str, event: &str, parameters: &str| {
        format!(
            "codeunit 60990 \"Further\" {{ {properties}
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"{publisher}\", '{event}', '', false, false)]
                local procedure S({parameters}) begin end; }}"
        )
    };
    for further in [
        "codeunit 60990 \"Further\" { procedure AreEqual() begin end; }",
        &subscriber(
            "EventSubscriberInstance = Manual;",
            "Company Triggers",
            "OnCompanyOpen",
            "",
        ),
        "tableextension 60990 \"Further\" extends \"Sys Log\" { fields { field(60990; More; Integer) { } } }",
    ] {
        let alone = run_with("9150", &[], further);
        assert!(
            matches!(&alone, Outcome::Fail(why) if why.contains("from login")),
            "{further} {alone:?}"
        );
        assert_eq!(run_with("9150", base, further), Outcome::Pass, "{further}");
    }
    // One with code that runs without a call: a subscriber the session raises, a subscriber the login's code raises, a
    // subscriber of a table no code names (a write through a RecordRef can still raise it), an implementation of an
    // interface, a trigger of a table extension, install code.
    let of_table = "table 60991 \"Further Row\" { fields { field(1; No; Integer) { } } }
        codeunit 60990 \"Further\" {
            [EventSubscriber(ObjectType::Table, Database::\"Further Row\", 'OnAfterInsertEvent', '', false, false)]
            local procedure S() begin end; }";
    for further in [
        of_table,
        "codeunit 60990 \"Further\" { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }",
        &subscriber("", "Company Triggers", "OnCompanyOpen", ""),
        &subscriber("", "Global Triggers", "OnDatabaseInsert", "RecRef: RecordRef"),
        &subscriber("", "System Initialization", "OnAfterLogin", ""),
        "codeunit 60990 \"Further\" implements ISys { procedure P() begin end; }
         enumextension 60990 \"Further\" extends \"Sys Kind\" { value(60990; F) { Implementation = ISys = \"Further\"; } }",
        "tableextension 60990 \"Further\" extends \"Sys Log\" { trigger OnBeforeInsert() begin end; }",
    ] {
        for base in [&[][..], base] {
            let o = run_with("2000000073", base, further);
            assert!(matches!(&o, Outcome::NotRun(_)), "{further} {o:?}");
        }
    }
    let alone = run("9150", &[]);
    assert!(
        matches!(&alone, Outcome::Fail(why) if why.contains("from login")),
        "{alone:?}"
    );
    assert_eq!(run("9150", base), Outcome::Pass);
    assert_eq!(run("2000000073", &[]), Outcome::Pass);
    assert_eq!(run("2000000073", base), Outcome::Pass);
}

// What a subscriber may do inside an ask of the login (corpus PR 3102, "LAE T First Session"/T03 to T07 measured a WorkDate,
// a manual binding and a SingleInstance write). After a write to the database, a Commit or another GlobalLanguage, and with
// any partner subscriber of the mask ask, the first refusal stands.
#[test]
fn a_write_inside_an_ask_of_the_login_keeps_the_first_refusal() {
    let [sys, partner] = lazy_apps("");
    let run = |event: &str, parameters: &str, act: &str| {
        let acts = format!(
            "table 60980 Row {{ fields {{ field(1; No; Integer) {{ }} field(2; T; Text[10]) {{ }} }} }}
            codeunit 60981 Act {{
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", '{event}', '', false, false)]
                local procedure S({parameters}) var R: Record Row; T: Record Row temporary; Ref: RecordRef;
                begin if TableId = 9008 then begin {act} end; end; }}"
        );
        run_apps(&sys, &format!("{partner}\n{acts}"), &lazy_tests(READS_LAZY))
            .0
            .remove(0)
            .1
    };
    let setup = "TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean";
    let asks = [
        ("GetDatabaseTableTriggerSetup", setup),
        (
            "GetGlobalTableTriggerMask",
            "TableId: Integer; var TableTriggerMask: Integer",
        ),
    ];
    let served = [
        "WorkDate(20300101D);",
        "T.No := 1; T.Insert(); T.DeleteAll();",
        "if R.FindFirst() then;",
    ];
    for act in served {
        assert_eq!(run(asks[0].0, setup, act), Outcome::Pass, "{act}");
        let o = run(asks[1].0, asks[1].1, act);
        assert!(not_run_for(&o, "changed it before the first test"), "mask: {act} {o:?}");
    }
    for (event, parameters) in asks {
        for act in [
            "if R.Insert() then;",
            "if R.Modify() then;",
            "if R.Delete() then;",
            "if R.Rename(2) then;",
            "R.DeleteAll();",
            "R.ModifyAll(T, 'x');",
            "Ref.Open(60980); if Ref.Insert() then;",
            "Commit();",
            "GlobalLanguage(1031);",
            "Error('x');",
        ] {
            let o = run(event, parameters, act);
            assert!(
                not_run_for(&o, "changed it before the first test"),
                "{event} {act} {o:?}"
            );
        }
    }
}

/// Test codeunit `T` of `tests` with Microsoft's app `sys` and the partner app `partner`.
fn run_apps(sys: &str, partner: &str, tests: &str) -> OutcomesAndHits {
    outcomes_and_hits_with(
        &[
            ("dep", &[], sys),
            ("dep2", &["dep"], partner),
            ("main", &["dep2"], tests),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe")],
        "T",
        TestIsolation::Codeunit,
    )
}

// Al-runner issue 10624, the refused test after and before one that sees nothing of the login: only the refused one takes
// its result, and the entry, from the second run, with what the login of that run relied on. The other one keeps the first
// run's marks: after the refused test, that it ran after it (ADR-083 decision 1).
#[test]
fn only_the_test_refused_on_a_partner_holder_comes_from_the_second_run() {
    let orders: [(_, &[&str]); 2] = [
        ([READS_NOTHING, READS_LAZY], &[]),
        ([READS_LAZY, READS_NOTHING], &[RAN]),
    ];
    for (tests, nothing) in orders {
        let (o, hits) = run_lazy("", &tests);
        assert_eq!(o.len(), 2, "{o:?}");
        assert!(o.iter().all(|(_, o)| *o == Outcome::Pass), "{o:?}");
        // The first ask fills the holder, before the login code reads a row of the install sessions.
        assert_eq!(marks(&hits, "Reads"), ["partner-login-through-microsoft"], "{hits:?}");
        assert_eq!(marks(&hits, "Nothing"), nothing, "{hits:?}");
    }
}

// A holder of Microsoft's app that the partner login subscriber changed asks for no second run, although Microsoft's login
// code runs to its end here (`partner_login::is_holder`): the first refusal stands.
#[test]
fn a_holder_of_microsofts_app_asks_for_no_second_run() {
    let sys = format!("{}{SYS_CACHE}", login_code(false, ""));
    let login = partner("var S: Codeunit \"Sys Cache\"; begin S.Set(); end;");
    let reads = "[Test] procedure Reads() var S: Codeunit \"Sys Cache\"; begin if S.Get() = 1 then; end;";
    let (o, hits) = run_apps(&sys, &login, &lazy_tests(reads));
    assert!(not_run_for(&o[0].1, "changed it before the first test"), "{o:?}");
    assert!(hits.is_empty(), "{hits:?}");
}

// Microsoft's login code does not run to its end: the first run's report stands, with one row a test.
#[test]
fn a_second_run_that_does_not_open_leaves_the_first_report() {
    let (o, hits) = run_lazy(REFUSES, &[READS_NOTHING, READS_LAZY]);
    assert_eq!(o.len(), 2, "{o:?}");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(not_run_for(&o[1].1, "changed it before the first test"), "{o:?}");
    assert!(hits.is_empty(), "{hits:?}");
}

fn not_run_for(o: &Outcome, why: &str) -> bool {
    matches!(o, Outcome::NotRun(r) if r.contains(why))
}

/// No test relied on an assumption.
fn clean(hits: &[(String, Vec<&'static str>)]) -> bool {
    hits.iter().all(|(_, h)| h.is_empty())
}

/// The mark of a test that ran after a refused test of its codeunit (ADR-083 decision 1).
const RAN: &str = "ran-after-refused-step";

/// The only mark of each test is [`RAN`]: the first test was refused, and every later one ran after it.
fn only_after_refused(hits: &[(String, Vec<&'static str>)]) -> bool {
    hits.iter().all(|(_, h)| *h == [RAN])
}

// Scenario s09: the partner subscriber's group 1 filter is in the test session (corpus:"LT G1S Install Session Tests"/G1S_LoginFilter_ClearedInInstallCode). On main the
// test counted 2 rows and failed; the filter another record set is now there, and the runtime refuses a record without it
// (al-vm group1_sessions.rs `Session::group1_use`). The tests that do not touch the table pass, marked as having run
// after the refused one (ADR-083 decision 1).
#[test]
fn a_partner_login_subscribers_group1_filter_reaches_the_test_session() {
    let (o, hits) = run(SETS_FILTER);
    for k in 0..4 {
        assert_eq!(o[k].1, Outcome::Pass, "{o:?}");
    }
    // The count of another variable reads the set (al-runner 10646, corpus PR 2583).
    assert!(
        format!("{hits:?}").contains("group-one-filter-forms-other-variable"),
        "{hits:?}"
    );
}

// A neighbor that keeps main's result: the subscriber of a dependency app published by Microsoft is not run here (only the
// Raise path runs Microsoft's login code).
#[test]
fn a_microsoft_dependency_login_subscriber_keeps_mains_result() {
    let (o, _) = run_with("Microsoft", SETS_FILTER, TESTS, false, TestIsolation::Codeunit);
    assert!(matches!(&o[0].1, Outcome::Fail(m) if m.contains("rows 2")), "{o:?}");
}

// A neighbor that keeps main's result: a dependency app whose manifest names no publisher.
#[test]
fn a_dependency_without_a_publisher_keeps_mains_result() {
    let (o, _) = run_with("", SETS_FILTER, TESTS, false, TestIsolation::Codeunit);
    assert!(matches!(&o[0].1, Outcome::Fail(m) if m.contains("rows 2")), "{o:?}");
}

// A neighbor that keeps main's result: under Disabled isolation the probe did not measure the session.
#[test]
fn under_disabled_isolation_the_partner_subscriber_keeps_mains_result() {
    let (o, _) = run_with("Probe", SETS_FILTER, TESTS, false, TestIsolation::Disabled);
    assert!(matches!(&o[0].1, Outcome::Fail(m) if m.contains("rows 2")), "{o:?}");
}

// Rows the subscriber writes are not measured: a test that touches the table is not run; the others run, marked as having
// run after it (ADR-083 decision 1).
#[test]
fn a_test_that_touches_a_table_the_partner_subscriber_wrote_is_not_run() {
    let (o, hits) = run(INSERTS);
    assert!(not_run_for(&o[0].1, "partner dependency apps"), "{o:?}");
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
    assert_eq!(o[3].1, Outcome::Pass, "{o:?}");
    assert!(only_after_refused(&hits), "{hits:?}");
}

// A SingleInstance global of the measured shape the subscriber sets is in the test session (corpus:"LT PL Login Singles A"/PlA_T1_FirstRead_ThenCntPlusOne):
// the test that reads it sees 10, clean.
#[test]
fn a_test_that_reads_a_single_instance_global_the_partner_subscriber_set_sees_it() {
    let (o, hits) = run("var C: Codeunit Cache; begin C.Set(10); C.AddLog('x'); C.AddTxt('L'); end;");
    assert!(matches!(&o[1].1, Outcome::Fail(m) if m.contains("count 10")), "{o:?}");
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
    assert_eq!(o[3].1, Outcome::Pass, "{o:?}");
    assert!(clean(&hits), "{hits:?}");
}

/// Test codeunits after a login that changes a SingleInstance codeunit outside the measured shape: the first test of `T`
/// reads one of its globals through `read` (a call of the codeunit `single`), its second test and `U` read none.
fn single_reader(single: &str, read: &str) -> String {
    format!(
        "table 60910 Mine {{ fields {{ field(1; K; Code[10]) {{ }} }} }}
        codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60912 T {{ Subtype = Test;
            [Test] procedure Reads() var S: Codeunit {single}; begin if S.{read} then; end;
            [Test] procedure ReadsNothing() begin end; }}
        codeunit 60915 U {{ Subtype = Test;
            [Test] procedure OtherTable() var M: Record Mine; begin M.K := 'X'; M.Insert(); end;
            [Test] procedure NoTable() begin end; }}"
    )
}

/// The test that reads `single` is not run at its read; the test of the same codeunit and the codeunit that read none
/// of its globals run (al-runner issue 8239: they cannot see what BC leaves there).
fn assert_only_the_reader_is_refused(login: &str, single: &str, read: &str, name: &str) {
    let tests = single_reader(single, read);
    let (o, _) = run_codeunit("Probe", login, &tests, false, TestIsolation::Codeunit, "T");
    assert!(
        not_run_for(&o[0].1, &format!("a global of SingleInstance codeunit {name}")),
        "{login}: {o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{login}: {o:?}");
    let (o, _) = run_codeunit("Probe", login, &tests, false, TestIsolation::Codeunit, "U");
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{login}: {o:?}");
}

// A SingleInstance codeunit with a global of a type the probe did not measure (a Boolean, a record): its reads refuse.
#[test]
fn a_partner_subscriber_that_sets_an_unmeasured_single_instance_refuses_its_reads() {
    for login in [
        "var F: Codeunit Flags; begin F.Put(); end;",
        "var F: Codeunit Flags; begin F.Sort(); end;",
    ] {
        assert_only_the_reader_is_refused(login, "Flags", "IsOn()", "Flags");
    }
}

const MEMO_KEPT: &str = "partner-login-memo-kept";

/// The assumption entries test `test` passed through (`hits` lists only the tests that passed through one).
fn marks<'a>(hits: &'a [(String, Vec<&'static str>)], test: &str) -> &'a [&'static str] {
    hits.iter().find(|(n, _)| n == test).map_or(&[], |(_, h)| h.as_slice())
}

/// The tests of `single_reader` after `login` run, and only the reader passes through the assumption entry
/// `partner-login-memo-kept` (corpus PR 1490).
fn assert_the_reader_runs_flagged(login: &str, single: &str, read: &str) {
    let tests = single_reader(single, read);
    let (o, hits) = run_codeunit("Probe", login, &tests, false, TestIsolation::Codeunit, "T");
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{login}: {o:?}");
    assert_eq!(marks(&hits, "Reads"), [MEMO_KEPT], "{login}: {hits:?}");
    assert!(marks(&hits, "ReadsNothing").is_empty(), "{login}: {hits:?}");
}

// Globals of the measured types (Boolean, Integer, Text, List of [Text]; P2XaLoginMemos.al codeunits 98490-98494) but not
// the pinned set (one Integer only; the pinned set and one Text more): the reader sees what the login left, flagged.
#[test]
fn a_partner_subscriber_that_sets_a_single_instance_of_measured_types_keeps_it_flagged() {
    for (login, name) in [
        ("var C: Codeunit Counter; begin C.Put(); end;", "Counter"),
        ("var W: Codeunit Wider; begin W.Put(); end;", "Wider"),
    ] {
        assert_the_reader_runs_flagged(login, name, "Get() = 1");
    }
}

// A SingleInstance codeunit of a partner app the subscriber's app depends on (`Counter` of `dep2`, changed by the
// subscriber of `dep3`; P2A_03, P2A_04): the reader sees what the login left, flagged.
#[test]
fn a_partner_subscriber_that_sets_a_single_instance_of_another_app_keeps_it_flagged() {
    let login3 = "var C: Codeunit Counter; begin C.Put(); end;";
    let (o, hits) = run_two_partner_apps("begin end;", login3, "", &single_reader("Counter", "Get() = 1"));
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(marks(&hits, "Reads"), [MEMO_KEPT], "{hits:?}");
    assert!(marks(&hits, "ReadsNothing").is_empty(), "{hits:?}");
}

// A neighbor that refuses the read: a memo of measured types (one Integer) of an app published by Microsoft at an id other
// than 3702 and 3703 (`Sys Cache`, 152). The probe measured Microsoft memos only at 3702 and 3703 (P2A_06, P2A_11).
#[test]
fn a_memo_of_a_microsoft_app_other_than_3702_and_3703_refuses_its_reads() {
    let login = "var S: Codeunit \"Sys Cache\"; begin S.Set(); end;";
    let tests = single_reader("\"Sys Cache\"", "Get() = 1");
    let (o, _) = run_codeunit("Probe", login, &tests, false, TestIsolation::Codeunit, "T");
    assert!(
        not_run_for(
            &o[0].1,
            "it is a codeunit of an app published by Microsoft other than 3702 and 3703"
        ),
        "{o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

/// The app under test of al-runner issue 8239's invented repro: a table whose OnInsert reads `Env Memo`, a test that
/// inserts a row with Insert(true), one that asks the memo itself, one that reads nothing.
const MEMO_TESTS: &str = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
    table 60975 \"PX Row\" { fields { field(1; No; Code[20]) { } field(2; SaaS; Boolean) { } field(3; Ran; Boolean) { } }
        keys { key(PK; No) { } }
        trigger OnInsert() var M: Codeunit \"Env Memo\"; begin SaaS := M.IsSaaS(); Ran := true; end; }
    codeunit 60970 \"PX Env Test\" { Subtype = Test;
        [Test] procedure InsertReadsTheMemo() var R: Record \"PX Row\"; begin R.No := 'PX1'; R.Insert(true); R.Get('PX1');
            if R.SaaS or not R.Ran then Error('saas %1 ran %2', R.SaaS, R.Ran); end;
        [Test] procedure IsSaaSAfterLogin() var M: Codeunit \"Env Memo\"; begin if M.IsSaaS() then Error('saas'); end;
        [Test] procedure ReadsNothing() begin end; }";

// Al-runner issue 8239, the invented repro: the partner login calls a memo of its own app (`Env Memo`, as Environment
// Information Impl. keeps IsSaaS); OnInsert of Insert(true) and the test read what the login left (P2A_02, P2A_07), the
// test that reads nothing runs clean (P2A_01). On main both readers were not run.
#[test]
fn the_issue_8239_repro_reads_what_the_login_left_flagged() {
    let login = "var M: Codeunit \"Env Memo\"; begin if M.IsSaaS() then; end;";
    let (o, hits) = run_codeunit(
        "Probe",
        login,
        MEMO_TESTS,
        false,
        TestIsolation::Codeunit,
        "PX Env Test",
    );
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(marks(&hits, "InsertReadsTheMemo"), [MEMO_KEPT], "{hits:?}");
    assert_eq!(marks(&hits, "IsSaaSAfterLogin"), [MEMO_KEPT], "{hits:?}");
    assert!(marks(&hits, "ReadsNothing").is_empty(), "{hits:?}");
}

/// A Microsoft stand-in (`dep`, codeunits `id`) with a memo of a Boolean and a Decimal, `Dec Memo`; the partner login fills
/// it, test `T` reads it.
fn run_dec_memo(publisher: &str, id: u32) -> OutcomesAndHits {
    let memo = format!(
        "codeunit {id} \"Dec Memo\" {{ SingleInstance = true; var Known: Boolean; Rate: Decimal;
            procedure Get(): Decimal begin if not Known then begin Rate := 1.5; Known := true; end; exit(Rate); end; }}"
    );
    let tests = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 60912 T { Subtype = Test;
            [Test] procedure Reads() var M: Codeunit \"Dec Memo\"; begin if M.Get() <> 1.5 then Error('rate'); end;
            [Test] procedure ReadsNothing() begin end; }";
    let login = "var M: Codeunit \"Dec Memo\"; begin if M.Get() = 0 then; end;";
    let (sys_src, partner_src) = match publisher {
        "Microsoft" => (format!("{}\n{memo}", sys(false)), partner(login)),
        _ => (sys(false), format!("{}\n{memo}", partner(login))),
    };
    outcomes_and_hits_with(
        &[
            ("dep", &[], &sys_src),
            ("dep2", &["dep"], &partner_src),
            ("main", &["dep2"], tests),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe")],
        "T",
        TestIsolation::Codeunit,
    )
}

// Codeunits 3702 and 3703 of an app published by Microsoft (Environment Information Impl. and Server Setting Impl.,
// P2A_06, P2A_11: filled by IsSaaS() in the login) keep what the login left whatever their globals, flagged.
#[test]
fn microsofts_codeunit_3703_keeps_what_the_login_left_flagged() {
    for id in [3702, 3703] {
        let (o, hits) = run_dec_memo("Microsoft", id);
        assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{id}: {o:?}");
        assert_eq!(marks(&hits, "Reads"), [MEMO_KEPT], "{id}: {hits:?}");
    }
}

// Neighbors that refuse the read: the same memo at another id of the Microsoft app (only 3702 and 3703 are measured), and
// at id 3703 of the partner app (a Decimal global, a type no probe measured).
#[test]
fn a_memo_with_a_decimal_global_refuses_its_reads() {
    let microsoft = "it is a codeunit of an app published by Microsoft other than 3702 and 3703";
    let decimal = "its global Rate is of a type other than";
    for (publisher, id, what) in [("Microsoft", 154, microsoft), ("Probe", 3703, decimal)] {
        let (o, _) = run_dec_memo(publisher, id);
        let why = format!(
            "Dec Memo: OnAfterLogin raised to the login subscribers of the partner dependency apps changed it before the first test, and {what}"
        );
        assert!(not_run_for(&o[0].1, &why), "{publisher} {id}: {o:?}");
        assert_eq!(o[1].1, Outcome::Pass, "{publisher} {id}: {o:?}");
    }
}

/// A partner app `dep3` that depends on `dep2` with an OnAfterLogin subscriber of body `login3`, and `extra` objects;
/// the app under test depends on both.
fn run_two_partner_apps(login: &str, login3: &str, extra: &str, tests: &str) -> OutcomesAndHits {
    let third = format!(
        "codeunit 60980 DepLogin3 {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() {login3} }}
        {extra}"
    );
    outcomes_and_hits_with(
        &[
            ("dep", &[], &sys(false)),
            ("dep2", &["dep"], &partner(login)),
            ("dep3", &["dep2"], &third),
            ("main", &["dep3"], tests),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe"), ("dep3", "Probe3")],
        "T",
        TestIsolation::Codeunit,
    )
}

/// Adds one to `Cache`: every run is a change.
const CACHE_BUMP: &str = "var C: Codeunit Cache; begin C.Bump(); end;";

/// A reader of `Cache`'s count and text after the subscribers of `dep2` (`login`) and `dep3` (`login3`) ran.
fn run_cache_of_two_apps(login: &str, login3: &str, count: i32, txt: &str) -> OutcomesAndHits {
    let tests = format!(
        "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60912 T {{ Subtype = Test;
            [Test] procedure Reads() var C: Codeunit Cache; begin
                if C.GetCount() <> {count} then Error('count %1', C.GetCount());
                if C.GetTxt() <> '{txt}' then Error('txt %1', C.GetTxt()); end;
            [Test] procedure ReadsNothing() begin end; }}"
    );
    run_two_partner_apps(login, login3, "", &tests)
}

// Two subscribers of different apps change other globals of the same memo, one of them of the memo's own app (P2A_05: XApp
// A sets FromA, XApp B sets FromB): both changes are there, flagged. The memo has the pinned globals (`Cache`), but the pin
// has one subscriber.
#[test]
fn two_subscribers_of_different_apps_that_change_other_globals_of_one_memo_keep_both_changes_flagged() {
    let set = "var C: Codeunit Cache; begin C.Set(1); end;";
    let add = "var C: Codeunit Cache; begin C.AddTxt('B'); end;";
    let (o, hits) = run_cache_of_two_apps(set, add, 1, "B");
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(marks(&hits, "Reads"), [MEMO_KEPT], "{hits:?}");
    assert!(marks(&hits, "ReadsNothing").is_empty(), "{hits:?}");
}

// Two subscribers of different apps that both change the same global of a memo: what is left can depend on their order,
// which no probe measured for OnAfterLogin, so its reads refuse. That holds for P2A_05's own counter cell too (both add one
// to `Cnt`), and for two assignments that do not commute (`Txt` set to 'A', then to 'B').
#[test]
fn two_subscribers_that_change_the_same_global_of_one_memo_refuse_its_reads() {
    let set_a = "var C: Codeunit Cache; begin C.SetTxt('A'); end;";
    let set_b = "var C: Codeunit Cache; begin C.SetTxt('B'); end;";
    for (login, login3, count, txt, global) in [(CACHE_BUMP, CACHE_BUMP, 2, "", "Cnt"), (set_a, set_b, 0, "B", "Txt")] {
        let (o, hits) = run_cache_of_two_apps(login, login3, count, txt);
        let why = format!(
            "two subscribers changed its global {global}: the order of two subscribers whose changes do not commute is not measured"
        );
        assert!(not_run_for(&o[0].1, &why), "{login3}: {o:?}");
        assert_eq!(o[1].1, Outcome::Pass, "{login3}: {o:?}");
        assert_eq!(marks(&hits, "ReadsNothing"), [RAN], "{hits:?}");
    }
}

// Two subscribers of the same app change the same memo: not measured, its reads refuse.
#[test]
fn two_subscribers_of_the_same_app_that_change_one_memo_refuse_its_reads() {
    let second = format!(
        "codeunit 60981 DepLogin3b {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() {CACHE_BUMP} }}"
    );
    let tests = single_reader("Cache", "GetCount() = 2");
    let (o, _) = run_two_partner_apps("begin end;", CACHE_BUMP, &second, &tests);
    assert!(
        not_run_for(&o[0].1, "two subscribers of the same app changed it"),
        "{o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

// Neighbors of P2A_05 (two subscribers, one of them of the memo's own app): a third subscriber, and two subscribers of
// apps other than the memo's (`Sys Cache` of `dep`, changed by `dep2` and `dep3`). Not measured, their reads refuse.
#[test]
fn a_memo_changed_by_three_subscribers_or_by_two_of_other_apps_refuses_its_reads() {
    let second = format!(
        "codeunit 60981 DepLogin3b {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() {CACHE_BUMP} }}"
    );
    let tests = single_reader("Cache", "GetCount() = 3");
    let (o, _) = run_two_partner_apps(CACHE_BUMP, CACHE_BUMP, &second, &tests);
    assert!(not_run_for(&o[0].1, "more than two subscribers changed it"), "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    let set = "var C: Codeunit \"Sys Cache\"; begin C.Bump(); end;";
    let tests = single_reader("\"Sys Cache\"", "Get() = 2");
    let (o, _) = run_two_partner_apps(set, set, "", &tests);
    assert!(
        not_run_for(&o[0].1, "two subscribers changed it, neither of them of its own app"),
        "{o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

// A memo the login changes through an event whose subscriber is in an app the subscriber's app does not depend on (`dep3`
// subscribes to `dep2`'s Pub.OnAsk): not measured, its reads refuse; so does a memo of the app under test changed the
// same way.
#[test]
fn a_memo_of_an_app_the_subscribers_app_does_not_depend_on_refuses_its_reads() {
    let ask = "var P: Codeunit Pub; begin if P.Ask() = 0 then; end;";
    let memo = |id: u32| {
        format!(
            "codeunit {id} \"Far Memo\" {{ SingleInstance = true; var N: Integer; procedure Put() begin N := 1; end;
                procedure Get(): Integer begin exit(N); end; }}
            codeunit {} FarSub {{
                [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnAsk', '', false, false)]
                local procedure H(var N: Integer) var M: Codeunit \"Far Memo\"; begin M.Put(); end; }}",
            id + 1
        )
    };
    let tests = single_reader("\"Far Memo\"", "Get() = 1");
    let (o, _) = run_two_partner_apps(ask, "begin end;", &memo(60982), &tests);
    assert!(
        not_run_for(
            &o[0].1,
            "its app is neither the subscriber's app nor an app the subscriber's app depends on"
        ),
        "{o:?}"
    );
    let tests = format!("{tests}\n{}", memo(60990));
    let (o, _) = run_two_partner_apps(ask, "begin end;", "", &tests);
    assert!(not_run_for(&o[0].1, "it is a codeunit of an app under test"), "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

/// Test codeunit `C` after a login that sets `Flags` (outside the measured shape): `objects` copy it into `Mine`, a
/// SingleInstance codeunit of the app under test, which `MineIs10` reads; `Nothing` reads nothing.
fn run_copied_flags(objects: &str) -> OutcomesAndHits {
    let tests = format!(
        "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60950 Mine {{ SingleInstance = true; var V: Integer;
            procedure Put(N: Integer) begin V := N; end; procedure Take(): Integer begin exit(V); end; }}
        codeunit 60953 C {{ Subtype = Test;
            [Test] procedure MineIs10() var M: Codeunit Mine; begin if M.Take() <> 10 then Error('mine %1', M.Take()); end;
            [Test] procedure Nothing() begin end; }}
        {objects}"
    );
    let login = "var F: Codeunit Flags; begin F.Put(); end;";
    run_codeunit("Probe", login, &tests, false, TestIsolation::Codeunit, "C")
}

/// The body that copies `Flags` into `Mine`.
const COPY_FLAGS: &str = "var F: Codeunit Flags; M: Codeunit Mine; begin if F.IsOn() then M.Put(10); end;";

// Review of al-runner PR 8241, set B: the app's own session-open code after the login reads the unmeasured codeunit: the
// session does not open, no test runs.
#[test]
fn session_open_code_that_reads_an_unmeasured_single_instance_refuses_the_codeunit() {
    let (o, _) = run_copied_flags(&format!(
        "codeunit 60960 Cot {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure L() {COPY_FLAGS} }}"
    ));
    assert!(
        o.iter()
            .all(|(_, x)| not_run_for(x, "a global of SingleInstance codeunit Flags")),
        "{o:?}"
    );
}

// Review of al-runner PR 8241, set F: the runner runs codeunit 130301 before every test (runner_reset.rs); when it reads
// the unmeasured codeunit no test runs.
#[test]
fn the_runners_reset_step_that_reads_an_unmeasured_single_instance_refuses_every_test() {
    let (o, _) = run_copied_flags(&format!(
        "codeunit 130301 \"Reset State Before Test Run\" {{ trigger OnRun() {COPY_FLAGS} }}"
    ));
    assert!(
        o.iter()
            .all(|(_, x)| not_run_for(x, "a global of SingleInstance codeunit Flags")),
        "{o:?}"
    );
}

// Review of al-runner PR 8241, set A2: a RecordRef insert reaches a table event subscriber that reads the unmeasured
// codeunit: that test is not run at the read, the other test runs.
#[test]
fn a_table_event_behind_a_recordref_insert_that_reads_an_unmeasured_single_instance_refuses_the_test() {
    let tests = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        table 60971 RefRow { fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } } keys { key(PK; K) { } } }
        codeunit 60972 RefSub {
            [EventSubscriber(ObjectType::Table, Database::RefRow, OnBeforeInsertEvent, '', false, false)]
            local procedure OnIns(var Rec: Record RefRow) var F: Codeunit Flags; begin Rec.Seen := F.IsOn(); end; }
        codeunit 60973 R { Subtype = Test;
            [Test] procedure RecRefInsert() var RR: RecordRef; FR: FieldRef;
            begin RR.Open(60971); FR := RR.Field(1); FR.Value := 'A'; RR.Insert(); end;
            [Test] procedure Nothing() begin end; }";
    let login = "var F: Codeunit Flags; begin F.Put(); end;";
    let (o, _) = run_codeunit("Probe", login, tests, false, TestIsolation::Codeunit, "R");
    assert!(
        not_run_for(&o[0].1, "a global of SingleInstance codeunit Flags"),
        "{o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

// A write of a global of the unmeasured codeunit reads nothing of it: the test that only sets it runs.
#[test]
fn a_write_of_an_unmeasured_single_instance_runs() {
    let tests = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 60974 W { Subtype = Test;
            [Test] procedure Puts() var F: Codeunit Flags; begin F.Put(); end; }";
    let login = "var F: Codeunit Flags; begin F.Put(); end;";
    let (o, _) = run_codeunit("Probe", login, tests, false, TestIsolation::Codeunit, "W");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// A manual subscriber the subscriber binds through a SingleInstance codeunit: no test runs.
#[test]
fn a_partner_subscriber_that_binds_refuses_the_codeunit() {
    let (o, _) = run("var H: Codeunit Hook; begin if BindSubscription(H) then; end;");
    assert!(o.iter().all(|(_, x)| matches!(x, Outcome::NotRun(_))), "{o:?}");
}

// WorkDate the subscriber moves on in each session: no test runs.
#[test]
fn a_partner_subscriber_that_sets_workdate_refuses_the_codeunit() {
    let (o, _) = run("begin WorkDate(CalcDate('<+1D>', WorkDate())); end;");
    assert!(o.iter().all(|(_, x)| not_run_for(x, "WorkDate")), "{o:?}");
}

// A subscriber that leaves nothing: every test runs clean, as on main.
#[test]
fn a_partner_subscriber_that_leaves_nothing_keeps_mains_result() {
    let (o, hits) = run("var N: Integer; begin N := 1; end;");
    assert_eq!(o[0].1, Outcome::Fail("rows 2".into()), "{o:?}");
    assert!(o[1..].iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert!(clean(&hits), "{hits:?}");
}

// An error in the subscriber of a non-isolated event stops the login: the codeunit is not run.
#[test]
fn a_partner_subscriber_error_refuses_the_codeunit() {
    let (o, _) = run("begin Error('login failed'); end;");
    assert!(o.iter().all(|(_, x)| not_run_for(x, "login failed")), "{o:?}");
}

// In an isolated OnAfterLogin (as System Application declares it) the error is rolled back and the session goes on
// (corpus:"Test Isolated Event Sub Error"): the tests run as on main.
#[test]
fn a_partner_subscriber_error_in_an_isolated_event_is_rolled_back() {
    let (o, _) = run_with(
        "Probe",
        "begin Error('login failed'); end;",
        TESTS,
        true,
        TestIsolation::Codeunit,
    );
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
    assert_eq!(o[3].1, Outcome::Pass, "{o:?}");
}

// A subscriber the runtime cannot run: the codeunit is not run.
#[test]
fn a_partner_subscriber_that_cannot_run_refuses_the_codeunit() {
    let (o, _) = run("var G: Record Other temporary; begin G.FilterGroup(1); G.SetRange(No, 'A'); end;");
    assert!(
        o.iter().all(|(_, x)| not_run_for(x, "partner dependency apps")),
        "{o:?}"
    );
}

// The test codeunit's OnRun reads the table the subscriber wrote: OnRun is refused, and the tests run after it, marked
// (ADR-083 decision 2).
#[test]
fn an_onrun_that_reads_a_table_the_partner_subscriber_wrote_marks_the_codeunits_tests() {
    let tests = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 60912 T { Subtype = Test;
            trigger OnRun() var O: Record Other; begin if O.IsEmpty() then; end;
            [Test] procedure NoTable() begin end; }";
    let (o, hits) = run_with("Probe", INSERTS, tests, false, TestIsolation::Codeunit);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert_eq!(marks(&hits, "NoTable"), [RAN], "{hits:?}");
}

// Probe n8 of the review of al-runner PR 8119: an app under test with its own OnAfterLogin subscriber (Login::Own) next to
// the partner one. Both run, in the order the event reaches them; the own subscriber's row is answered as on main, the
// partner's filter refuses the test that counts its table.
#[test]
fn a_partner_login_subscriber_next_to_an_own_one() {
    let tests = "table 60910 Mine { fields { field(1; K; Code[10]) { } } }
        codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 60913 OwnLogin {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() var M: Record Mine; begin M.K := 'L'; if M.Insert() then; end; }
        codeunit 60912 T { Subtype = Test;
            [Test] procedure CountOther() var O: Record Other; begin O.No := 'A'; O.Insert(); O.No := 'B'; O.Blocked := true; O.Insert(); if O.Count() <> 1 then Error('rows %1', O.Count()); end;
            [Test] procedure OwnRow() var M: Record Mine; begin M.Get('L'); end;
            [Test] procedure NoTable() begin end; }";
    // `OwnRow` reads what the own subscriber wrote, so main raises the login through Microsoft's code, which ends here.
    let (o, _) = run_apps(&login_code(false, ""), &partner(SETS_FILTER), tests);
    for k in 0..3 {
        assert_eq!(o[k].1, Outcome::Pass, "{o:?}");
    }
}

/// A partner app `dep3` (on `dep2`) whose automatic subscriber to `Pub.OnAsk` sets `Cache`'s count to 5: an own subscriber
/// that calls `Pub.Ask()` changes `Cache` through it, which the walk of the own subscriber's reach does not follow (it
/// follows the subscribers in apps under test only, `written::login_subscriber_reach_facts`), so the login stays Own.
/// `sys_src` is the Microsoft stand-in, `login` the body of `dep2`'s OnAfterLogin subscriber, `own` the own subscriber
/// codeunit of the app under test; test `T` reads `Cache` and `Counter`.
fn run_own_and_partner(sys_src: &str, login: &str, own: &str) -> OutcomesAndHits {
    let third = "codeunit 60983 AskSub {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnAsk', '', false, false)]
            local procedure H(var N: Integer) var C: Codeunit Cache; begin C.Set(5); end; }";
    let tests = format!(
        "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        {own}
        codeunit 60912 T {{ Subtype = Test;
            [Test] procedure ReadsCache() var C: Codeunit Cache; begin if C.GetCount() = -1 then; end;
            [Test] procedure ReadsCounter() var C: Codeunit Counter; begin if C.Get() = -1 then; end;
            [Test] procedure ReadsNothing() begin end; }}"
    );
    outcomes_and_hits_with(
        &[
            ("dep", &[], sys_src),
            ("dep2", &["dep"], &partner(login)),
            ("dep3", &["dep2"], third),
            ("main", &["dep3"], &tests),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe"), ("dep3", "Probe3")],
        "T",
        TestIsolation::Codeunit,
    )
}

// A memo a partner subscriber changed and an own OnAfterLogin subscriber of the app under test changed after it: no probe
// has an own subscriber, so its reads refuse. A memo only the partner subscriber changed keeps its flag.
#[test]
fn an_own_login_subscriber_that_changes_a_memo_after_a_partner_one_refuses_its_reads() {
    let login = "var C: Codeunit Cache; Ctr: Codeunit Counter; begin C.Set(1); Ctr.Put(); end;";
    let own = "codeunit 60913 OwnLogin {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() var P: Codeunit Pub; begin if P.Ask() = 0 then; end; }";
    let (o, hits) = run_own_and_partner(&sys(false), login, own);
    assert!(
        not_run_for(
            &o[0].1,
            "a subscriber of an app under test changed it after a partner subscriber did"
        ),
        "{o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert_eq!(marks(&hits, "ReadsCounter"), [MEMO_KEPT, RAN], "{hits:?}");
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
}

// A memo an own login subscriber of the app under test changed before a partner subscriber changed it (the own subscriber
// of "Guided Experience".OnRegisterAssistedSetup runs before OnAfterLogin): not measured, its reads refuse.
#[test]
fn a_partner_subscriber_that_changes_a_memo_after_an_own_one_refuses_its_reads() {
    let guided = format!(
        "{}
        codeunit 1990 \"Guided Experience\" {{ procedure Register() begin OnRegisterAssistedSetup(); end;
            [IntegrationEvent(false, false)] local procedure OnRegisterAssistedSetup() begin end; }}
        codeunit 1997 \"Checklist Events\" {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() var G: Codeunit \"Guided Experience\"; begin G.Register(); end; }}",
        sys(false)
    );
    let own = "codeunit 60913 OwnSetup {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Guided Experience\", 'OnRegisterAssistedSetup', '', false, false)]
            local procedure R() var P: Codeunit Pub; begin if P.Ask() = 0 then; end; }";
    let (o, _) = run_own_and_partner(&guided, "var C: Codeunit Cache; begin C.AddTxt('L'); end;", own);
    assert!(
        not_run_for(&o[0].1, "a subscriber of an app under test changed it too"),
        "{o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

/// Two test codeunits: `T` reads the SingleInstance `Cache` and the number sequence `S`, `U` reads neither. `early` is the
/// body of an OnCompanyOpen subscriber of the app under test, which runs before the login.
fn readers(early: &str) -> String {
    format!(
        "table 60910 Mine {{ fields {{ field(1; K; Code[10]) {{ }} }} }}
        codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60914 Early {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
            local procedure O() {early} }}
        codeunit 60912 T {{ Subtype = Test;
            [Test] procedure Sequence() begin if NumberSequence.Exists('S') then if NumberSequence.Current('S') = 0 then; end;
            [Test] procedure CacheIsZero() var C: Codeunit Cache; begin if C.GetCount() <> 0 then Error('count %1', C.GetCount()); end;
            [Test] procedure SetFirst() var C: Codeunit Cache; begin C.Set(5); if C.GetCount() <> 5 then Error('count %1', C.GetCount()); end; }}
        codeunit 60915 U {{ Subtype = Test;
            [Test] procedure OtherTable() var M: Record Mine; begin M.K := 'X'; M.Insert(); end; }}"
    )
}

const NOTHING_EARLY: &str = "var N: Integer; begin N := 1; end;";

fn run_readers(login: &str, early: &str, codeunit: &str) -> OutcomesAndHits {
    let tests = readers(early);
    run_codeunit("Probe", login, &tests, false, TestIsolation::Codeunit, codeunit)
}

// The subscriber makes the SingleInstance codeunit's instance and leaves its globals as declared: the test codeunit that
// reads it runs as on main.
#[test]
fn a_new_single_instance_with_declared_globals_is_no_change() {
    let (o, hits) = run_readers(
        "var C: Codeunit Cache; begin if C.GetCount() = 0 then; end;",
        NOTHING_EARLY,
        "T",
    );
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert!(clean(&hits), "{hits:?}");
}

/// Readers of `T` and `U` after a login that sets the cache to 10: the reader sees 10, the others pass, all clean.
fn assert_the_reader_sees_the_login_value(early: &str) {
    let login = "var C: Codeunit Cache; begin C.Set(10); end;";
    let (o, hits) = run_readers(login, early, "T");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(matches!(&o[1].1, Outcome::Fail(m) if m.contains("count 10")), "{o:?}");
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
    assert!(clean(&hits), "{hits:?}");
    let (o, hits) = run_readers(login, early, "U");
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert!(clean(&hits), "{hits:?}");
}

// The subscriber makes the instance and sets a global.
#[test]
fn a_new_single_instance_with_a_set_global_reaches_the_reader() {
    assert_the_reader_sees_the_login_value(NOTHING_EARLY);
}

// The instance was there before the login (an OnCompanyOpen subscriber of the app under test made it) and the subscriber
// changes it.
#[test]
fn a_changed_existing_single_instance_reaches_the_reader() {
    assert_the_reader_sees_the_login_value("var C: Codeunit Cache; begin if C.GetCount() = 0 then; end;");
}

// A number sequence the subscriber moves on: only the test codeunit whose reach uses number sequences is refused.
#[test]
fn a_number_sequence_the_subscriber_moves_refuses_only_its_readers() {
    let login = "begin if not NumberSequence.Exists('S') then NumberSequence.Insert('S'); if NumberSequence.Next('S') = 0 then; end;";
    let (o, _) = run_readers(login, NOTHING_EARLY, "T");
    assert!(o.iter().all(|(_, x)| not_run_for(x, "a number sequence")), "{o:?}");
    let (o, _) = run_readers(login, NOTHING_EARLY, "U");
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
}

// WorkDate every code reads: it keeps refusing every test codeunit, also one that does not name it.
#[test]
fn workdate_the_subscriber_moves_still_refuses_every_codeunit() {
    let (o, _) = run_readers(
        "begin WorkDate(CalcDate('<+1D>', WorkDate())); end;",
        NOTHING_EARLY,
        "U",
    );
    assert!(o.iter().all(|(_, x)| not_run_for(x, "WorkDate")), "{o:?}");
}

/// The login sets `Cnt` to 10 and adds one entry to `Log` (probe p1 of the review of al-runner PR 8138).
const COUNTS: &str = "var C: Codeunit Cache; begin C.Set(10); C.AddLog('login'); end;";

/// Test codeunits after a login that leaves `COUNTS`: `body` is their objects (`Mine` is a SingleInstance codeunit of the
/// app under test).
fn run_counts(tests: &str, codeunit: &str) -> OutcomesAndHits {
    let tests = format!(
        "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60950 Mine {{ SingleInstance = true; var V: Integer;
            procedure Put(N: Integer) begin V := N; end; procedure Take(): Integer begin exit(V); end; }}
        {tests}"
    );
    run_codeunit("Probe", COUNTS, &tests, false, TestIsolation::Codeunit, codeunit)
}

// The value the login left carries from test to test of the codeunit: the next test after `Cnt += 1` reads 11
// (corpus:"LT PL Login Singles A"/PlA_T2_AfterCntPlusOne), and a list keeps the login's entry.
#[test]
fn the_login_value_carries_to_the_later_tests_of_the_codeunit() {
    let tests = "codeunit 60951 A { Subtype = Test;
        [Test] procedure A1() var C: Codeunit Cache; begin C.Bump(); if C.GetCount() <> 11 then Error('count %1', C.GetCount()); end;
        [Test] procedure A2() var C: Codeunit Cache; begin C.Bump(); if C.GetCount() <> 12 then Error('count %1', C.GetCount()); end;
        [Test] procedure A3() var C: Codeunit Cache; begin C.AddLog('x'); if C.LogCount() <> 2 then Error('log %1', C.LogCount()); end; }";
    let (o, hits) = run_counts(tests, "A");
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert!(clean(&hits), "{hits:?}");
}

/// An OnCompanyOpenCompleted subscriber of the app under test (it runs after the login) with body `body`, and the test
/// codeunit `C`.
fn company_open_completed(body: &str) -> String {
    format!(
        "codeunit 60960 Cot {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure L() {body} }}
        codeunit 60953 C {{ Subtype = Test;
            [Test] procedure MineIs10() var M: Codeunit Mine; begin if M.Take() <> 10 then Error('mine %1', M.Take()); end;
            [Test] procedure Nothing() begin end; }}"
    )
}

// The app's own session-open code after the login reads the login's value (corpus:"LT PL Login Singles A"/PlA_T1_FirstRead_ThenCntPlusOne: it reads 10) and
// copies it into its own SingleInstance codeunit.
#[test]
fn own_session_open_code_after_the_login_reads_its_global() {
    let tests = company_open_completed("var C: Codeunit Cache; M: Codeunit Mine; begin M.Put(C.GetCount()); end;");
    let (o, hits) = run_counts(&tests, "C");
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert!(clean(&hits), "{hits:?}");
}

// Probe p2/cotrows: the app's own session-open code after the login counts the table the login wrote: what it finds there
// is not measured, the codeunit is not run.
#[test]
fn own_session_open_code_after_the_login_that_reads_its_table_refuses_the_codeunit() {
    let tests = format!(
        "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60950 Mine {{ SingleInstance = true; var V: Integer;
            procedure Put(N: Integer) begin V := N; end; procedure Take(): Integer begin exit(V); end; }}
        {}",
        company_open_completed("var O: Record Other; M: Codeunit Mine; begin M.Put(O.Count()); end;")
    );
    let (o, _) = run_codeunit("Probe", INSERTS, &tests, false, TestIsolation::Codeunit, "C");
    assert!(
        o.iter()
            .all(|(_, x)| not_run_for(x, "partner dependency apps ran before the first test and wrote")),
        "{o:?}"
    );
}

/// The partner app with tables `Log Row` and `Unique Log` (a unique secondary key) whose keys are AutoIncrement fields, and
/// `Non-Key Log` and `Pair Log`, whose AutoIncrement field is outside the key or one of two key fields; its subscriber adds a row to each and to `Other` (the shape of a change log a partner login turns on, al-runner issue
/// 9699).
fn run_appends(tests: &str) -> OutcomesAndHits {
    let login = "var L: Record \"Log Row\"; U: Record \"Unique Log\"; O: Record Other; N: Record \"Non-Key Log\"; P: Record \"Pair Log\"; begin L.Note := 'login'; L.Insert(); U.Note := 'login' + Format(U.Count()); if U.Insert() then; O.No := Format(O.Count()); if O.Insert() then; N.No := Format(N.Count()); if N.Insert() then; P.No := 'login'; P.Insert(); end;";
    let dep2 = format!(
        "{}
        table 60920 \"Log Row\" {{ fields {{ field(1; \"Entry No.\"; Integer) {{ AutoIncrement = true; }} field(2; Note; Text[20]) {{ }} }}
            keys {{ key(PK; \"Entry No.\") {{ }} }} }}
        table 60921 \"Unique Log\" {{ fields {{ field(1; \"Entry No.\"; Integer) {{ AutoIncrement = true; }} field(2; Note; Text[20]) {{ }} }}
            keys {{ key(PK; \"Entry No.\") {{ }} key(N; Note) {{ Unique = true; }} }} }}
        table 60922 \"Non-Key Log\" {{ fields {{ field(1; No; Code[20]) {{ }} field(2; \"Entry No.\"; Integer) {{ AutoIncrement = true; }} }}
            keys {{ key(PK; No) {{ }} }} }}
        table 60923 \"Pair Log\" {{ fields {{ field(1; No; Code[20]) {{ }} field(2; \"Entry No.\"; Integer) {{ AutoIncrement = true; }} }}
            keys {{ key(PK; No, \"Entry No.\") {{ }} }} }}",
        partner(login)
    );
    outcomes_and_hits_with(
        &[
            ("dep", &[], &sys(false)),
            ("dep2", &["dep"], &dep2),
            ("main", &["dep2"], tests),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe")],
        "T",
        TestIsolation::Codeunit,
    )
}

const APPEND_TESTS: &str = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
    codeunit 60912 T { Subtype = Test;
        [Test] procedure Append() var L: Record \"Log Row\"; begin L.Note := 'a'; L.Insert(); end;
        [Test] procedure AppendTrue() var L: Record \"Log Row\"; begin L.Note := 'b'; L.Insert(true); end;
        [Test] procedure AppendRecordRef() var R: RecordRef; begin R.Open(Database::\"Log Row\"); R.Insert(); end;
        [Test] procedure AppendThenCount() var L: Record \"Log Row\"; begin L.Insert(); if L.Count() = 0 then Error('none'); end;
        [Test] procedure AppendThenGet() var L: Record \"Log Row\"; begin L.Insert(); L.Get(L.\"Entry No.\"); end;
        [Test] procedure AppendThenModify() var L: Record \"Log Row\"; begin L.Insert(); L.Note := 'm'; L.Modify(); end;
        [Test] procedure ExplicitKey() var L: Record \"Log Row\"; begin L.\"Entry No.\" := 100; L.Insert(); end;
        [Test] procedure UniqueKeyAppend() var U: Record \"Unique Log\"; begin U.Note := 'u'; U.Insert(); end;
        [Test] procedure KeyedInsert() var O: Record Other; begin O.No := 'Z'; O.Insert(); end;
        [Test] procedure AppendThenReadsTheKey() var L: Record \"Log Row\"; begin L.Insert(); if L.\"Entry No.\" = 0 then Error('none'); end;
        [Test] procedure AppendThenErrorsWithTheKey() var L: Record \"Log Row\"; begin L.Insert(); Error('key=%1', L.\"Entry No.\"); end;
        [Test] procedure AppendThenFormats() var L: Record \"Log Row\"; T: Text; begin L.Insert(); T := Format(L); end;
        [Test] procedure AppendThenFieldRefReads() var R: RecordRef; V: Variant; begin R.Open(Database::\"Log Row\"); R.Insert(); V := R.Field(1).Value; end; }";

// An Insert whose key the AutoIncrement counter gave, into a table the partner login wrote, reads none of its rows
// (`PartnerLogin::test_hit`): the test runs, clean, by Record (with and without its triggers) and by RecordRef. Every
// other access of that table, a unique key's check, a key the test chose and a table without such a key keep main's
// refusal, and so does every read of the key the append took: its value counts the login's inserts, which no pin measures.
#[test]
fn an_append_to_a_table_the_partner_login_wrote_runs_and_other_accesses_stay_refused() {
    let (o, hits) = run_appends(APPEND_TESTS);
    assert_eq!(o.len(), 13, "{o:?}");
    for (name, outcome) in &o[..3] {
        assert_eq!(*outcome, Outcome::Pass, "{name}: {o:?}");
    }
    // A Count, a Get and a Modify on the buffer of the appended row read its key, which refuses first.
    for (name, outcome) in &o[3..] {
        let key = not_run_for(outcome, "AutoIncrement key of a row appended");
        let table = not_run_for(outcome, "partner dependency apps");
        assert!(key || table, "{name}: {o:?}");
        assert_eq!(
            key,
            matches!(
                name.as_str(),
                "AppendThenCount"
                    | "AppendThenGet"
                    | "AppendThenModify"
                    | "AppendThenReadsTheKey"
                    | "AppendThenErrorsWithTheKey"
                    | "AppendThenFormats"
                    | "AppendThenFieldRefReads"
            ),
            "{name}: {o:?}"
        );
    }
    assert!(clean(&hits), "{hits:?}");
}

// An AutoIncrement field that is not the whole primary key (outside it, or one of two key fields): the test chooses the key,
// or part of it, so whether the Insert meets a row of the login depends on what the login wrote. The Insert is no append;
// it reads the table and keeps main's refusal (the pin's key is the AutoIncrement field alone, `counter_gave_the_key`).
#[test]
fn an_insert_into_a_table_whose_auto_increment_field_is_not_the_key_stays_refused() {
    let tests = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 60912 T { Subtype = Test;
            [Test] procedure NonKey() var N: Record \"Non-Key Log\"; begin N.No := 'T'; N.Insert(); end;
            [Test] procedure PairKey() var P: Record \"Pair Log\"; begin P.No := 'login'; P.Insert(); end; }";
    let (o, _) = run_appends(tests);
    assert_eq!(o.len(), 2, "{o:?}");
    for (name, outcome) in &o {
        assert!(not_run_for(outcome, "partner dependency apps"), "{name}: {o:?}");
    }
}

const KEY_READER_TESTS: &str = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
    codeunit 60912 T { Subtype = Test;
        [Test] procedure ReadsTheMetadata() var L: Record \"Log Row\"; begin L.Insert(); if L.IsTemporary() or (L.TableName() = '') then Error('m'); end;
        [Test] procedure WritesTheKeyThenAppendsAgain() var L: Record \"Log Row\"; begin L.Insert(); L.\"Entry No.\" := 0; L.Insert(); end;
        [Test] procedure InsertsAgain() var L: Record \"Log Row\"; begin L.Insert(); L.Insert(); end;
        [Test] procedure InsertsACopy() var L: Record \"Log Row\"; C: Record \"Log Row\"; begin L.Insert(); C := L; C.Insert(); end;
        [Test] procedure TakesTheRecordId() var L: Record \"Log Row\"; R: RecordId; begin L.Insert(); R := L.RecordId(); end;
        [Test] procedure Marks() var L: Record \"Log Row\"; begin L.Insert(); L.Mark(true); end;
        [Test] procedure SetsTheRecFilter() var L: Record \"Log Row\"; begin L.Insert(); L.SetRecFilter(); end;
        [Test] procedure TakesTheRecordIdByRecordRef() var R: RecordRef; I: RecordId; begin R.Open(Database::\"Log Row\"); R.Insert(); I := R.RecordId(); end;
        [Test] procedure InsertsAgainByRecordRef() var R: RecordRef; begin R.Open(Database::\"Log Row\"); R.Insert(); R.Insert(); end; }";

// Every method on a buffer that holds the appended key refuses, by Record and by RecordRef, also on a copy, unless it reads
// neither the key nor the buffer (records/appended_key.rs); a write of the key field drops the mark.
#[test]
fn a_method_that_reads_the_appended_key_refuses() {
    let (o, _) = run_appends(KEY_READER_TESTS);
    assert_eq!(o.len(), 9, "{o:?}");
    for (name, outcome) in &o[..2] {
        assert_eq!(*outcome, Outcome::Pass, "{name}: {o:?}");
    }
    for (name, outcome) in &o[2..] {
        assert!(
            not_run_for(outcome, "AutoIncrement key of a row appended"),
            "{name}: {o:?}"
        );
    }
}

const HOST_ARGUMENT_TESTS: &str = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
    page 60913 \"Log Card\" { PageType = Card; SourceTable = \"Log Row\"; layout { area(Content) { field(Note; Rec.Note) { } } } }
    codeunit 60912 T { Subtype = Test;
        procedure Take(L: Record \"Log Row\") begin Page.Run(Page::\"Log Card\", L); end;
        [Test] procedure CopiesTheBuffer() var L: Record \"Log Row\"; C: Record \"Log Row\"; begin L.Insert(); C.Copy(L); end;
        [Test] procedure ClearsTheBuffer() var L: Record \"Log Row\"; begin L.Insert(); Clear(L); end;
        [Test] procedure RunsAPage() var L: Record \"Log Row\"; begin L.Insert(); Page.Run(Page::\"Log Card\", L); end;
        [Test] procedure RunsAPageModal() var L: Record \"Log Row\"; begin L.Insert(); Page.RunModal(Page::\"Log Card\", L); end;
        [Test] procedure SetsThePageRecord() var L: Record \"Log Row\"; P: Page \"Log Card\"; begin L.Insert(); P.SetRecord(L); end;
        [Test] procedure PassesItToAProcedure() var L: Record \"Log Row\"; begin L.Insert(); Take(L); end;
        [Test] procedure RunsAPageOnAVariant() var L: Record \"Log Row\"; V: Variant; begin L.Insert(); V := L; Page.Run(Page::\"Log Card\", V); end; }";

// A buffer that holds the appended key, as an argument of a builtin that takes the record (a page's Run, RunModal,
// SetRecord, by value through a procedure or as a Variant), refuses (`Session::appended_key_args`); Copy and Clear only
// move the buffer and run.
#[test]
fn a_host_that_takes_the_appended_buffer_refuses() {
    let (o, _) = run_appends(HOST_ARGUMENT_TESTS);
    assert_eq!(o.len(), 7, "{o:?}");
    for (name, outcome) in &o[..2] {
        assert_eq!(*outcome, Outcome::Pass, "{name}: {o:?}");
    }
    for (name, outcome) in &o[2..] {
        assert!(
            not_run_for(outcome, "AutoIncrement key of a row appended"),
            "{name}: {o:?}"
        );
    }
}

// The same buffer as a RecordRef, FieldRef, a Variant holding one, an array element or a procedure's parameter: each shape in
// a codeunit of its own (a refusal while a test runs marks the later tests of its codeunit), each refused by
// `holds_marked_buffer`.
#[test]
fn a_host_that_takes_a_ref_to_the_appended_buffer_refuses() {
    let shapes = [
        "R.GetTable(L); V := R; Page.Run(Page::\"Log Card\", V);",
        "R.GetTable(L); V := R; Page.RunModal(Page::\"Log Card\", V);",
        "R.GetTable(L); TakeRef(R);",
        "R.GetTable(L); F := R.Field(1); V := F; Page.Run(Page::\"Log Card\", V);",
        "A[1].Insert(); Page.Run(Page::\"Log Card\", A[1]);",
    ];
    for shape in shapes {
        let tests = format!(
            "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
            page 60913 \"Log Card\" {{ PageType = Card; SourceTable = \"Log Row\"; layout {{ area(Content) {{ field(Note; Rec.Note) {{ }} }} }} }}
            codeunit 60912 T {{ Subtype = Test;
                procedure TakeRef(R: RecordRef) var V: Variant; begin V := R; Page.Run(Page::\"Log Card\", V); end;
                [Test] procedure Shape() var L: Record \"Log Row\"; A: array[2] of Record \"Log Row\"; R: RecordRef; F: FieldRef; V: Variant; begin L.Insert(); {shape} end; }}"
        );
        let (o, _) = run_appends(&tests);
        assert_eq!(o.len(), 1, "{shape}: {o:?}");
        assert!(
            not_run_for(&o[0].1, "AutoIncrement key of a row appended"),
            "{shape}: {o:?}"
        );
    }
}

// The gate of the appended key runs before every early return of `fieldref_op` and `recordref_op_inner` (review round 6 of
// the change log pull request): a user-name FieldRef (`LibraryValue::UserNameFieldRef`, which shares the marked buffer) answers
// Number, Class, Type, Length and Name, as every FieldRef does on a marked buffer, and refuses CalcField and GetFilter (Value
// passes the gate and keeps its own refusal before CalcField);
// RecordRef Open, Close, GetTable and Copy move the buffer and run, Get(RecordId) reads it and refuses.
#[test]
fn a_user_name_fieldref_on_the_appended_buffer_runs_only_what_reads_no_field() {
    let shape = |body: &str| {
        format!(
            "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
            codeunit 60912 T {{ Subtype = Test;
                [Test] procedure Shape() var L: Record \"Log Row\"; R: RecordRef; F: FieldRef; V: Variant; I: RecordId; begin L.Insert(); R.GetTable(L); {body} end; }}"
        )
    };
    let runs = [
        "F := R.Field(2000000006); if (F.Number() <> 2000000006) or (F.Name() = '') or (F.Length() <> 80) then Error('m');",
    ];
    let refuses = [
        "F := R.Field(2000000006); F.CalcField(); V := F.Value();",
        "F := R.Field(2000000006); V := F.GetFilter();",
    ];
    for body in runs {
        let (o, _) = run_appends(&shape(body));
        assert_eq!(o[0].1, Outcome::Pass, "{body}: {o:?}");
    }
    for body in refuses {
        let (o, _) = run_appends(&shape(body));
        assert!(
            not_run_for(&o[0].1, "AutoIncrement key of a row appended"),
            "{body}: {o:?}"
        );
    }
    let moves = [
        "R.Close();",
        "S.GetTable(K);",
        "S.Open(Database::\"Log Row\"); R.Copy(S);",
    ];
    for body in moves {
        let tests = format!(
            "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
            codeunit 60912 T {{ Subtype = Test;
                [Test] procedure Shape() var L: Record \"Log Row\"; K: Record Other; R: RecordRef; S: RecordRef; begin L.Insert(); R.GetTable(L); {body} end; }}"
        );
        let (o, _) = run_appends(&tests);
        assert_eq!(o[0].1, Outcome::Pass, "{body}: {o:?}");
    }
    // The id is of a row of `Mine`, a table no login wrote, so only the gate of `R.Get` can refuse.
    let get = "table 60913 Mine { fields { field(1; No; Code[10]) { } } keys { key(PK; No) { } } }
        codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 60912 T { Subtype = Test;
            [Test] procedure Shape() var L: Record \"Log Row\"; M: Record Mine; R: RecordRef; I: RecordId; begin M.No := 'A'; M.Insert(); I := M.RecordId(); L.Insert(); R.GetTable(L); if R.Get(I) then; end; }";
    let (o, _) = run_appends(get);
    assert!(not_run_for(&o[0].1, "AutoIncrement key of a row appended"), "{o:?}");
}
