//! The company open of a session `StartSession` starts (`started_open.rs`, al-vm `started_open.rs`, al-runner issue 11570).
//! The corpus pins it (corpus-pr2655:"LT COS Tests"); these tests pin the smallest shapes, and that a session keeps main's
//! answer where a subscriber cannot run.
use super::company_open_order_tests::{App, program, program_with_ids};
use super::*;
use al_builtins::assumptions::{Assumption, hit_bits, take_hit_bits};
use al_builtins::value::Value;

const BASE: &str = r#"
table 50900 Seen { fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; E; Text[250]) { } } keys { key(PK; Id) { } } }
table 50901 Other { fields { field(1; Id; Integer) { } field(2; N; Integer) { } } keys { key(PK; Id) { } } }
table 50942 Arm { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 2000000026 Integer { fields { field(1; Number; Integer) { } } keys { key(PK; Number) { } } }
codeunit 50945 Nothing { trigger OnRun() begin end; }
codeunit 50946 ReadsOther { trigger OnRun() var O: Record Other; begin if O.FindFirst() then; end; }
codeunit 50904 Started { trigger OnRun() var S: Record Seen; begin S.E := 'run'; S.Insert(); end; }
codeunit 50903 Starter
{
    procedure Start(): Text begin exit(StartOf(Codeunit::Started)); end;
    procedure StartNext(): Text begin exit(StartOf(50908)); end;
    procedure StartStatement() var Id: Integer; begin StartSession(Id, Codeunit::Started); end;
    procedure StartAsserted(): Text var S: Record Seen; T: Text; Id: Integer; begin
        asserterror StartSession(Id, Codeunit::Started);
        if S.FindSet() then repeat T += S.E + ';'; until S.Next() = 0;
        exit(T);
    end;
    procedure StartStatementId(): Text var Id: Integer; begin
        Id := -5;
        asserterror StartSession(Id, Codeunit::Started);
        exit(Format(Id - SessionId()));
    end;
    procedure StartAnsweredId(): Text var Id: Integer; A: Boolean; begin
        Id := -5;
        A := StartSession(Id, Codeunit::Started);
        exit(Format(A, 0, 9) + ':' + Format(Id - SessionId()));
    end;
    local procedure StartOf(C: Integer): Text
    var S: Record Seen; Id: Integer; T: Text;
    begin
        T := Format(StartSession(Id, C), 0, 9) + ':';
        if S.FindSet() then repeat T += S.E + ';'; until S.Next() = 0;
        exit(T + GetLastErrorText());
    end;
    procedure StartAgain(): Text var S: Record Seen; begin S.DeleteAll(); Commit(); exit(Start()); end;
    procedure StartArmed(): Text var A: Record Arm; begin A.Insert(); Commit(); exit(Start()); end;
    procedure ReadOther(): Text var O: Record Other; begin exit(Format(O.Count())); end;
    procedure ReadSeen(): Text var S: Record Seen; begin exit(Format(S.Count())); end;
}
"#;

fn sub(id: u32, event: &str, body: &str) -> String {
    format!(
        "codeunit {id} \"Sub {id}\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", '{event}', '', false, false)] local procedure S() var L: Record Seen; O: Record Other; I: Integer; begin {body} end; }}"
    )
}

/// A session of `apps` as a test codeunit under Disabled isolation enters it.
fn session(apps: &[App<'_>]) -> Session {
    session_of(program(apps))
}

fn session_of((l, engine): (al_sema::lower::Lowered, std::sync::Arc<Engine>)) -> Session {
    let mut session = Session::new(engine);
    session.in_test_codeunit = true;
    session.hub_disabled = true;
    session.begin_ui_scope(Vec::new(), None).expect("a test method");
    session.set_started_open(crate::started_open::plan(&l, &session.engine.events));
    take_hit_bits();
    session
}

fn call(session: &mut Session, routine: &str) -> String {
    call_of(session, "Starter", routine)
}

fn call_of(session: &mut Session, object: &str, routine: &str) -> String {
    match call_routine(session, object, routine) {
        Ok(Value::Text(t)) => t.to_string(),
        other => panic!("{other:?}"),
    }
}

fn call_starter(session: &mut Session, routine: &str) -> Result<Value, Signal> {
    call_routine(session, "Starter", routine)
}

fn call_routine(session: &mut Session, object: &str, routine: &str) -> Result<Value, Signal> {
    let objects = &session.engine.program.objects;
    let o = objects.iter().position(|o| o.name == object).expect("the codeunit");
    let r = objects[o]
        .routines
        .iter()
        .position(|r| r.name == routine)
        .expect("the routine");
    let inst = session.instance(o);
    session.call(o, r, inst, Vec::new()).map(|(v, _)| v)
}

/// What `Starter.Start` answers in one app under test with `subs`.
fn started(subs: &[String]) -> String {
    let src = format!("{BASE} {}", subs.concat());
    call(&mut session(&[("A", &[], &src, true)]), "Start")
}

fn marked() -> bool {
    hit_bits().has(Assumption::StartedSessionCompanyOpen)
}

/// Both events run before the started codeunit, OnCompanyOpen first (corpus-pr2655:"LT COS Tests"/CompanyOpen_AfterInsert_CallsA).
#[test]
fn a_started_session_runs_the_company_open_subscribers_before_its_codeunit() {
    let done = sub(50910, "OnCompanyOpenCompleted", "L.E := 'done'; L.Insert();");
    let open = sub(50920, "OnCompanyOpen", "L.E := 'open'; L.Insert();");
    assert_eq!(started(&[done, open]), "true:open;done;run;");
    assert!(marked());
}

/// An error of an OnCompanyOpen subscriber: StartSession answers false, the codeunit does not run, the starter's last error stays
/// empty (corpus-pr2655:"LT COS Tests"/CompanyOpen_SubscriberError).
#[test]
fn an_error_in_an_on_company_open_subscriber_makes_start_session_return_false() {
    let open = sub(50920, "OnCompanyOpen", "L.E := 'gone'; L.Insert(); Error('boom');");
    assert_eq!(started(&[open]), "false:");
}

/// The same with a Timeout answers false too, and the pass carries the Timeout assumption beside the one of the open
/// (corpus-pr3254:"LT STO Tests").
#[test]
fn a_start_with_a_timeout_whose_open_fails_carries_the_timeout_assumption() {
    let timed = "codeunit 50947 Timed { procedure Start(): Text var I: Integer; begin exit(Format(StartSession(I, Codeunit::Started, 60000), 0, 9)); end; }";
    let src = format!("{BASE} {timed} {}", sub(50920, "OnCompanyOpen", "Error('boom');"));
    assert_eq!(
        call_of(&mut session(&[("A", &[], &src, true)]), "Timed", "Start"),
        "false"
    );
    assert!(marked());
    assert!(hit_bits().has(Assumption::StartSessionTimeoutNotReached));
}

/// An error of an OnCompanyOpenCompleted subscriber ends that subscriber only (corpus-pr2655:"LT COS Tests"/CompanyOpenCompleted_SubscriberError).
#[test]
fn an_error_in_an_on_company_open_completed_subscriber_lets_the_session_go_on() {
    let first = sub(50910, "OnCompanyOpenCompleted", "L.E := 'kept'; L.Insert();");
    let second = sub(
        50920,
        "OnCompanyOpenCompleted",
        "L.E := 'gone'; L.Insert(); Error('boom');",
    );
    assert_eq!(started(&[first, second]), "true:kept;run;");
}

/// A subscriber the runner refuses while it runs, after a Commit: the session goes on as if no subscriber had run, with no mark.
#[test]
fn a_subscriber_that_cannot_run_leaves_the_session_as_if_none_had_run() {
    let first = sub(50910, "OnCompanyOpen", "L.E := 'gone'; L.Insert(); Commit();");
    let second = sub(
        50920,
        "OnCompanyOpenCompleted",
        "WorkDate(ClosingDate(Today())); L.E := 'gone'; L.Insert();",
    );
    assert_eq!(started(&[first, second]), "true:run;");
    assert!(!marked());
}

/// A test carries the ids of the open only when it reads what the open left: a row, by the reads of its table (another test's too);
/// WorkDate, by every codeunit the session runs.
#[test]
fn the_open_marks_the_tests_that_see_what_it_left() {
    let row = sub(50920, "OnCompanyOpen", "if not GuiAllowed() then O.Insert();");
    let mut s = session(&[("A", &[], &format!("{BASE} {row}"), true)]);
    assert_eq!(call(&mut s, "Start"), "true:run;");
    assert!(!marked() && !hit_bits().has(Assumption::StartedSessionHostValues));
    assert_eq!(call(&mut s, "ReadOther"), "1");
    assert!(marked() && hit_bits().has(Assumption::StartedSessionHostValues));
    take_hit_bits();
    assert_eq!(
        started(&[sub(50920, "OnCompanyOpen", "WorkDate(20180202D);")]),
        "true:run;"
    );
    assert!(marked());
}

/// A key of isolated storage and a number sequence the open made mark the test that names one, as a row does, not the one that
/// starts the session and names none.
#[test]
fn the_open_marks_the_tests_that_use_the_storage_it_changed() {
    let base = BASE.replace(
        "procedure ReadSeen()",
        "procedure Key(): Text begin exit(Format(IsolatedStorage.Contains('K'))); end;
        procedure Sequence(): Text begin exit(Format(NumberSequence.Exists('Q'))); end; procedure ReadSeen()",
    );
    let mut found = Vec::new();
    for (open, read, other) in [
        ("IsolatedStorage.Set('K', 'x');", "Key", "Sequence"),
        ("NumberSequence.Insert('Q');", "Sequence", "Key"),
    ] {
        let row = sub(50920, "OnCompanyOpen", open);
        let mut s = session(&[("A", &[], &format!("{base} {row}"), true)]);
        for step in ["Start", other, read] {
            take_hit_bits();
            found.push((step, call(&mut s, step), marked()));
        }
    }
    let run = |step, answer: &str, mark| (step, answer.to_string(), mark);
    assert_eq!(
        found,
        [
            run("Start", "true:run;", false),
            run("Sequence", "No", false),
            run("Key", "Yes", true),
            run("Start", "true:run;", false),
            run("Key", "No", false),
            run("Sequence", "Yes", true),
        ]
    );
}

/// What the open left in the started session only, a SingleInstance codeunit's global and a filter in filter group 1, marks the test
/// whose started codeunit reads it, not one that starts a session which does not (corpus codeunit 88510, RQ_D03_StartSession).
#[test]
fn the_open_marks_a_test_whose_session_reads_what_it_left_there() {
    let memo = "codeunit 50907 Memo { SingleInstance = true; var N: Integer; procedure Put() begin N := 7; end; procedure Get(): Integer begin exit(N); end; }";
    let single = sub(50920, "OnCompanyOpen", "M.Put();").replace("I: Integer;", "I: Integer; M: Codeunit Memo;");
    let filter = sub(50920, "OnCompanyOpen", "O.FilterGroup(1); O.SetRange(N, 1);");
    let reads_memo = "S.E := Format(M.Get()); S.Insert();";
    let reads_table = "S.E := Format(O.Count()); S.Insert();";
    for (open, body, expected) in [(&single, reads_memo, "true:7;"), (&filter, reads_table, "true:0;")] {
        assert_eq!(started(&[memo.to_string(), open.clone()]), "true:run;");
        assert!(!marked(), "{open}");
        let base = BASE.replace(
            "S: Record Seen; begin S.E := 'run'; S.Insert();",
            &format!("S: Record Seen; O: Record Other; M: Codeunit Memo; begin {body}"),
        );
        let mut s = session(&[("A", &[], &format!("{base} {memo} {open}"), true)]);
        assert_eq!(call(&mut s, "Start"), expected);
        assert!(marked(), "{open}");
        take_hit_bits();
        assert_eq!(call(&mut s, "ReadOther"), "0");
        assert!(!marked(), "{open}");
    }
}

/// A setup of Global Triggers the test session asked before the open rests on nothing the open left: the started codeunit's
/// write takes it as on main, unmarked (corpus codeunit 88510, RQ_D03_StartSession, after the codeunits before it).
#[test]
fn a_trigger_setup_asked_before_the_open_carries_no_mark_of_it() {
    let code = "codeunit 50907 Memo { SingleInstance = true; var N: Integer; procedure Put() begin N := 7; end; procedure Get(): Integer begin exit(N); end; }
        codeunit 50908 Ask { [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure S(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
        var M: Codeunit Memo; begin OnDatabaseInsert := M.Get() = 9; end; }";
    let single = sub(50920, "OnCompanyOpen", "M.Put();").replace("I: Integer;", "I: Integer; M: Codeunit Memo;");
    let base = BASE.replace(
        "procedure ReadSeen()",
        "procedure Touch(): Text var M: Codeunit Memo; begin exit(Format(M.Get())); end;
        procedure Write(): Text var S: Record Seen; begin S.Insert(); S.Delete(); Commit(); end; procedure ReadSeen()",
    );
    let mut s = session(&[("A", &[], &format!("{base} {code} {single}"), true)]);
    assert_eq!(call(&mut s, "Touch"), "0");
    let login = al_builtins::assumptions::HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
    s.mark_singles_held(&[(login, None)]);
    assert_eq!(call(&mut s, "Write"), "");
    assert_eq!(call(&mut s, "Start"), "true:run;");
    assert!(!marked());
}

/// A session whose OnCompanyOpen subscriber does `open`, with a subscriber that enables OnDatabaseInsert of `Seen` when `enable`
/// holds. That event writes a row into `Arm`. The test session holds an instance of `Memo` with a mark of its login.
fn asking(open: &str, enable: &str) -> Session {
    let code = format!("codeunit 50907 Memo {{ SingleInstance = true; var N: Integer; procedure Put() begin N := 7; end; procedure Get(): Integer begin exit(N); end; }}
        codeunit 50908 Ask {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure S(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
        var M: Codeunit Memo; O: Record Other; begin if TableId = 50900 then OnDatabaseInsert := {enable}; end;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'OnDatabaseInsert', '', false, false)]
        local procedure D(RecRef: RecordRef) var A: Record Arm; begin if A.IsEmpty() then A.Insert(); end; }}");
    let open = sub(50920, "OnCompanyOpen", open).replace("I: Integer;", "I: Integer; M: Codeunit Memo;");
    let base = BASE.replace(
        "procedure ReadSeen()",
        "procedure Touch(): Text var M: Codeunit Memo; begin exit(Format(M.Get())); end;
        procedure ReadArm(): Text var A: Record Arm; begin exit(Format(A.Count())); end;
        procedure ClearArm(): Text var A: Record Arm; begin A.DeleteAll(); end;
        procedure Write(): Text var S: Record Seen; begin S.Insert(); end; procedure ReadSeen()",
    );
    let mut s = session(&[("A", &[], &format!("{base} {code} {open}"), true)]);
    assert_eq!(call(&mut s, "Touch"), "0");
    let login = al_builtins::assumptions::HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
    s.mark_singles_held(&[(login, None)]);
    s
}

/// The session keeps the answer of a Global Triggers ask, and a later test takes it. An answer that rests on what the open left
/// carries the marks of the open to that test. It carries no mark of the test session's instances: it read the started session's
/// (corpus codeunit 67912, BR05 and BR06).
#[test]
fn a_kept_trigger_setup_carries_the_marks_of_the_open_it_rests_on() {
    let mut found = Vec::new();
    for (open, enable) in [
        ("M.Put();", "TableId = 1"),
        ("M.Put();", "M.Get() = 7"),
        ("O.Insert();", "not O.IsEmpty()"),
        ("WorkDate(20180202D);", "WorkDate() = 20180202D"),
    ] {
        let mut s = asking(open, enable);
        call(&mut s, "Start");
        take_hit_bits();
        call(&mut s, "Write");
        found.push((marked(), hit_bits().has(Assumption::HubDisabledLoginOnce)));
    }
    let marked = (true, false);
    assert_eq!(found, [(false, false), marked, marked, marked]);
}

/// An answer a subscriber of the open got: the started codeunit's write takes it, which marks the test. It ends with the started
/// session: the next write in the test session asks there, where `Memo` holds 0, so OnDatabaseInsert is not raised and the test
/// carries no mark of the open.
#[test]
fn a_trigger_setup_asked_in_the_open_ends_with_the_started_session() {
    let mut s = asking("M.Put(); L.DeleteAll();", "M.Get() = 7");
    assert_eq!(call(&mut s, "Start"), "true:run;");
    assert!(marked());
    assert_eq!(
        (call(&mut s, "ReadArm"), call(&mut s, "ClearArm")),
        ("1".into(), String::new())
    );
    take_hit_bits();
    assert_eq!(call(&mut s, "Write"), "");
    assert!(!marked() && hit_bits().has(Assumption::HubDisabledLoginOnce));
    assert_eq!(call(&mut s, "ReadArm"), "0");
}

/// The answers a subscriber of an undone open got are gone: the started codeunit asks as if no subscriber had run.
#[test]
fn an_undone_open_leaves_no_trigger_setup() {
    // The WorkDate call is refused, as in `a_subscriber_that_cannot_run_leaves_the_session_as_if_none_had_run`.
    let mut s = asking("M.Put(); L.Insert(); WorkDate(ClosingDate(Today()));", "M.Get() = 7");
    assert_eq!(call(&mut s, "Start"), "true:run;");
    assert_eq!(call(&mut s, "ReadArm"), "0");
    assert!(!marked());
}

/// A subscriber that starts a session: the company of that session opens too (corpus-pr2655:"LT COS Tests", the NONE.SESSION cells).
#[test]
fn a_session_a_subscriber_starts_opens_its_company_too() {
    let open = sub(
        50920,
        "OnCompanyOpen",
        "L.E := 'open'; L.Insert(); Commit(); if L.Count() = 1 then StartSession(I, Codeunit::Started);",
    );
    assert_eq!(started(&[open]), "true:open;open;run;run;");
}

/// What `Starter.Start` answers when the OnCompanyOpen subscriber starts a session while `more` holds.
fn started_nested(more: &str) -> String {
    let body =
        format!("if {more} then begin L.E := 'open'; L.Insert(); Commit(); StartSession(I, Codeunit::Started); end;");
    started(&[sub(50920, "OnCompanyOpen", &body)])
}

/// System Application's codeunits 150 and 151: the two events and the Company Triggers subscribers that raise them.
const SYSTEM_INITIALIZATION: &str = "codeunit 150 \"System Initialization\" { [IntegrationEvent(false, false)] procedure OnAfterInitialization() begin end; [IntegrationEvent(false, false, true)] procedure OnAfterLogin() begin end; } codeunit 151 \"System Initialization Impl.\" { [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)] local procedure Init() var S: Codeunit \"System Initialization\"; begin S.OnAfterInitialization(); end; [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)] local procedure InitCompany() var S: Codeunit \"System Initialization\"; begin S.OnAfterLogin(); end; }";

/// What `Starter.Start` answers in an app under test with `subs`, which depends on System Application.
fn started_after_microsoft(subs: &[String]) -> String {
    call(&mut session_after_microsoft(BASE, subs), "Start")
}

fn session_after_microsoft(base: &str, subs: &[String]) -> Session {
    let src = format!("{base} {}", subs.concat());
    let apps: [App<'_>; 2] = [("S", &[], SYSTEM_INITIALIZATION, false), ("A", &[0], &src, true)];
    let ids = [al_ir::SYSTEM_APPLICATION_APP_ID.to_string(), "app1".to_string()];
    session_of(program_with_ids(&ids, &apps))
}

fn initialization_sub(event: &str, body: &str) -> String {
    sub(if event == "OnAfterLogin" { 50911 } else { 50912 }, event, body)
        .replace("Codeunit::\"Company Triggers\"", "Codeunit::\"System Initialization\"")
}

/// The four events run in the order of the test session, OnAfterInitialization first and in the transaction of the
/// OnCompanyOpen subscribers (corpus-pr2935:"LT CO App Order Ses Tests"/StartedSessionRunsTheSameOrder: Microsoft's turn, which
/// the app notes in this event, comes first).
#[test]
fn a_started_session_raises_on_after_initialization_first() {
    let note = |t: &str| format!("L.E := '{t}'; L.Insert();");
    let in_write = "L.E := 'open ' + Format(Database.IsInWriteTransaction(), 0, 9); L.Insert();";
    let subs = [
        sub(50910, "OnCompanyOpenCompleted", &note("done")),
        initialization_sub("OnAfterLogin", &note("login")),
        sub(50905, "OnCompanyOpen", in_write),
        initialization_sub("OnAfterInitialization", &note("init")),
    ];
    assert_eq!(started_after_microsoft(&subs), "true:init;open true;login;done;run;");
    assert!(marked());
}

/// An error of an OnAfterInitialization subscriber is one of Microsoft's OnCompanyOpen subscriber, which raises the event without
/// isolation: StartSession answers false (corpus-pr2924:"LT SIE Tests"/OnAfterInitialization_Error_Function).
#[test]
fn an_error_in_an_on_after_initialization_subscriber_makes_start_session_return_false() {
    let subs = [initialization_sub(
        "OnAfterInitialization",
        "L.E := 'init'; L.Insert(); Error('no');",
    )];
    assert_eq!(started_after_microsoft(&subs), "false:");
}

/// A session a subscriber starts is a started session like any other: it opens its company, and its subscribers
/// may start one too (the steps of corpus-pr2655:"LT COS Tests", the NONE.SESSION cells, put together).
#[test]
fn each_session_of_a_short_chain_opens_its_company() {
    for depth in [1, 2, 5] {
        let expected = format!("true:{}{}", "open;".repeat(depth), "run;".repeat(depth + 1));
        assert_eq!(started_nested(&format!("L.Count() < {depth}")), expected);
    }
}

/// The error of the StartSession call of a session at BC's limit, without its digits.
const TOO_DEEP: &str = "@|Excessive recursive session creation detected, original session ID: , current session ID: .\r\n\r\nThis can occur, for example, if a session creates a new session inside the 'OnBeforeCompanyOpen' trigger.;";

/// Runs `f` on a thread with the stack of a test thread.
fn on_test_stack(f: impl FnOnce() + Send + 'static) {
    let thread = std::thread::Builder::new().stack_size(TEST_STACK).spawn(f);
    thread.expect("a thread").join().expect("the chains");
}

/// A subscriber of `event` that notes `open`, starts the next session with `start` while the chain is to have more than its
/// sessions so far, and notes the answer: `yes;`, or the error without its digits.
fn chain(event: &str, length: usize, start: &str) -> String {
    let body = format!(
        "if L.Count() < {length} then begin L.E := 'open'; L.Insert(); Commit(); ClearLastError(); {start} L.Id := 0; L.Insert(); Commit(); end;"
    );
    let own = "[TryFunction] local procedure TryStart() var I: Integer; begin StartSession(I, Codeunit::Started); end;";
    with_procedure(&sub(50920, event, &body), own)
}

/// The codeunit `source` with `procedure` as a further member.
fn with_procedure(source: &str, procedure: &str) -> String {
    format!("{} {procedure} }}", source.trim_end().trim_end_matches('}'))
}

const ERROR: &str = "L.E := DelChr(GetLastErrorCode() + '|' + GetLastErrorText(), '=', '0123456789')";

/// The StartSession call in the function form.
fn asked() -> String {
    format!("if StartSession(I, Codeunit::Started) then L.E := 'yes' else {ERROR};")
}

const STATEMENT: &str = "StartSession(I, Codeunit::Started); L.E := 'yes';";

/// What a chain of `length` calls leaves, `last` being what the last session notes of its own call.
fn chain_rows(length: usize, last: &str) -> String {
    let back = if last.is_empty() { length } else { length - 1 };
    format!("true:{}{last}run;{}", "open;".repeat(length), "yes;run;".repeat(back))
}

/// A chain of started sessions is at most 13 sessions deep: the StartSession call of the 13th answers false with BC's error, and
/// every session of the chain runs its codeunit (corpus-pr2924:"LT SCH Tests", StartSession_ChainOfTwelve_AllAnswerTrue,
/// StartSession_ChainOfThirteen_LastAnswersFalse, StartSession_ChainOfSeventeen_EndsAtThirteen and the chains of the other events).
#[test]
fn a_chain_of_sessions_ends_at_the_thirteenth() {
    on_test_stack(|| {
        for event in ["OnCompanyOpen", "OnCompanyOpenCompleted"] {
            assert_eq!(started(&[chain(event, 12, &asked())]), chain_rows(12, ""), "{event}");
            for length in [13, 17, 1_000_000] {
                take_hit_bits();
                let out = started(&[chain(event, length, &asked())]);
                assert_eq!(out, chain_rows(13, TOO_DEEP), "{event} {length}");
                assert!(marked() && hit_bits().has(Assumption::StartedSessionChain));
            }
        }
    });
}

/// The statement form raises that error. In OnCompanyOpen the failure goes up the whole chain: the test's own StartSession answers
/// false, its last error stays empty and no codeunit runs. In OnCompanyOpenCompleted it ends that subscriber only. In a TryFunction
/// it is the error the function catches (corpus-pr2924:"LT SCH Tests", StartSession_StatementOnOpen_Twelve,
/// StartSession_StatementOnOpen_Thirteen, StartSession_StatementOnCompleted_Runs, StartSession_StatementInTryFunction_Error).
#[test]
fn the_statement_form_at_the_end_of_a_chain_raises() {
    on_test_stack(|| {
        assert_eq!(started(&[chain("OnCompanyOpen", 12, STATEMENT)]), chain_rows(12, ""));
        for length in [13, 17] {
            let out = started(&[chain("OnCompanyOpen", length, STATEMENT)]);
            assert_eq!(out, format!("false:{}", "open;".repeat(13)), "{length}");
        }
        let completed = started(&[chain("OnCompanyOpenCompleted", 13, STATEMENT)]);
        assert_eq!(
            completed,
            format!("true:{}run;{}", "open;".repeat(13), "yes;run;".repeat(12))
        );
        let tried = format!("if TryStart() then L.E := 'yes' else {ERROR};");
        assert_eq!(started(&[chain("OnCompanyOpen", 13, &tried)]), chain_rows(13, TOO_DEEP));
    });
}

/// The test's own StartSession statement raises when its session does not open because the chain got too deep: no codeunit runs
/// and the rows of the chain stay (measured on a standalone app, the statement cells of corpus PR 2924's chain).
#[test]
fn the_tests_own_statement_at_the_end_of_a_chain_raises() {
    on_test_stack(|| {
        let src = format!("{BASE} {}", chain("OnCompanyOpen", 13, STATEMENT));
        let mut s = session(&[("A", &[], &src, true)]);
        let out = call_starter(&mut s, "StartStatement");
        assert!(matches!(out, Err(Signal::Error(_))), "{out:?}");
        assert!(hit_bits().has(Assumption::StartedSessionChain));
        assert_eq!(call(&mut s, "ReadSeen"), "13");
        let mut s = session(&[("A", &[], &src, true)]);
        assert_eq!(call(&mut s, "StartAsserted"), "open;".repeat(13));
    });
}

/// What the test reads of that error. In a TryFunction: DB:Ok and the error of the chain wrapped once per company open that
/// failed (corpus-pr2924:"LT SCH Tests"/StartSession_OwnStatementInTryFunction_WrappedError). In an asserterror right at the call:
/// the last error as it was (corpus-pr2924:"LT SCH Tests"/StartSession_OwnStatementAssertError_EmptyError).
#[test]
fn the_error_of_the_tests_own_statement_is_wrapped_once_per_company_open() {
    on_test_stack(|| {
        let reader = r#"codeunit 50947 Reader {
            [TryFunction] local procedure Try(var Id: Integer) begin StartSession(Id, Codeunit::Started); end;
            procedure Tried(): Text var Id: Integer; T: Text; L: Text; C: Integer; begin
                if Try(Id) then exit('opened');
                T := GetLastErrorText();
                L := 'While opening company ''' + CompanyName() + ''', the following error occurred: ''';
                while StrPos(T, L) = 1 do begin C += 1; T := CopyStr(T, StrLen(L) + 1); end;
                exit(GetLastErrorCode() + ' ' + Format(C) + ' ' + Format(StrPos(T, 'Excessive recursive session creation detected, ')) + ' ' + Format(StrPos(T, L)));
            end;
            procedure Asserted(): Text var Id: Integer; begin
                asserterror Error('earlier error');
                asserterror StartSession(Id, Codeunit::Started);
                exit(GetLastErrorCode() + '|' + GetLastErrorText());
            end;
        }"#;
        let src = format!("{BASE} {reader} {}", chain("OnCompanyOpen", 13, STATEMENT));
        for (procedure, answer) in [("Tried", "DB:Ok 13 1 0"), ("Asserted", "Dialog|earlier error")] {
            take_hit_bits();
            let mut s = session(&[("A", &[], &src, true)]);
            assert_eq!(call_of(&mut s, "Reader", procedure), answer);
            assert!(hit_bits().has(Assumption::StartedSessionChain));
        }
    });
}

/// A subscriber's own error raised by the test's own statement (issue 12200). A corpus test cannot hold its own failure, so the
/// uncaught form is here: the test fails with the wrapped text (measured on a standalone app). So is a TryFunction two
/// procedures away from the statement, which gets what one right around it gets
/// (corpus-pr2924:"LT SIE Tests"/OnCompanyOpen_Error_StatementInTry).
#[test]
fn a_subscribers_own_error_is_the_result_of_the_tests_statement() {
    let reader = r#"codeunit 50947 Reader {
        local procedure Inner() var Id: Integer; begin StartSession(Id, Codeunit::Started); end;
        [TryFunction] local procedure Try() begin Inner(); end;
        procedure Tried(): Text begin if Try() then exit('opened'); exit(GetLastErrorCode() + '|' + GetLastErrorText()); end;
    }"#;
    let src = format!(
        "{BASE} {reader} {}",
        sub(50920, "OnCompanyOpen", "Error('of the subscriber');")
    );
    let mut s = session(&[("A", &[], &src, true)]);
    let result = call_starter(&mut s, "StartStatement");
    let Err(Signal::Error(e)) = s.uncaught_not_opened(result) else {
        panic!("the statement raises")
    };
    let opening = "the following error occurred: 'of the subscriber'\\\\AL stack trace:\\";
    assert!(e.message.contains(opening), "{}", e.message);
    assert!(hit_bits().has(Assumption::StartedSessionCompanyOpen));
    let mut s = session(&[("A", &[], &src, true)]);
    let tried = call_of(&mut s, "Reader", "Tried");
    assert!(
        tried.starts_with("DB:Ok|While opening company ") && tried.contains(opening),
        "{tried}"
    );
}

/// No cell measures the call stack, `GetLastErrorText(true)` and `GetLastErrorObject` of that error, nor an isolated event that
/// ends it: each of them still reads the error from before the call, as on main, and none is refused.
#[test]
fn what_no_cell_reads_of_a_subscribers_own_error_is_the_earlier_error() {
    let reader = r#"codeunit 50947 Reader {
        [TryFunction] local procedure Try() var Id: Integer; begin StartSession(Id, Codeunit::Started); end;
        procedure Earlier(): Text var Stack: Text; Plain: Text; begin
            asserterror Error('earlier error');
            Stack := GetLastErrorCallStack();
            Plain := GetLastErrorText(true);
            if Try() then exit('opened');
            exit(Format(Stack <> '', 0, 9) + Format(Stack = GetLastErrorCallStack(), 0, 9) + Format(Plain = GetLastErrorText(true), 0, 9));
        end;
        procedure Twice(): Text var Stack: Text; begin
            asserterror Error('earlier error');
            Stack := GetLastErrorCallStack();
            if Try() then exit('opened');
            if Try() then exit('opened');
            exit(Format(Stack = GetLastErrorCallStack(), 0, 9));
        end;
        procedure NoneBefore(): Text begin
            ClearLastError();
            if Try() then exit('opened');
            exit('[' + GetLastErrorCallStack() + GetLastErrorText(true) + ']');
        end;
        procedure Isolated(): Text begin
            asserterror Error('earlier error');
            OnIsolated();
            exit(GetLastErrorText());
        end;
        [IntegrationEvent(false, false, true)] procedure OnIsolated() begin end;
    }
    codeunit 50948 IsolatedSub {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::Reader, 'OnIsolated', '', false, false)]
        local procedure S() var Id: Integer; begin StartSession(Id, Codeunit::Started); end;
    }"#;
    let src = format!(
        "{BASE} {reader} {}",
        sub(50920, "OnCompanyOpen", "Error('of the subscriber');")
    );
    let answers = ["Earlier", "Twice", "NoneBefore", "Isolated"].map(|procedure| {
        let mut s = session(&[("A", &[], &src, true)]);
        call_routine(&mut s, "Reader", procedure).map_or_else(|e| format!("{e:?}"), |v| format!("{v:?}"))
    });
    let text = |t: &str| format!("{:?}", Value::Text(t.to_string().into()));
    assert_eq!(answers, ["truetruetrue", "true", "[]", "earlier error"].map(text));
}

/// The same statement where no test method runs (the OnRun of the test codeunit) is not measured: it raises nothing, as on main.
#[test]
fn a_subscribers_own_error_does_not_reach_a_statement_outside_a_test_method() {
    let src = format!("{BASE} {}", sub(50920, "OnCompanyOpen", "Error('of the subscriber');"));
    let mut s = session(&[("A", &[], &src, true)]);
    s.end_ui_scope();
    assert!(call_starter(&mut s, "StartStatement").is_ok());
}

/// A session of the test's own call that did not open leaves its id in the SessionId variable, in the function form and in the
/// raising statement form (measured on a standalone app, corpus-pr2924:"LT SCH Tests" the SessionId cells).
#[test]
fn a_session_that_did_not_open_leaves_its_id_in_the_variable() {
    on_test_stack(|| {
        let src = format!("{BASE} {}", chain("OnCompanyOpen", 13, STATEMENT));
        let mut s = session(&[("A", &[], &src, true)]);
        assert_eq!(call(&mut s, "StartStatementId"), "1");
        let mut s = session(&[("A", &[], &src, true)]);
        assert_eq!(call(&mut s, "StartAnsweredId"), "false:1");
        let open = sub(50920, "OnCompanyOpen", "Error('boom');");
        let src = format!("{BASE} {open}");
        let mut s = session(&[("A", &[], &src, true)]);
        assert_eq!(call(&mut s, "StartAnsweredId"), "false:1");
    });
}

/// The StartSession call at the limit starts no session: the variable keeps its value, in the function form and in the statement
/// form (measured on a standalone app, corpus-pr2924:"LT SCH Tests" the SessionId cells).
#[test]
fn the_call_at_the_limit_leaves_the_session_id_variable() {
    on_test_stack(|| {
        for start in [
            "I := -5; if not StartSession(I, Codeunit::Started) then L.E := Format(I) else L.E := 'yes';",
            "I := -5; if TryStartId(I) then L.E := 'yes' else L.E := Format(I);",
        ] {
            let own = "[TryFunction] local procedure TryStartId(var I: Integer) begin StartSession(I, Codeunit::Started); end;";
            let body = format!(
                "if L.Count() < 13 then begin L.E := 'open'; L.Insert(); Commit(); {start} L.Id := 0; L.Insert(); Commit(); end;"
            );
            let subscriber = with_procedure(&sub(50920, "OnCompanyOpen", &body), own);
            assert_eq!(started(&[subscriber]), chain_rows(13, "-5;"), "{start}");
        }
    });
}

/// The error of a session at the limit names the test session and the id of the session that does not start, which no session of
/// the chain has (measured on a standalone app, the same chains as corpus PR 2924's).
#[test]
fn the_error_at_the_limit_names_the_test_session_and_the_session_that_does_not_start() {
    on_test_stack(|| {
        let ids = "if StartSession(I, Codeunit::Started) then L.E := Format(SessionId()) else L.E := GetLastErrorText() + '#' + Format(SessionId());";
        let src = format!("{BASE} {}", chain("OnCompanyOpen", 13, ids));
        let mut s = session(&[("A", &[], &src, true)]);
        let test = s.session_id();
        let out = call(&mut s, "Start");
        let (text, caller) = out.split(';').find_map(|row| row.split_once('#')).map_or_else(
            || panic!("{out}"),
            |(t, c)| (t.to_string(), c.parse::<i32>().expect("the caller's id")),
        );
        let after = |key: &str| -> i32 {
            let rest = out.split_once(key).expect(key).1;
            let digits: String = rest.chars().take_while(char::is_ascii_digit).collect();
            digits.parse().expect("an id")
        };
        assert_eq!(after("original session ID: "), test, "{text}");
        assert!(after("current session ID: ") > caller, "{out}");
    });
}

/// Every session of the test has an id of its own, also one the test starts after a session that started one: `SessionId()` in the
/// session is what the call that started it returned (corpus:"LT RQ Probe"/ObserveStartSession: the ids of the starter and of the
/// session it starts differ). `nested`: who starts the inner session.
#[test]
fn no_two_sessions_of_a_test_share_an_id() {
    let noted = "codeunit 50947 Noted { trigger OnRun() var L: Record Seen; begin L.E := 'in' + Format(SessionId()); L.Insert(); end; }";
    let nest = "Commit(); if StartSession(I, Codeunit::Noted) then L.E := 'out' + Format(I); L.Id := 0; L.Insert();";
    let nests = |body: &str| {
        format!(
            "codeunit 50908 Nests {{ trigger OnRun() var L: Record Seen; I: Integer; begin L.E := 'in' + Format(SessionId()); L.Insert(); {body} end; }}"
        )
    };
    let twice = "codeunit 50948 Twice { procedure Start(): Text var S: Record Seen; A: Integer; B: Integer; T: Text; begin if StartSession(A, Codeunit::Nests) and StartSession(B, Codeunit::Noted) then T := StrSubstNo('out%1;out%2;', Format(A, 0, 9), Format(B, 0, 9)); if S.FindSet() then repeat T += S.E + ';'; until S.Next() = 0; exit(T); end; }";
    let first_open = format!("if L.IsEmpty() then begin L.E := 'open'; L.Insert(); {nest} end;");
    let mut shared = Vec::new();
    for (nested, sessions, extra) in [
        ("nobody", 2, nests("")),
        ("OnRun", 3, nests(nest)),
        (
            "the company open",
            3,
            format!("{} {}", nests(""), sub(50920, "OnCompanyOpen", &first_open)),
        ),
    ] {
        let src = format!("{BASE} {noted} {twice} {extra}");
        let mut s = session(&[("A", &[], &src, true)]);
        let test = s.session_id();
        let out = call_of(&mut s, "Twice", "Start");
        let ids = |kind: &str| -> std::collections::BTreeSet<i32> {
            (out.split(';').filter_map(|row| row.strip_prefix(kind)))
                .map(|id| id.parse().expect("an id"))
                .collect()
        };
        if ids("out").len() != sessions || ids("out") != ids("in") || ids("in").contains(&test) {
            shared.push(format!("{nested}: {out}"));
        }
    }
    assert_eq!(shared, Vec::<String>::new());
}

/// The depth counts, not the number of sessions, and it starts at the test session: a second chain of the test is as long as the
/// first, and 15 sessions on 4 levels all start (corpus-pr2924:"LT SCH Tests", StartSession_TwoPerLevelDepthFive_AllStart,
/// StartSession_TwentyFromOneSession_AllStart).
#[test]
fn the_depth_of_a_session_counts_and_not_the_number_of_sessions() {
    on_test_stack(|| {
        let src = format!("{BASE} {}", chain("OnCompanyOpen", 17, &asked()));
        let mut s = session(&[("A", &[], &src, true)]);
        assert_eq!(call(&mut s, "Start"), chain_rows(13, TOO_DEEP));
        assert_eq!(call(&mut s, "StartAgain"), chain_rows(13, TOO_DEEP));
        for (levels, each, sessions) in [(4, 2, 15), (2, 20, 21)] {
            let tree = format!(
                "codeunit 50920 Tree {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)] local procedure S() var O: Record Other; I: Integer; K: Integer; D: Integer; begin if not O.Get(1) then begin O.Id := 1; O.N := 1; O.Insert(); end; D := O.N; if D < {levels} then for K := 1 to {each} do begin O.Get(1); O.N := D + 1; O.Modify(); Commit(); if not StartSession(I, Codeunit::Started) then Error('no'); end; end; }}"
            );
            assert_eq!(started(&[tree]), format!("true:{}", "run;".repeat(sessions)));
        }
    });
}

/// The codeunit of a started session may start one too, and the depth counts the same way. At the limit the codeunit of the 13th
/// session gets the same answer, also at the end of a chain of company opens (corpus-pr2924:"LT SCH Tests",
/// StartSession_ChainOfOnRun_Thirteen, StartSession_ChainOfOnRun_Thirty, StartSession_FromOnRunAtTheEnd_AnswersFalse).
#[test]
fn the_codeunit_of_a_started_session_starts_the_next_one() {
    on_test_stack(|| {
        let next = |length: usize| {
            let start = asked().replace("Codeunit::Started", "Codeunit::Next");
            format!(
                "codeunit 50908 Next {{ trigger OnRun() var L: Record Seen; I: Integer; begin L.E := 'on'; L.Insert(); Commit(); if L.Count() >= {length} then exit; ClearLastError(); {start} L.Id := 0; L.Insert(); end; }}"
            )
        };
        let first = |length: usize| {
            let src = format!("{BASE} {}", next(length));
            let out = call(&mut session(&[("A", &[], &src, true)]), "StartNext");
            assert!(hit_bits().has(Assumption::StartedSessionChain));
            out
        };
        assert_eq!(first(13), format!("true:{}{}", "on;".repeat(13), "yes;".repeat(12)));
        for length in [14, 30] {
            assert_eq!(
                first(length),
                format!("true:{}{TOO_DEEP}{}", "on;".repeat(13), "yes;".repeat(12)),
                "{length}"
            );
        }
    });
}

/// What the codeunit of a started session starts is served where a cell measured it: a session that opens, runs and ends. A record
/// or a Timeout handed over, and a session that fails, are not.
#[test]
fn an_unmeasured_start_in_the_codeunit_of_a_started_session_is_refused() {
    let fails = "codeunit 50909 Fails { trigger OnRun() begin Error('no'); end; }";
    for start in [
        "StartSession(I, Codeunit::Started, CompanyName(), S)",
        "StartSession(I, Codeunit::Started, CompanyName(), S, 60000)",
        "StartSession(I, Codeunit::Fails)",
    ] {
        let next = format!(
            "codeunit 50908 Next {{ trigger OnRun() var S: Record Seen; I: Integer; begin if {start} then; end; }}"
        );
        let src = format!("{BASE} {fails} {next}");
        let end = call_starter(&mut session(&[("A", &[], &src, true)]), "StartNext");
        assert!(matches!(end, Err(Signal::Unsupported(_))), "{start}: {end:?}");
    }
}

/// Each session of a chain has the call depth of any session (`MAX_CALL_DEPTH`), whatever its starters have open: 900 calls in
/// the codeunit of the 13th (corpus-pr2924:"LT SCH Tests"/StartSession_SessionTwelve_Recurses900), and no more than that.
#[test]
fn a_session_deep_in_a_chain_has_its_own_call_depth() {
    on_test_stack(|| {
        let deep = "codeunit 50907 Deep { trigger OnRun() var L: Record Seen; begin L.E := Format(Down(900)); L.Insert(); if not TryDown() then begin L.Id := 0; L.E := GetLastErrorCode(); L.Insert(); end; end; [TryFunction] local procedure TryDown() begin Down(5000); end; local procedure Down(N: Integer): Integer begin if N <= 1 then exit(1); exit(1 + Down(N - 1)); end; }";
        let own = "local procedure Start(N: Integer; C: Integer) var I: Integer; begin if N > 1 then Start(N - 1, C) else StartSession(I, C); end;";
        for length in [11, 12] {
            let last =
                format!("if L.Count() = {length} then Start(10, Codeunit::Deep) else Start(10, Codeunit::Started);");
            let body = format!("if L.Count() < {length} then begin L.E := 'open'; L.Insert(); Commit(); {last} end;");
            let out = started(&[deep.into(), with_procedure(&sub(50920, "OnCompanyOpen", &body), own)]);
            let opens = "open;".repeat(length);
            assert_eq!(out, format!("true:{opens}900;StackOverflow;{}", "run;".repeat(length)));
        }
    });
}

/// A table whose insert subscriber inserts again, `Left` times: the calls with the largest stack frames. The last one runs `last`.
fn nested_inserts(last: &str) -> String {
    format!(
        "table 50943 Deep {{ fields {{ field(1; Id; Integer) {{ }} field(2; Left; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }} codeunit 50944 DeepSub {{ [EventSubscriber(ObjectType::Table, Database::Deep, 'OnAfterInsertEvent', '', false, false)] local procedure S(var Rec: Record Deep) var D: Record Deep temporary; L: Record Seen; I: Integer; begin if Rec.Left > 0 then begin D.Left := Rec.Left - 1; D.Insert(); exit; end; {last} end; }}"
    )
}

/// The sessions of a chain share the stack of one test thread: with more than `MAX_OPEN_CALLS` calls open in total the codeunit
/// that starts the chain is not run, and the process goes on. The stack holds that many calls with the largest frames, with an
/// eighth of it to spare.
#[test]
fn the_stack_of_a_test_holds_the_calls_of_a_chain() {
    let run = |inserts: usize| {
        let next = format!(
            "codeunit 50908 Next {{ trigger OnRun() var D: Record Deep temporary; L: Record Seen; begin L.E := 'on'; L.Insert(); Commit(); D.Left := {inserts}; D.Insert(); end; }}"
        );
        let deep = nested_inserts("if L.Count() < 13 then StartSession(I, 50908);");
        call_starter(
            &mut session(&[("A", &[], &format!("{BASE} {deep} {next}"), true)]),
            "StartNext",
        )
    };
    let thread = std::thread::Builder::new()
        .stack_size(TEST_STACK / 8 * 7)
        .spawn(move || {
            match run(95) {
                Ok(Value::Text(t)) => assert_eq!(t.to_string(), format!("true:{}", "on;".repeat(13))),
                other => panic!("{other:?}"),
            }
            match run(105) {
                Err(Signal::Unsupported(why)) => {
                    assert!(why.contains(&al_vm::MAX_OPEN_CALLS.to_string()), "{why}");
                }
                other => panic!("{other:?}"),
            }
        });
    thread.expect("a thread").join().expect("the chains");
}

/// A session further inside a chain whose company open is not served, at the limit of calls and in each other shape: the open of
/// the session that the test starts is given back as a whole, and that session runs as if it had no subscriber.
/// A `Sleep` there is served unless the call has a Timeout: two measured steps, the `Sleep` of a company-open subscriber
/// (corpus-pr2655:"LT CTX Tests"/Session_None_ReadSet, Session_Compl_ReadSet; 2000 ms is inside the 0 to 3000 ms of the entry)
/// and an open inside an open (corpus pull request 2924:"LT SCH Tests"/StartSession_ChainOfThirteen_LastAnswersFalse,
/// StartSession_ChainOnCompleted_Twelve).
#[test]
fn an_open_that_is_not_served_inside_a_chain_gives_back_the_whole_chain() {
    on_test_stack(|| {
        let deep = nested_inserts("L.E := 'open'; L.Insert(); Commit(); if StartSession(I, Codeunit::Started) then;");
        let open = sub(50920, "OnCompanyOpen", "D.Left := 800; D.Insert();");
        let past_the_calls = vec![deep, open.replace("I: Integer;", "D: Record Deep temporary;")];
        let inside = |event: &str, act: &str| vec![chain(event, 2, &asked()), sub(50921, event, act)];
        let timed = asked().replace("Codeunit::Started)", "Codeunit::Started, CompanyName(), L, 60000)");
        let shapes = [
            ("calls", past_the_calls),
            (
                "sleep with a timeout",
                vec![
                    chain("OnCompanyOpen", 2, &timed),
                    sub(50921, "OnCompanyOpen", "if L.Count() = 2 then Sleep(2000);"),
                ],
            ),
            (
                "statement form",
                vec![
                    chain("OnCompanyOpen", 1, STATEMENT),
                    sub(50921, "OnCompanyOpen", "Error('no');"),
                ],
            ),
            (
                "company",
                inside(
                    "OnCompanyOpen",
                    "if L.Count() = 2 then StartSession(I, 50904, 'Other');",
                ),
            ),
        ];
        let outcome = |subs: &[String]| {
            take_hit_bits();
            let answer = started(subs);
            (answer, marked() || hit_bits().has(Assumption::StartedSessionChain))
        };
        let answers = shapes.map(|(shape, subs)| {
            let (answer, assumed) = outcome(&subs);
            (shape, answer, assumed)
        });
        let given_back = |(shape, ..): &(&'static str, String, bool)| (*shape, "true:run;".to_string(), false);
        assert_eq!(answers, answers.each_ref().map(given_back));
        for event in ["OnCompanyOpen", "OnCompanyOpenCompleted"] {
            let answer = outcome(&inside(event, "if L.Count() = 2 then Sleep(2000);"));
            assert_eq!(
                answer,
                ("true:open;open;run;yes;run;yes;run;".to_string(), true),
                "{event}"
            );
        }
    });
}

/// The codeunit of a started session starts one whose company open is not served: that test is not run.
#[test]
fn a_codeunit_that_starts_a_session_with_an_unserved_open_is_refused() {
    let next = "codeunit 50908 Next { trigger OnRun() var L: Record Seen; I: Integer; begin L.E := 'on'; L.Insert(); Commit(); if StartSession(I, Codeunit::Started) then; end; }";
    let sleeps = sub(50920, "OnCompanyOpen", "if L.Count() > 0 then Sleep(2000);");
    let blocked = sub(50920, "OnCompanyOpen", "Debugger.Deactivate();");
    for open in [sleeps, blocked] {
        let src = format!("{BASE} {next} {open}");
        let end = call_starter(&mut session(&[("A", &[], &src, true)]), "StartNext");
        assert!(matches!(end, Err(Signal::Unsupported(_))), "{open}: {end:?}");
    }
}

/// A session that a company-open subscriber of a started session starts answers its host values as the first one does, with
/// what its starter holds (corpus-pr2924:"LT SHV Tests", cases StartedSession_NESTOPEN_RUN2, StartedSession_NESTLOGIN_RUN2
/// and StartedSession_NESTCOMPL_RUN2; assumption `started-session-host-values`).
#[test]
fn a_session_a_started_session_starts_has_host_values_too() {
    for (read, answer) in [
        ("GuiAllowed()", "No"),
        ("CurrentClientType()", "Background"),
        ("ApplicationArea()", ""),
    ] {
        let reads = format!(
            "codeunit 50906 Reads {{ trigger OnRun() var S: Record Seen; begin S.E := Format({read}); S.Insert(); end; }}"
        );
        let open = sub(
            50920,
            "OnCompanyOpen",
            "if L.Count() < 1 then begin L.E := 'open'; L.Insert(); Commit(); StartSession(I, Codeunit::Reads); end;",
        );
        assert_eq!(started(&[reads, open]), format!("true:open;{answer};run;"), "{read}");
        assert!(hit_bits().has(Assumption::StartedSessionHostValues), "{read}");
        take_hit_bits();
    }
}

/// A subscriber that sleeps, in each of the events: the open goes on after it, and what the subscriber writes then stays
/// (corpus-pr2655:"LT CTX Tests"/Session_None_ReadSet in OnCompanyOpen, Session_Compl_ReadSet in OnCompanyOpenCompleted).
#[test]
fn a_subscriber_that_sleeps_goes_on_after_it() {
    for event in ["OnCompanyOpen", "OnCompanyOpenCompleted"] {
        assert_eq!(
            started(&[sub(50920, event, "Sleep(2000); L.E := 'open'; L.Insert();")]),
            "true:open;run;"
        );
        assert!(marked(), "{event}");
    }
}

/// A session started from a session without a client: no cell reads its ApplicationArea, so it answers main's value, the starter's.
#[test]
fn a_session_started_without_a_client_reads_its_starters_application_area() {
    let base = BASE.replace(
        "procedure Start(): Text",
        "procedure Area(): Text var S: Record Seen; I: Integer; begin ApplicationArea('#Basic'); StartSession(I, Codeunit::Reads); S.FindLast(); exit(S.E); end; procedure Start(): Text",
    );
    let reads = "codeunit 50906 Reads { trigger OnRun() var S: Record Seen; begin S.E := '[' + ApplicationArea() + ']'; S.Insert(); end; }";
    let src = format!("{base} {reads}");
    let mut s = session(&[("A", &[], &src, true)]);
    s.set_clientless_session(true);
    assert_eq!(call(&mut s, "Area"), "[#Basic]");
    assert!(!hit_bits().has(Assumption::StartedSessionHostValues));
}

/// `--affected`: a .NET call of a subscriber in a session a test starts is the test's (`Session::note_dotnet`). The call itself has
/// no .NET host here: it is noted before it is made.
#[test]
fn a_dotnet_call_in_the_open_of_a_started_session_counts_for_the_test() {
    let src = format!(
        "dotnet {{ assembly(\"mscorlib\") {{ type(\"System.Version\"; \"Version\") {{ }} }} }} {BASE}
        codeunit 50920 Sub {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
        local procedure S() var V: DotNet Version; begin V := V.Version(); end; }}"
    );
    let mut s = session(&[("A", &[], &src, true)]);
    s.enable_impact_trace();
    assert_eq!(call(&mut s, "Start"), "true:run;");
    assert!(s.take_impact_trace().dotnet);
}

/// The host values of a started session and of its subscribers, and what the starter keeps
/// (corpus-pr2924:"LT SHV Tests", cases VAR, VARCOMP and SETOPEN).
#[test]
fn a_started_session_has_its_own_host_values() {
    const VALUES: &str = "codeunit 50905 Vals { procedure All(P: Text[10]) var S: Record Seen; begin
        S.E := P + Format(GuiAllowed(), 0, 9) + ' ' + Format(CurrentClientType()) + ' ' + Format(WorkDate(), 0, 9) + ' ' + Format(GlobalLanguage()) + ' [' + ApplicationArea() + ']';
        S.Insert(); end; }
        codeunit 50906 Started2 { trigger OnRun() var V: Codeunit Vals; begin V.All('run '); WorkDate(20180202D); GlobalLanguage(1036); end; }
        codeunit 50907 Own { procedure Go(): Text var S: Record Seen; V: Codeunit Vals; I: Integer; T: Text; begin
        ApplicationArea('#Basic'); WorkDate(20200115D); GlobalLanguage(1031);
        StartSession(I, Codeunit::Started2); T := Format(WorkDate(), 0, 9) + ' ' + Format(GlobalLanguage()) + ' ' + ApplicationArea() + ';';
        if S.FindSet() then repeat T += S.E + ';'; until S.Next() = 0; exit(T); end; }";
    let base = BASE.replace(
        "procedure Start(): Text",
        "procedure Go(): Text var O: Codeunit Own; begin exit(O.Go()); end; procedure Start(): Text",
    );
    let open = "codeunit 50920 Sub { [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
        local procedure S() var V: Codeunit Vals; begin V.All('open '); WorkDate(20190303D); GlobalLanguage(1030); end; }";
    let src = format!("{base} {VALUES} {open}");
    let mut s = session(&[("A", &[], &src, true)]);
    assert_eq!(
        call(&mut s, "Go"),
        "2020-01-15 1031 #Basic;open false Background 2020-01-15 1031 [];run false Background 2019-03-03 1030 [];"
    );
    assert!(hit_bits().has(Assumption::StartedSessionHostValues));
}

/// What a subscriber set is gone too when the open is undone.
#[test]
fn an_undone_open_gives_the_session_its_starters_work_date_and_language() {
    let open = sub(
        50920,
        "OnCompanyOpen",
        "WorkDate(20190303D); GlobalLanguage(1030); WorkDate(ClosingDate(Today()));",
    );
    let base = BASE.replace(
        "S.E := 'run';",
        "S.E := Format(WorkDate() = 20190303D, 0, 9) + ' ' + Format(GlobalLanguage());",
    );
    let src = format!("{base} {open}");
    assert_eq!(
        call(&mut session(&[("A", &[], &src, true)]), "Start"),
        "true:false 1033;"
    );
}

/// Without a subscriber nothing is marked.
#[test]
fn a_session_without_subscribers_is_not_marked() {
    assert_eq!(started(&[]), "true:run;");
    assert!(!marked());
}

/// A failed open rolled its rows back: a later read of their table is main's answer and is not marked. A row a subscriber committed
/// before the error stays and is marked.
#[test]
fn a_failed_open_marks_only_the_tables_it_leaves_changed() {
    let read_after = |commit: &str| {
        let open = sub(
            50920,
            "OnCompanyOpen",
            &format!("L.E := 'open'; L.Insert(); {commit} Error('boom');"),
        );
        let src = format!("{BASE} {open}");
        let mut s = session(&[("A", &[], &src, true)]);
        call(&mut s, "Start");
        assert!(marked());
        take_hit_bits();
        (call(&mut s, "ReadSeen"), marked())
    };
    assert_eq!(read_after(""), ("0".to_string(), false));
    assert_eq!(read_after("Commit();"), ("1".to_string(), true));
}

/// After the test that started the session, only a read of a table a subscriber wrote carries the assumption.
#[test]
fn a_later_test_carries_the_assumption_only_for_a_table_a_subscriber_wrote() {
    let open = sub(50920, "OnCompanyOpen", "if O.Get(1) then; L.E := 'open'; L.Insert();");
    let src = format!("{BASE} {open}");
    let mut s = session(&[("A", &[], &src, true)]);
    call(&mut s, "Start");
    let mut reads = |routine: &str| {
        take_hit_bits();
        call(&mut s, routine);
        marked()
    };
    assert!(!reads("ReadOther"));
    assert!(reads("ReadSeen"));
}

/// A port that imports into a temporary table (`Temp`) or into a database table (`Rows`), called guarded in a TryFunction.
const IMPORT: &str = r#"
xmlport 50930 Temp { Direction = Import; UseRequestPage = false; schema { textelement(Root) { tableelement(T; Other) { UseTemporary = true; MinOccurs = Zero; fieldelement(Id; T.Id) { } } } } }
xmlport 50931 Rows { Direction = Import; UseRequestPage = false; schema { textelement(Root) { tableelement(T; Other) { MinOccurs = Zero; fieldelement(Id; T.Id) { } } } } }
table 50932 Doc { fields { field(1; Id; Integer) { } field(2; B; Blob) { } } keys { key(PK; Id) { } } }
codeunit 50933 Importer
{
    [TryFunction] procedure Try(Port: Integer; Xml: Text; var R: Text)
    var D: Record Doc temporary; I: InStream; O: OutStream;
    begin
        D.B.CreateOutStream(O, TextEncoding::UTF8); O.WriteText(Xml); D.B.CreateInStream(I, TextEncoding::UTF8);
        R := Format(Xmlport.Import(Port, I), 0, 9);
    end;
    procedure Do(Port: Integer; Xml: Text): Text var R: Text; begin if not Try(Port, Xml, R) then exit('ERR'); exit(R); end;
}
"#;

/// What `Starter.Start` answers when `body` runs in a subscriber of `event`, with the ports of [`IMPORT`] and `M: Codeunit Importer`.
fn started_with_import(event: &str, body: &str) -> String {
    let open = sub(50920, event, body).replace("I: Integer;", "I: Integer; M: Codeunit Importer;");
    started(&[IMPORT.to_string(), open])
}

/// A guarded static import inside a TryFunction whose result is used, nothing pending, no row written (corpus-pr2655:"LT COS Tests",
/// the XMLPORT cells). An import that writes rows or fails is not measured there: the session opens as if no subscriber had run.
#[test]
fn a_subscriber_of_a_started_session_imports_in_a_try_function() {
    for event in ["OnCompanyOpen", "OnCompanyOpenCompleted"] {
        let import = |port: u32, xml: &str| {
            started_with_import(
                event,
                &format!("L.E := CopyStr(M.Do({port}, '{xml}'), 1, 80); L.Insert();"),
            )
        };
        assert_eq!(import(50930, "<Root></Root>"), "true:true;run;", "{event}");
        assert_eq!(import(50931, "<Root><T><Id>1</Id></T></Root>"), "true:run;", "{event}");
        assert_eq!(import(50930, "<Root>"), "true:run;", "{event}");
    }
}

/// What `Starter.StartArmed` answers, and the rows of `Other` left, when the first OnCompanyOpen subscriber does `act` (after a
/// Commit), starts a session of codeunit `runs`, notes what that returned and does `then`.
fn started_in_open_tx(act: &str, runs: &str, then: &str) -> (String, String) {
    let open = sub(
        50920,
        "OnCompanyOpen",
        &format!("if not A.Get() then exit; A.Delete(); Commit(); {act} L.E := Format(StartSession(I, Codeunit::{runs}), 0, 9); L.Insert(); {then}"),
    )
    .replace("I: Integer;", "I: Integer; A: Record Arm; R: RecordRef;");
    let app = format!("{BASE}{open}");
    let mut s = session(&[("A", &[], &app, true)]);
    (call(&mut s, "StartArmed"), call(&mut s, "ReadOther"))
}

/// A subscriber of OnCompanyOpen with a pending Insert or a lock starts a session that neither writes nor reads what is held
/// (corpus-pr2655:"LT COS Tests", the cells INSERT, LOCK, RILOCK, RRLOCK, REPEAT and RRILOCK with SESSION): StartSession answers true
/// and the pending rows stay pending.
#[test]
fn a_subscriber_starts_a_session_while_its_transaction_holds_rows_or_locks() {
    let own = |s: &str, n: &str| (s.to_string(), n.to_string());
    let insert = "O.Id := 7; O.Insert();";
    for act in [
        "O.LockTable();",
        "O.ReadIsolation := IsolationLevel::UpdLock; if O.FindSet() then;",
        "O.ReadIsolation := IsolationLevel::RepeatableRead; if O.FindSet() then;",
        "R.Open(Database::Other); R.LockTable();",
        "R.Open(Database::Other); R.ReadIsolation := IsolationLevel::UpdLock; if R.FindSet() then;",
    ] {
        assert_eq!(
            started_in_open_tx(act, "Nothing", ""),
            own("true:true;run;", "0"),
            "{act}"
        );
    }
    assert_eq!(started_in_open_tx(insert, "Nothing", ""), own("true:true;run;", "1"));
    // The error of the subscriber takes the pending row back: the end of the session it started did not commit it.
    let failed = started_in_open_tx(insert, "Nothing", "Error('x');");
    assert_eq!(failed, own("false:", "0"));
}

/// A session that writes a row of a table its starter does not hold: the row is committed, and the starter's pending row stays
/// (corpus-pr2655:"LT CTX Tests"/Session_Insert_ReadSet, whose child writes its log while the Insert is pending).
#[test]
fn a_session_started_in_an_open_transaction_writes_its_own_rows() {
    let done = started_in_open_tx("O.Id := 7; O.Insert();", "Started", "");
    assert_eq!(done, ("true:run;true;run;".to_string(), "1".to_string()));
}

/// Not measured, so the session opens as if no subscriber had run: a session that reads a held table in another way than the cells,
/// and a pending write that is no Insert.
#[test]
fn a_session_started_in_an_open_transaction_keeps_mains_answer_where_no_cell_is() {
    let insert = "O.Id := 7; O.Insert();";
    for (act, runs) in [
        (insert, "ReadsOther"),
        ("O.LockTable();", "ReadsOther"),
        ("O.Id := 7; O.Insert(); O.Rename(8);", "Nothing"),
    ] {
        let (answer, other) = started_in_open_tx(act, runs, "");
        assert_eq!((answer.as_str(), other.as_str()), ("true:run;", "0"), "{act} {runs}");
    }
}

/// What `Starter.StartArmed` answers when an OnCompanyOpen subscriber of the session it starts sets the type to Update after
/// `read` of the armed table, and `Prepare` ran `before` first: `false:` when the set raises.
fn set_after_read(before: &str, read: &str) -> String {
    subscriber_after(
        before,
        &format!("{read} CurrentTransactionType(TransactionType::Update);"),
    )
}

/// What `Starter.StartArmed` answers when an OnCompanyOpen subscriber of the session it starts runs `body`.
fn subscriber_after(before: &str, body: &str) -> String {
    subscriber_after_with(before, body, "")
}

/// The base objects, whose Starter has a `Prepare` that runs `before`.
fn base_with_prepare(before: &str) -> String {
    BASE.replace(
        "procedure ReadSeen()",
        &format!("procedure Prepare(): Text var A: Record Arm; O: Record Other; N: Record Integer; I: Integer; begin {before} end; procedure ReadSeen()"),
    )
}

/// [`subscriber_after`] with the objects `other` in an app that depends on the one under test.
fn subscriber_after_with(before: &str, body: &str, other: &str) -> String {
    let base = base_with_prepare(before);
    let src = format!(
        "{base} table 50952 Counts {{ fields {{ field(1; Id; Integer) {{ }} field(2; Arms; Integer) {{ FieldClass = FlowField; CalcFormula = count(Arm); }}
        field(3; HasArm; Boolean) {{ FieldClass = FlowField; CalcFormula = exist(Arm); }} }} keys {{ key(PK; Id) {{ }} }} }}
        codeunit 50951 Sets {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
        local procedure S() var A: Record Arm; O: Record Other; C: Record Counts; L: Record Seen; N: Record Integer; begin {body} end; }}"
    );
    let mut s = session(&[("A", &[], &src, true), ("X", &[0], other, false)]);
    call(&mut s, "Prepare");
    call(&mut s, "StartArmed")
}

/// A first plain Count, FindFirst or FindLast of a table by a started session goes past the server's data cache and starts the
/// transaction, so a set to Update raises (corpus-pr2939:"LT CTX First Read Tests"; assumption `company-open-pending-transaction`).
/// An insert and a delete are no read: a first Count after them raises (BC 28.5, a standalone probe). The set takes effect,
/// main's answer, where no cell covers the read: CalcFields, and a table never written.
#[test]
fn a_set_raises_only_after_a_read_known_to_be_the_first() {
    let opens = "true:run;";
    for (before, read, answer) in [
        ("", "if A.Count() = 1 then;", "false:"),
        ("", "if A.FindFirst() then;", "false:"),
        ("", "if A.FindLast() then;", "false:"),
        ("if A.IsEmpty() then;", "if A.Count() = 1 then;", "false:"),
        ("A.Insert(); A.Delete(); Commit();", "if A.Count() = 1 then;", "false:"),
        ("", "C.CalcFields(Arms);", opens),
        ("", "C.CalcFields(HasArm); if A.Count() = 1 then;", opens),
        ("", "if O.FindSet() then;", opens),
    ] {
        let got = set_after_read(before, read);
        assert!(got.starts_with(answer), "{before} | {read}: {got}");
    }
}

/// A read no cell measured keeps main's answer: the set takes effect and the subscriber goes on (corpus-pr2655:"LT COS Tests"). A filtered
/// Count is such a read, and so is `Get()` of a table nothing wrote.
#[test]
fn a_set_after_a_read_no_cell_measured_takes_effect() {
    for read in [
        "A.SetRange(Id, 0); if A.Count() = 1 then;",
        "if O.Get() then;",
        "C.CalcFields(Arms);",
    ] {
        let read = format!(
            "{read} CurrentTransactionType(TransactionType::Update); \
             if CurrentTransactionType() = TransactionType::Update then begin L.E := 'open'; L.Insert(); Commit(); end;"
        );
        let got = subscriber_after("", &read);
        assert_eq!(got, "true:open;run;", "{read}");
    }
}

/// `n` rows of `Other`, committed, and then `read`.
fn rows_and(n: u32, read: &str) -> String {
    format!("for I := 1 to {n} do begin O.Id := I; O.Insert(); end; Commit(); {read}")
}

/// A read the test session made decides what a later one of the same table does, by the view of the later one and by the rows a
/// FindSet read (corpus PR 2939, assumption `company-open-pending-transaction`: Mixed_*, FindSetToEnd_*, FindSetHalf_1000Rows).
/// Where no cell is, the set takes effect.
#[test]
fn a_set_after_a_read_in_another_view_or_of_many_rows() {
    let opens = "true:run;";
    let to_end = "if O.FindSet() then repeat until O.Next() = 0;";
    let one = "O.SetRange(Id, 1);";
    for (n, before, read, answer) in [
        (1, "if O.Count() = 1 then;", "if O.IsEmpty() then;", "false:"),
        (1, "if O.Get(1) then;", "if O.Count() = 1 then;", "false:"),
        (1, "if O.Get(1) then;", "if O.FindFirst() then;", opens),
        (2, "if O.Get(2) then;", "if O.FindFirst() then;", opens),
        (3, to_end, "O.Reset(); if O.FindFirst() then;", opens),
        (
            3,
            "O.FindSet(); O.Next();",
            "O.Reset(); if O.FindFirst() then;",
            "false:",
        ),
        (1024, to_end, "O.Reset(); if O.FindFirst() then;", opens),
        (1025, to_end, "O.Reset(); if O.FindFirst() then;", "false:"),
        (1025, to_end, "O.Reset(); if O.Count() = 1025 then;", opens),
        (
            1,
            "if O.Count() = 1 then;",
            "O.ReadIsolation := IsolationLevel::UpdLock; if O.Count() = 1 then;",
            "false:",
        ),
    ] {
        let got = set_after_read(&rows_and(n, before), &format!("{one} {read}"));
        assert!(got.starts_with(answer), "{n} rows, {before} | {read}: {got}");
    }
}

/// No read of a platform table is judged by the cells of the app tables (corpus PR 2939, Table_INT and Table_USER): the server
/// computes the rows of a virtual table, and others use the system tables too. Nor is one of a table that another app extends.
#[test]
fn a_set_after_a_read_of_another_kind_of_table() {
    let virtual_table = ["Count() = 1", "FindFirst()", "IsEmpty()", "Get(5)"];
    for read in virtual_table {
        let before = "if N.FindFirst() then; if N.IsEmpty() then; if N.Get(5) then;";
        let got = set_after_read(before, &format!("N.SetRange(Number, 5); if N.{read} then;"));
        assert_eq!(got, "true:run;", "{read}");
    }
    let extension = "tableextension 50990 OtherExt extends Other { fields { field(50990; X; Integer) { } } }";
    let set = "if O.Count() = 1 then; CurrentTransactionType(TransactionType::Update);";
    let own_app = subscriber_after(&rows_and(1, ""), set);
    let other_app = subscriber_after_with(&rows_and(1, ""), set, extension);
    assert_eq!((&own_app[..6], other_app.as_str()), ("false:", "true:run;"));
}

/// A read in OnAfterInitialization of System Application starts the transaction as one in OnCompanyOpen does (corpus PR 2939,
/// AfterInit_SAMEEVENT and AfterInit_COMPANYOPEN).
#[test]
fn a_set_after_a_read_in_on_after_initialization() {
    let set = "CurrentTransactionType(TransactionType::Update);";
    let read = "if O.Count() = 1 then;";
    for (before, first, later, opens) in [
        ("", format!("{read} {set}"), "", false),
        ("", read.to_string(), set, false),
        ("", String::new(), set, true),
        (read, read.to_string(), set, true),
        (read, format!("{read} {set}"), "", true),
    ] {
        let subs = [
            initialization_sub("OnAfterInitialization", &first),
            sub(50920, "OnCompanyOpen", later),
        ];
        let mut s = session_after_microsoft(&base_with_prepare(&rows_and(1, before)), &subs);
        call(&mut s, "Prepare");
        assert_eq!(
            call(&mut s, "Start").starts_with("true:"),
            opens,
            "{before} | {first} | {later}"
        );
    }
}

#[path = "started_open_rule_tests.rs"]
mod rules;
