//! The Global Triggers setups an earlier codeunit asked (al-vm `moved_setups.rs`, which has the citations) belong to the test
//! session: a session `StartSession` starts asks for itself, in its company open and in its codeunit, and the test session
//! goes on with the answer it had.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};

/// The first codeunit asks for "Asked Row" while the answer is "off", turns it on and commits. The setup subscriber logs each
/// ask in a row, which a started session shares, and computes a power whose products are rounded (assumption
/// `power-whole-exponent-products`), so each ask has a mark of its own.
const SOURCE: &str = r#"
table 60500 "Asked Row" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 60501 "Call Log" { fields { field(1; No; Integer) { } field(2; Raised; Boolean) { } } keys { key(PK; No) { } } }
table 60502 "Switch" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 60500 "Calls"
{
    procedure Add(Raised: Boolean) var L: Record "Call Log"; begin L.No := L.Count() + 1; L.Raised := Raised; L.Insert(); end;
    procedure Get(Raised: Boolean): Integer var L: Record "Call Log"; begin L.SetRange(Raised, Raised); exit(L.Count()); end;
}
codeunit 60501 "Setup Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", GetDatabaseTableTriggerSetup, '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var C: Codeunit "Calls"; S: Record "Switch";
    begin
        if TableId <> Database::"Asked Row" then exit;
        C.Add(false);
        OnDatabaseInsert := (Power(1.0000001, 8) > 1) and S.Get(1);
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", OnDatabaseInsert, '', false, false)]
    local procedure Inserted(RecRef: RecordRef)
    var C: Codeunit "Calls";
    begin
        if RecRef.Number = Database::"Asked Row" then C.Add(true);
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", OnCompanyOpen, '', false, false)]
    local procedure Opened()
    var R: Record "Asked Row"; S: Record "Switch";
    begin
        if not S.Get(2) then exit;
        R.No := 60; R.Insert();
        if S.Get(3) then Sleep(2000);
    end;
}
codeunit 60502 "Bound Setup Subs"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", GetDatabaseTableTriggerSetup, '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;
}
codeunit 60503 "Nothing" { trigger OnRun() begin end; }
codeunit 60504 "Writes" { trigger OnRun() var R: Record "Asked Row"; begin R.No := 50; R.Insert(); end; }
codeunit 60505 "Binds" { trigger OnRun() var B: Codeunit "Bound Setup Subs"; begin BindSubscription(B); end; }
codeunit 60510 "Asks First"
{
    Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Disabled;
    [Test] procedure AsksFirst()
    var R: Record "Asked Row"; S: Record "Switch"; C: Codeunit "Calls";
    begin
        R.No := 1; R.Insert();
        S.No := 1; S.Insert();
        Commit();
        if (C.Get(false) <> 1) or (C.Get(true) <> 0) then Error('%1 asks, %2 events', C.Get(false), C.Get(true));
    end;
}
codeunit 60511 "Asks Later"
{
    Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Disabled;
    [Test] procedure Later()
    var Bound: Codeunit "Bound Setup Subs";
    begin
        LATER_BODY
    end;
    [Test] procedure LaterAgain() begin Writes(22, 0, 0); end;
    local procedure Arm(No: Integer) var S: Record "Switch"; begin S.No := No; S.Insert(); end;
    local procedure TurnOff() var S: Record "Switch"; begin S.Get(1); S.Delete(); end;
    /// The test writes the table itself.
    local procedure Writes(No: Integer; Asks: Integer; Events: Integer)
    var R: Record "Asked Row"; A: Integer; E: Integer;
    begin
        Before(A, E);
        R.No := No; R.Insert();
        After(A + Asks, E + Events);
    end;
    local procedure Starts(Id: Integer; Asks: Integer; Events: Integer)
    var S: Integer; A: Integer; E: Integer;
    begin
        Commit();
        Before(A, E);
        StartSession(S, Id);
        After(A + Asks, E + Events);
    end;
    local procedure Before(var A: Integer; var E: Integer) var C: Codeunit "Calls"; begin A := C.Get(false); E := C.Get(true); end;
    local procedure After(A: Integer; E: Integer)
    var C: Codeunit "Calls";
    begin
        if (C.Get(false) <> A) or (C.Get(true) <> E) then Error('%1 asks for %2, %3 events for %4', C.Get(false), A, C.Get(true), E);
    end;
}
"#;

/// Runs [`SOURCE`] with `body` as the later codeunit's first test, in BC's order on the TestRunnerHub. That test carries the
/// mark of an ask, and the next one, which takes the same answer, does not.
fn later(body: &str) {
    later_marks(body, false);
}

/// As [`later`]; `again`: whether the next test carries the mark.
fn later_marks(body: &str, again: bool) {
    marks_of(SOURCE, body, true, again);
}

/// As [`later`], where the first codeunit's ask alone has a mark: a later ask finds the switch on and computes nothing.
/// `first`, `again`: whether the later codeunit's first and second test carry it.
fn later_with_a_mark_on_the_first_ask(body: &str, first: bool, again: bool) {
    let every = "OnDatabaseInsert := (Power(1.0000001, 8) > 1) and S.Get(1);";
    let only_first =
        "OnDatabaseInsert := S.Get(1); if not OnDatabaseInsert then OnDatabaseInsert := Power(1.0000001, 8) < 1;";
    assert!(SOURCE.contains(every));
    marks_of(&SOURCE.replace(every, only_first), body, first, again);
}

fn marks_of(source: &str, body: &str, first: bool, again: bool) {
    let app = AppSource {
        id: "main".into(),
        name: "main".into(),
        dependencies: vec![],
        files: vec![("main.al".into(), source.replace("LATER_BODY", body))],
    };
    let manifest = Manifest {
        publisher: "Me".into(),
        ..Default::default()
    };
    let opts = RunOptions {
        strict_order: true,
        required_isolation: true,
        ..Default::default()
    };
    let rt = CorpusRuntime::try_run_suites_with(
        vec![app],
        vec![al_sema::AppKind::Workspace],
        &[manifest],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    )
    .expect("the run starts");
    assert_eq!(rt.results().len(), 3, "{body}");
    for r in rt.results() {
        assert_eq!(r.outcome, Outcome::Pass, "{body}: {}", r.test);
        let marks = format!("{:?}", r.assumptions);
        let carries = match r.test.as_str() {
            "Later" => first,
            "LaterAgain" => again,
            _ => true,
        };
        assert_eq!(
            marks.contains("PowerWholeExponentProducts"),
            carries,
            "{body}: {} {marks}",
            r.test
        );
    }
}

/// The test that takes the first codeunit's answer carries the mark of its ask. A test whose started session asked without
/// that mark did not take the answer.
#[test]
fn the_mark_of_the_first_ask_goes_to_the_test_that_takes_its_answer() {
    let later = later_with_a_mark_on_the_first_ask;
    later("Starts(Codeunit::Writes, 1, 1);", false, true);
    later("Starts(Codeunit::Writes, 1, 1); Writes(21, 0, 0);", true, false);
    later("Writes(20, 0, 0); Starts(Codeunit::Writes, 1, 1);", true, false);
    later("Starts(Codeunit::Nothing, 0, 0);", false, true);
}

/// The started codeunit asks and gets the answer of now ("on": its event runs); the test's own write keeps the first
/// codeunit's answer ("off"), taken before the session started or not.
#[test]
fn a_started_session_asks_for_itself_and_the_test_keeps_the_first_answer() {
    later("Starts(Codeunit::Writes, 1, 1); Writes(21, 0, 0);");
    later("Writes(20, 0, 0); Starts(Codeunit::Writes, 1, 1); Writes(21, 0, 0);");
    later("Starts(Codeunit::Writes, 1, 1);");
}

/// The write of a company-open subscriber is no take of the test's: the test's own write carries the mark of the first ask.
/// Once with an open that is served, and once with one that is undone (its subscriber also sleeps).
#[test]
fn a_company_open_of_a_started_session_takes_no_answer_of_the_test() {
    // The rows a served open left carry its marks to the next test too.
    later_marks("Arm(2); Starts(Codeunit::Nothing, 1, 1); Writes(21, 0, 0);", true);
    later("Arm(2); Arm(3); Starts(Codeunit::Nothing, 0, 0); Writes(21, 0, 0);");
}

/// A bind of a setup subscriber ends the moves (al-vm `moved_setups.rs`) in a started session too. An answer the test took
/// before the bind stays the test's own.
#[test]
fn a_started_session_asks_for_itself_past_a_bind() {
    later("TurnOff(); Starts(Codeunit::Binds, 0, 0); Writes(21, 1, 0);");
    later("Writes(20, 0, 0); BindSubscription(Bound); Starts(Codeunit::Writes, 1, 1); Writes(21, 0, 0);");
}
