//! What a later login of a partner dependency app does otherwise than the test session's (al-runner issue 12677,
//! assumption `partner-login-isolated-storage`; runner PR 12721, review round 3). Each shape is a partner app of its own.

use crate::partner_login_strict::{SYS, app, manifest};
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

/// The partner app's id, a Guid so that `NavApp.GetCurrentModuleInfo` answers.
const PARTNER_ID: &str = "0c8b7e52-3f0a-4d3e-9a54-6f1d2b7c1267";

/// Runs `test`, one test of one codeunit that reads isolated storage, beside a partner app whose login subscriber runs
/// `login`.
fn run(login: &str, test: &str) -> CorpusRuntime {
    run_with("", login, test)
}

/// [`run`] with the further test app objects `objects`. Any install codeunit runs the partner's login in its install
/// session first, which takes the first branch of [`by_flag`] there.
fn run_with(objects: &str, login: &str, test: &str) -> CorpusRuntime {
    run_apps("", objects, login, test)
}

/// [`run_with`] with the further partner app objects `more`.
fn run_apps(more: &str, objects: &str, login: &str, test: &str) -> CorpusRuntime {
    run_opts(more, objects, login, test, &RunOptions::default())
}

/// [`run_apps`] with the run options `opts`.
fn run_opts(more: &str, objects: &str, login: &str, test: &str, opts: &RunOptions) -> CorpusRuntime {
    let body = format!("if IsolatedStorage.Contains('Unused') then; {test}");
    run_body(more, objects, login, &body, opts)
}

/// [`run_opts`] with the whole body of the test, which reads no key of its own accord.
pub(crate) fn run_body(more: &str, objects: &str, login: &str, body: &str, opts: &RunOptions) -> CorpusRuntime {
    let codeunit = format!(
        "Subtype = Test; [Test] procedure A1() var R: Record Row; Pub: Codeunit Pub; T: Text; N: Integer;
            begin {body} end;"
    );
    run_codeunit(more, objects, login, &codeunit, opts)
}

/// [`run_body`] with the whole text of the test codeunit, its properties and tests.
pub(crate) fn run_codeunit(more: &str, objects: &str, login: &str, codeunit: &str, opts: &RunOptions) -> CorpusRuntime {
    run_beside("", more, objects, login, codeunit, opts)
}

/// [`run_codeunit`] with the further objects `microsoft` of Microsoft's app.
pub(crate) fn run_beside(
    microsoft: &str,
    more: &str,
    objects: &str,
    login: &str,
    codeunit: &str,
    opts: &RunOptions,
) -> CorpusRuntime {
    let partner = format!(
        "{more} table 60900 Row {{ fields {{ field(1; K; Code[10]) {{ }} field(2; V; Integer) {{ }} }} }}
        codeunit 60901 Sub {{ EventSubscriberInstance = Manual;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnProbe', '', false, false)]
            local procedure P(var Hits: Text) begin Hits += 'x'; end; }}
        codeunit 60900 Pub {{ procedure Raise() Hits: Text begin OnProbe(Hits); end;
            procedure Stage() T: Text begin if IsolatedStorage.Get('Stage', T) then; end;
            [IntegrationEvent(false, false)] local procedure OnProbe(var Hits: Text) begin end; }}
        codeunit 60902 Holder {{ SingleInstance = true; var Sub: Codeunit Sub;
            procedure Bind() begin BindSubscription(Sub); end; }}
        codeunit 60904 Fails {{ trigger OnRun() begin Error('later'); end; }}
        table 2000000041 Field {{ DataPerCompany = false; fields {{ field(1; TableNo; Integer) {{ }} field(2; \"No.\"; Integer) {{ }} }}
            keys {{ key(PK; TableNo, \"No.\") {{ }} }} }}
        enum 60905 Kind {{ Extensible = true; value(0; None) {{ }} value(1; One) {{ }} }}
        codeunit 60903 DepLogin {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L()
            var R: Record Row; H: Codeunit Holder; T: Text; N: Integer; D: Decimal; Fields: Record Field; Ref: RecordRef;
                Info: ModuleInfo; Kind: Enum Kind; J: JsonObject; L: List of [Text]; Pub: Codeunit Pub; Version: BigInteger; Id: RecordId;
            begin {login} end; }}"
    );
    let src = format!("{objects}\ncodeunit 60951 A {{ {codeunit} }}");
    CorpusRuntime::try_run_suites_with(
        vec![
            app("main", &[PARTNER_ID], &src),
            app(PARTNER_ID, &["dep"], &partner),
            app("dep", &[], &format!("{SYS} {microsoft}")),
        ],
        vec![
            al_sema::AppKind::Workspace,
            al_sema::AppKind::Dependency,
            al_sema::AppKind::Dependency,
        ],
        &[manifest("Me"), manifest("Probe"), manifest("Microsoft")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    )
    .expect("the run starts")
}

/// `first` in the first login, `later` in each one after it.
fn by_flag(first: &str, later: &str) -> String {
    format!(
        "if IsolatedStorage.Contains('Init') then begin {later} end else begin IsolatedStorage.Set('Init', '1'); {first} end;"
    )
}

/// Whether the codeunit was not run, or its test's read of isolated storage was refused (every test here reads a key first).
pub(crate) fn refused(outcome: &Outcome) -> bool {
    matches!(outcome, Outcome::NotRun(why) if [
        "changed isolated storage, which this test codeunit can read",
        "a read of isolated storage after a login subscriber of a dependency app changed it",
    ].iter().any(|text| why.contains(text)))
}

fn assert_not_run(rt: &CorpusRuntime) {
    let [result] = rt.results() else {
        panic!("one test: {}", rt.results().len());
    };
    assert!(refused(&result.outcome), "{:?}", result.outcome);
}

// BC has logged in before the test session, so the row, the change, the binding and the filter of the later login are there.
#[test]
fn a_row_only_a_later_login_inserts() {
    let login = by_flag("", "R.K := 'NEW'; if R.Insert() then;");
    assert_not_run(&run(&login, "if not R.Get('NEW') then Error('no row');"));
}

#[test]
fn a_row_only_a_later_login_modifies() {
    // The row is there before the run's logins: installed by the test app, after the partner's install session, in which
    // the login found no row and did nothing.
    let row = "codeunit 60950 Inst { Subtype = Install;
        trigger OnInstallAppPerCompany() var R: Record Row; begin R.K := 'OLD'; R.Insert(); end; }";
    let login = format!(
        "if R.Get('OLD') then begin {} end;",
        by_flag("", "R.V := 1; R.Modify();")
    );
    assert_not_run(&run_with(
        row,
        &login,
        "R.Get('OLD'); if R.V <> 1 then Error('V %1', R.V);",
    ));
}

#[test]
fn a_binding_only_a_later_login_leaves() {
    let login = by_flag("", "H.Bind();");
    assert_not_run(&run(&login, "if Pub.Raise() <> 'x' then Error('not bound');"));
}

#[test]
fn a_group_1_filter_only_a_later_login_leaves() {
    let login = by_flag("", "R.FilterGroup(1); R.SetRange(V, 1); R.FilterGroup(0);");
    let test = "R.FilterGroup(1); if R.GetFilter(V) <> '1' then Error('no filter');";
    assert_not_run(&run(&login, test));
}

#[test]
fn a_random_seed_only_a_later_login_sets() {
    let login = by_flag("", "Randomize(5);");
    assert_not_run(&run(&login, "N := Random(10);"));
}

/// A value that changes at login `at`, counted in a key the test does not read.
fn a_value_that_changes_at_login(at: u32) {
    let login = format!(
        "if IsolatedStorage.Get('Count', T) then Evaluate(N, T); N += 1; IsolatedStorage.Set('Count', Format(N));
        if N >= {at} then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');"
    );
    assert_not_run(&run(&login, "IsolatedStorage.Get('Stage', T);"));
}

#[test]
fn a_value_that_changes_at_the_third_login() {
    a_value_that_changes_at_login(3);
}

#[test]
fn a_value_that_changes_at_the_fourth_login() {
    a_value_that_changes_at_login(4);
}

#[test]
fn a_value_that_changes_at_the_tenth_login() {
    a_value_that_changes_at_login(10);
}

/// `Stage` once `n` logins were counted: no login these runs make reaches 5.
fn stage(n: &str) -> String {
    format!("if {n} >= 5 then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');")
}

/// A login that counts in the row `key` of table `Row`.
fn counts_in_a_row(key: &str) -> String {
    format!(
        "if not R.Get('{key}') then begin R.K := '{key}'; R.Insert(); end; R.V += 1; R.Modify(); {}",
        stage("R.V")
    )
}

#[test]
fn a_count_in_a_table() {
    assert_not_run(&run(&counts_in_a_row("N"), ""));
}

// The refused install code leaves its tables unknown, and the session open watches those.
#[test]
fn a_count_in_a_table_beside_a_skipped_install() {
    let skipped = "table 60960 Src { fields { field(1; K; Integer) { } field(2; A; Text[50]) { } } }
        table 60961 Dst { fields { field(1; K; Integer) { } field(2; A; Code[10]) { } } }
        codeunit 60950 Inst { Subtype = Install;
            trigger OnInstallAppPerCompany() var D: DataTransfer; S: Record Src; T: Record Dst;
            begin S.K := 1; S.Insert(); T.K := 1; T.Insert(); D.SetTables(Database::Src, Database::Dst);
                D.AddJoin(S.FieldNo(A), T.FieldNo(A)); D.AddFieldValue(S.FieldNo(K), T.FieldNo(K)); D.CopyFields(); end; }";
    // The install session's login stored `Stage` already: `At` is what the test session's changes. A login that changes no
    // entry leaves the codeunit to main's answer, which runs it.
    let login = format!(
        "IsolatedStorage.Set('At', Format(CurrentDateTime(), 0, 9)); {}",
        counts_in_a_row("N")
    );
    assert_not_run(&run_with(skipped, &login, ""));
}

/// The login of the partner app changes a key of its own; the app under test counts the logins, in `count`, and stores
/// `Stage`.
fn the_app_under_test_counts(event: &str, count: &str) {
    let own = format!(
        "table 60960 Cnt {{ fields {{ field(1; K; Code[10]) {{ }} field(2; V; Integer) {{ }} }} }}
        codeunit 60950 Own {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", '{event}', '', false, false)]
            local procedure L() var C: Record Cnt; T: Text; N: Integer; begin {count} {} end; }}",
        stage("N")
    );
    assert_not_run(&run_with(
        &own,
        "IsolatedStorage.Set('Fixed', '1');",
        "IsolatedStorage.Get('Stage', T); if T <> 'ready' then Error('stage %1', T);",
    ));
}

#[test]
fn a_count_of_the_app_under_test_in_a_table() {
    the_app_under_test_counts(
        "OnCompanyOpenCompleted",
        "if not C.Get('N') then begin C.K := 'N'; C.Insert(); end; C.V += 1; C.Modify(); N := C.V;",
    );
}

#[test]
fn a_count_of_the_app_under_test_in_isolated_storage() {
    let count = "if IsolatedStorage.Get('N', T) then Evaluate(N, T); N += 1; IsolatedStorage.Set('N', Format(N));";
    the_app_under_test_counts("OnCompanyOpen", count);
    the_app_under_test_counts("OnCompanyOpenCompleted", count);
}

// No row is left, but the counter goes on.
#[test]
fn a_count_in_an_auto_increment_key() {
    let table = "table 60960 Auto { fields { field(1; No; Integer) { AutoIncrement = true; } } }
        codeunit 60950 Own {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure L() var A: Record Auto; N: Integer;
            begin A.Insert(); N := A.No; A.Delete(); STAGE end; }";
    assert_not_run(&run_with(
        &table.replace("STAGE", &stage("N")),
        "IsolatedStorage.Set('Fixed', '1');",
        "IsolatedStorage.Get('Stage', T); if T <> 'ready' then Error('stage %1', T);",
    ));
}

// The logins before the test session are of its day and of earlier ones: neither count may be missed.
#[test]
fn a_count_of_the_logins_of_one_day_or_of_the_days() {
    for (same, other) in [("N += 1", "N := 1"), ("", "N += 1")] {
        let login = format!(
            "if IsolatedStorage.Get('Count', T) then Evaluate(N, T);
            if IsolatedStorage.Get('Day', T) and (T = Format(Today())) then begin {same} end else begin {other} end;
            IsolatedStorage.Set('Day', Format(Today())); IsolatedStorage.Set('Count', Format(N)); {}",
            stage("N")
        );
        assert_not_run(&run(&login, ""));
    }
}

// The row is the same after each login but for its row version, which BC moves at each Modify.
#[test]
fn a_change_of_the_row_version_the_login_reads() {
    let login = "if not R.Get('N') then begin R.K := 'N'; R.Insert(); IsolatedStorage.Set('V', Format(R.SystemRowVersion)); end;
        R.Modify(); R.Get('N'); IsolatedStorage.Get('V', T); Evaluate(B, T);
        if R.SystemRowVersion > B + 5 then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    assert_not_run(&run(
        &login.replace("Evaluate(B, T)", "Evaluate(N, T)").replace("> B", "> N"),
        "",
    ));
}

// The database counter behind the row versions is not data: the logins here read alike what BC's would not.
#[test]
fn a_login_that_reads_the_last_used_row_version() {
    assert_not_run(&run(
        "IsolatedStorage.Set('V', Format(Database.LastUsedRowVersion()));",
        "",
    ));
}

// The test session's own login does not read it, the logins after an earlier one do (review round 5).
#[test]
fn a_later_login_that_reads_the_last_used_row_version() {
    let login = by_flag(
        "IsolatedStorage.Set('Stage', 'new');",
        "if Database.LastUsedRowVersion() > 1000000000 then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');",
    );
    assert_not_run(&run(&login, ""));
}

// State of the server that no login here hands on to the next one, so each of them finds it as the first did (review
// round 5): the scheduled tasks, the encryption key, the media store. And what a login before the last app was installed
// may find otherwise: the apps, the objects, the fields of a table, the values of an enum.
#[test]
fn a_login_that_uses_state_outside_the_data() {
    let stage = |ready: &str| {
        format!("if {ready} then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');")
    };
    let of_row = |ready: &str| format!("Ref.Open(Database::Row); {}", stage(ready));
    let mut ran = Vec::new();
    for login in [
        stage("NavApp.GetModuleInfo('11111111-2222-3333-4444-555555555555', Info)"),
        format!(
            "NavApp.GetCurrentModuleInfo(Info); {}",
            stage("Info.DataVersion().Major() > 0")
        ),
        format!(
            "Fields.SetRange(TableNo, Database::Row); {}",
            stage("Fields.Count() > 2")
        ),
        stage("Session.GetExecutionContext() = ExecutionContext::Normal"),
        stage("Kind.Names().Count() > 2"),
        of_row("Ref.FieldCount() > 2"),
        of_row("Ref.FieldExist(60990)"),
        of_row("Ref.KeyCount() > 1"),
        stage("Guid.CreateSequentialGuid() <> CreateGuid()"),
        stage("GetLastErrorText() <> ''"),
        format!(
            "{} if EncryptionKeyExists() then DeleteEncryptionKey();",
            stage("not EncryptionKeyExists()")
        ),
        format!(
            "{} TaskScheduler.CreateTask(60900, 0);",
            stage("TaskScheduler.TaskExists(CreateGuid())")
        ),
        stage("TaskScheduler.CanCreateTask()"),
        stage("Media.FindOrphans().Count() > 0"),
        stage("MediaSet.FindOrphans().Count() > 0"),
        stage("Random(10) > 20"),
        "IsolatedStorage.Set('Stage', 'new'); Session.ApplicationArea('#Later');".to_string(),
    ] {
        let rt = run(&login, "");
        let outcome = rt.results().first().map(|result| result.outcome.clone());
        if !outcome.as_ref().is_some_and(refused) {
            ran.push(format!("{login}\n  {outcome:?}"));
        }
    }
    assert!(ran.is_empty(), "{} ran:\n{}", ran.len(), ran.join("\n"));
}

/// The shapes of `shapes` (objects of the app under test, login) whose codeunit ran.
fn that_ran(shapes: &[(&str, &str)]) -> Vec<String> {
    let mut ran = Vec::new();
    for (objects, login) in shapes {
        let rt = run_with(objects, login, "");
        let outcome = rt.results().first().map(|result| result.outcome.clone());
        if !outcome.as_ref().is_some_and(refused) {
            ran.push(format!("{objects}\n{login}\n  {outcome:?}"));
        }
    }
    ran
}

// The app under test is installed after the partner app, so a login at the publish of the partner app ran without its
// code, objects, declarations and install code (review round 6).
#[test]
fn a_login_that_meets_an_app_installed_later() {
    let once = |value: &str| {
        format!("if not IsolatedStorage.Contains('K') then begin T := {value}; IsolatedStorage.Set('K', T); end;")
    };
    let stage = |ready: &str| {
        format!("if {ready} then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');")
    };
    let raised = once("'v' + Pub.Raise()");
    let inserted = format!(
        "if not IsolatedStorage.Contains('K') then begin R.K := 'E'; R.Insert(true); R.Delete(); end; {}",
        once("Format(R.V)")
    );
    let shapes = [
        (
            "codeunit 60950 Late { [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnProbe', '', false, false)]
                local procedure P(var Hits: Text) begin Hits := 'test'; end; }",
            raised.as_str(),
        ),
        (
            "codeunit 60950 Late { [EventSubscriber(ObjectType::Table, Database::Row, 'OnBeforeInsertEvent', '', false, false)]
                local procedure P(var Rec: Record Row) begin Rec.V := 5; end; }",
            inserted.as_str(),
        ),
        (
            "tableextension 60950 Late extends Row { trigger OnBeforeInsert() begin Rec.V := 5; end; }",
            inserted.as_str(),
        ),
        (
            "codeunit 60950 Late { [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
                local procedure P() begin end; }",
            "IsolatedStorage.Set('K', 'v');",
        ),
        (
            "codeunit 60950 Late { trigger OnRun() begin end; }",
            &stage("Codeunit.Run(60950)"),
        ),
        ("codeunit 60950 Late { }", &stage("Codeunit.Run(60950)")),
        (
            "table 60950 Late { fields { field(1; K; Code[10]) { } } }",
            "Ref.Open(60950); IsolatedStorage.Set('K', Ref.Name());",
        ),
        (
            "tableextension 60950 Late extends Row { fields { field(60950; Added; Integer) { } } }",
            "Ref.Open(Database::Row); IsolatedStorage.Set('K', Format(Ref.Field(60950).Number()));",
        ),
        (
            "tableextension 60950 Late extends Row { fields { modify(V) { Caption = 'Later'; } } }",
            "IsolatedStorage.Set('K', R.FieldCaption(V));",
        ),
        (
            "enumextension 60950 Late extends Kind { value(60950; Added) { } }",
            &stage("Evaluate(Kind, 'Added')"),
        ),
        (
            "table 60950 Late { fields { field(1; K; Code[10]) { } } }",
            &stage("Evaluate(Id, 'Late: A')"),
        ),
    ];
    let ran = that_ran(&shapes);
    assert!(ran.is_empty(), "{} ran:\n{}", ran.len(), ran.join("\n"));
}

// The per-database install code of the app under test runs before any login of its install session, so the test session's
// login finds the row, and the login at the publish of the partner app did not (review round 7).
#[test]
fn a_login_that_finds_what_per_database_install_code_of_a_later_app_writes() {
    let shared = "table 60956 Shared { DataPerCompany = false; fields { field(1; K; Code[10]) { } } }";
    let once = "if not IsolatedStorage.Contains('Stage') then if Codeunit.Run(Codeunit::SharedHas) then
        IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    let partner = format!(
        "{shared} codeunit 60957 SharedHas {{ trigger OnRun() var S: Record Shared; begin S.Get('SETUP'); end; }}"
    );
    let late = "codeunit 60950 Inst { Subtype = Install;
            trigger OnInstallAppPerDatabase() begin Codeunit.Run(Codeunit::Makes); end; }
        codeunit 60958 Makes { trigger OnRun() var S: Record Shared; begin S.K := 'SETUP'; S.Insert(); end; }";
    assert_not_run(&run_apps(&partner, late, once, ""));
}

// An Extension Triggers subscriber of a later app is install code too: the replay runs it at its place.
#[test]
fn a_login_that_finds_what_an_install_subscriber_of_a_later_app_writes() {
    let once = "if not IsolatedStorage.Contains('Stage') then if R.Get('SETUP') then
        IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    let anew = "if R.Get('SETUP') then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    let late = |event: &str| {
        format!(
            "codeunit 60950 Inst {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", '{event}', '', false, false)]
                local procedure P() var R: Record Row; begin R.K := 'SETUP'; if R.Insert() then; end; }}"
        )
    };
    let reads = "T := Pub.Stage(); if T <> 'ready' then Error(T);";
    assert_passes(&run_with(&late("OnInstallAppPerCompany"), anew, reads));
    // Per database, the install session's login already follows the subscriber, and the publish login of the partner app
    // did not. The table a login reads there is also one the run does not know.
    let rt = run_with(&late("OnInstallAppPerDatabase"), once, reads);
    let [result] = rt.results() else {
        panic!("one test");
    };
    assert!(matches!(result.outcome, Outcome::NotRun(_)), "{:?}", result.outcome);
}

// A login that stores its answer anew each time: the test session's finds the row of the later app's install code, so what
// the logins before it stored is gone.
#[test]
fn a_login_that_stores_anew_what_install_code_of_a_later_app_writes_runs() {
    let login =
        "if R.Get('SETUP') then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    let test = "T := Pub.Stage(); if T <> 'ready' then Error(T);";
    for write in [
        "var R: Record Row; begin R.K := 'SETUP'; R.Insert(); end;",
        "var Ref: RecordRef; begin Ref.Open(60900); Ref.Field(1).Value('SETUP'); Ref.Insert(); end;",
    ] {
        let late = format!("codeunit 60950 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() {write} }}");
        assert_passes(&run_with(&late, login, test));
    }
}

// A filter text names a value of an enum, so a login before the app that adds the value was there finds none (review
// round 7). A filter on a field of another type cannot tell.
#[test]
fn a_login_that_filters_on_an_enum_value_of_a_later_app() {
    let partner = "table 60956 Kinds { fields { field(1; K; Code[10]) { } field(2; Kind; Enum Kind) { } } }
        codeunit 60957 HasValue { trigger OnRun() var Kinds: Record Kinds; begin Kinds.SetFilter(Kind, 'Added'); end; }
        codeunit 60958 HasKey { trigger OnRun() var Kinds: Record Kinds; begin Kinds.SetFilter(K, 'Added'); end; }";
    let late = "enumextension 60950 Late extends Kind { value(60950; Added) { } }";
    let login = |asks: &str| {
        format!(
            "if Codeunit.Run(Codeunit::{asks}) then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');"
        )
    };
    assert_passes(&run_apps(partner, late, &login("HasKey"), ""));
    assert_not_run(&run_apps(partner, late, &login("HasValue"), ""));
}

// What the app under test adds and no login meets changes nothing.
#[test]
fn a_login_that_meets_nothing_of_an_app_installed_later_runs() {
    let objects = "codeunit 60950 Inst { Subtype = Install;
            trigger OnInstallAppPerCompany() var Own: Record Own; begin Own.K := 'O'; Own.Insert(); end; }
        table 60952 Own { fields { field(1; K; Code[10]) { } } }
        enumextension 60953 KindLate extends Kind { value(60953; Added) { } }
        tableextension 60954 RowLate extends Row { fields { field(60954; Added; Integer) { } } }
        codeunit 60955 Late { [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnProbe', '', false, false)]
            local procedure P(var Hits: Text) begin Hits := 'test'; end; }";
    let login =
        "R.K := 'E'; if R.Insert(true) then; Ref.Open(Database::Row); Ref.Field(2).Value(1); Kind := Enum::Kind::One;
        IsolatedStorage.Set('K', Format(Ref.Field(2).Value()) + Format(Kind));";
    assert_passes(&run_with(objects, login, ""));
}

// BC moves the counter behind SystemRowVersion at other work too, so a login there may find another value than any login
// here (review round 6).
#[test]
fn a_login_that_reads_a_row_version() {
    let stage = |ready: &str| {
        format!(
            "R.K := 'V'; R.Insert(); {ready} then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new'); R.Delete();"
        )
    };
    let shapes = [
        stage("Version := R.SystemRowVersion; if Version > 1000000000"),
        stage("if R.SystemRowVersion > 1000000000"),
        stage("Ref.GetTable(R); Version := Ref.Field(0).Value(); if Version > 1000000000"),
        stage("Ref.GetTable(R); Version := Ref.Field(R.FieldNo(SystemRowVersion)).Value(); if Version > 1000000000"),
        stage("R.SetFilter(SystemRowVersion, '>%1', 1000000000); if not R.IsEmpty()"),
        stage("R.SetRange(SystemRowVersion, 1000000000, 2000000000); if R.FindFirst()"),
    ];
    let shapes: Vec<(&str, &str)> = shapes.iter().map(|login| ("", login.as_str())).collect();
    let ran = that_ran(&shapes);
    assert!(ran.is_empty(), "{} ran:\n{}", ran.len(), ran.join("\n"));
}

// Values, rows through references and the app's own facts are within what is compared.
#[test]
fn a_login_that_works_on_values_and_rows_runs() {
    let login = "J.Add('a', 1); J.WriteTo(T); L.Add(T); IsolatedStorage.Set('J', L.Get(1));
        NavApp.GetCurrentModuleInfo(Info); IsolatedStorage.Set('App', Info.Name() + Format(Info.AppVersion()));
        Ref.Open(Database::Row); Ref.Field(1).Value('K'); if not Ref.Insert() then Ref.Modify(); Ref.Delete(); Ref.Close();
        Kind := Enum::Kind::One; IsolatedStorage.Set('Kind', Format(Kind.AsInteger())); Session.LogMessage('0', 'login',
        Verbosity::Normal, DataClassification::SystemMetadata, TelemetryScope::ExtensionPublisher, 'a', 'b');";
    assert_passes(&run(login, ""));
}

// The last error a later login leaves is not the test session's.
#[test]
fn a_last_error_only_a_later_login_leaves() {
    let login = by_flag("", "if not Codeunit.Run(60904) then;");
    assert_not_run(&run(&login, "T := GetLastErrorText();"));
}

// What a login stores of its own session, and a row it makes only once, do not depend on the logins before it.
#[test]
fn a_login_that_stores_its_own_session_runs() {
    let login = "IsolatedStorage.Set('Session', Format(SessionId())); IsolatedStorage.Set('At', Format(CurrentDateTime(), 0, 9));
        IsolatedStorage.Set('Id', CreateGuid()); R.K := 'S'; R.V := SessionId(); if not R.Insert() then R.Modify(); R.Delete();";
    let rt = run(login, "");
    let [result] = rt.results() else {
        panic!("one test");
    };
    assert_eq!(result.outcome, Outcome::Pass);
}

fn assert_passes(rt: &CorpusRuntime) {
    let [result] = rt.results() else {
        panic!("one test: {}", rt.results().len());
    };
    assert_eq!(result.outcome, Outcome::Pass);
}

// Each login before the test session's leaves a key of its own. AL cannot list the keys, and no code knows those ids.
#[test]
fn a_key_named_by_the_session_runs() {
    assert_passes(&run("IsolatedStorage.Set('Sid-' + Format(SessionId()), 'x');", ""));
    assert_passes(&run(
        "IsolatedStorage.Set(Format(SessionId(), 0, 9) + '-Sid', Format(CurrentDateTime(), 0, 9), DataScope::User);",
        "",
    ));
}

// The id of an earlier login stays in a row, in another key's value or in a key that has no id in its name.
#[test]
fn a_key_named_by_the_session_whose_id_is_kept() {
    let key = "IsolatedStorage.Set('Sid-' + Format(SessionId()), 'x');";
    for kept in [
        "R.K := Format(SessionId()); if R.Insert() then;",
        "R.K := 'FIRST'; R.V := SessionId(); if R.Insert() then;",
        "if IsolatedStorage.Get('Last', T) then IsolatedStorage.Set('Before', T); IsolatedStorage.Set('Last', Format(SessionId()));",
        "if IsolatedStorage.Get('All', T) then; IsolatedStorage.Set('All', T + ',' + Format(SessionId()));",
    ] {
        assert_not_run(&run(&format!("{key} {kept}"), ""));
    }
}

// A number made from the id is not the id: a longer number, the next one, one without its last digit.
#[test]
fn a_key_named_by_another_number() {
    for number in [
        "'1' + Format(SessionId())",
        "Format(SessionId()) + '0'",
        "Format(SessionId() + 1)",
        "Format(SessionId() div 10)",
        "CreateGuid()",
    ] {
        assert_not_run(&run(&format!("IsolatedStorage.Set('Sid-' + {number}, 'x');"), ""));
    }
}

// The key has the id, and the login branches on how many logins there were.
#[test]
fn a_key_named_by_the_session_beside_a_count() {
    let login = format!(
        "IsolatedStorage.Set('Sid-' + Format(SessionId()), 'x'); {}",
        counts_in_a_row("N")
    );
    assert_not_run(&run(&login, ""));
}

// A login without a client is one that ran aside: the test session's login does not take this assumption itself, and what
// the run serves rests on what those logins did.
#[test]
fn an_assumption_only_another_login_takes_is_the_codeunits() {
    let login = "IsolatedStorage.Set('Fixed', '1'); if not GuiAllowed() then D := Power(1.23456789, 9);";
    // The key is the partner app's, which the test app cannot read: the test only has to pass.
    let rt = run(login, "T := 'ok';");
    let [result] = rt.results() else {
        panic!("one test");
    };
    assert_eq!(result.outcome, Outcome::Pass);
    let ids: Vec<&str> = result.assumptions.iter().map(|a| a.info().id).collect();
    assert!(ids.contains(&"power-whole-exponent-products"), "{ids:?}");
}

// The run keeps what the other logins left for the codeunits that start alike, so a codeunit gets the same result on any
// test thread as on one.
#[test]
fn codeunits_on_several_test_threads_settle_as_on_one() {
    let readers: String = (60962..60969)
        .map(|id| {
            format!(
                "codeunit {id} A{id} {{ Subtype = Test; [Test] procedure A1() var Pub: Codeunit Pub; T: Text;
                    begin if IsolatedStorage.Contains('Unused') then; T := Pub.Stage(); if T <> 'ready' then Error(T); end; }}\n"
            )
        })
        .collect();
    let late = "codeunit 60950 Inst { Subtype = Install;
        trigger OnInstallAppPerCompany() var R: Record Row; begin R.K := 'SETUP'; R.Insert(); end; }";
    let objects = format!("{late}\n{readers}");
    let stored =
        "if R.Get('SETUP') then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    let outcomes = |login: &str, opts: &RunOptions| {
        let rt = run_opts("", &objects, login, "", opts);
        let mut got: Vec<(u32, String)> = rt
            .results()
            .iter()
            .map(|r| (r.codeunit, format!("{:?}", r.outcome)))
            .collect();
        got.sort();
        (got, rt.phases.memory.most)
    };
    let strict = RunOptions {
        strict_order: true,
        ..Default::default()
    };
    let threads = RunOptions {
        memory: Some(al_testrun::runtime::memory::MemoryBudget {
            limit: 64 << 30,
            source: "--max-memory".into(),
            rss: std::sync::Arc::new(|| Some(1 << 20)),
            hard: false,
        }),
        ..Default::default()
    };
    // `At` makes the counting login change an entry, which a login has to for the codeunit to be judged here.
    let counts = format!(
        "IsolatedStorage.Set('At', Format(CurrentDateTime(), 0, 9)); {}",
        counts_in_a_row("N")
    );
    for (login, passes) in [(stored.to_string(), 8), (counts, 0)] {
        let (one, _) = outcomes(&login, &strict);
        let (many, most) = outcomes(&login, &threads);
        assert!(most >= 2, "{most}");
        assert_eq!(many, one);
        let passed = one.iter().filter(|(_, outcome)| outcome == "Pass").count();
        assert_eq!((one.len(), passed), (8, passes), "{one:?}");
    }
}

// Install code of a later app that the runner cannot run to its end: the test session's login meets the table the run
// does not know, as the replay's does.
#[test]
fn a_login_beside_install_code_of_a_later_app_that_cannot_run() {
    let late = "codeunit 60950 Inst { Subtype = Install;
        trigger OnInstallAppPerCompany() var R: Record Row; begin R.K := 'SETUP'; R.Insert(); GlobalLanguage(-5); end; }";
    let login =
        "if R.Get('SETUP') then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    let rt = run_with(late, login, "T := Pub.Stage(); Error(T);");
    let [result] = rt.results() else {
        panic!("one test");
    };
    assert!(
        matches!(&result.outcome, Outcome::NotRun(_)),
        "{:?} {:?}",
        result.outcome,
        result.assumptions.iter().map(|a| a.info().id).collect::<Vec<_>>()
    );
}
