//! ADR-066 amendment 8: the carry chain's walk keeps the SingleInstance state from member to member (serial, ADR-070).
//!
//! ADR-066 amendment 11, option 1: a member that is in the chain only because its tests take numbers
//! (`ChainWhy::TestsTakeNumbers`) runs with fresh single instances in the walk, as codeunits outside the chain do. Its
//! order dependence is flagged and run again in the lane as amendments 4, 5 and 7 say. A member whose OnRun takes the
//! number keeps amendment 8.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{ChainWhy, CorpusRuntime, Manifest, RunOptions, SuiteRun};

const BASE: &str = r#"
codeunit 50261 SinglesAheadInstaller
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() begin NumberSequence.Insert('SHARED'); end;
}
codeunit 50262 "Singles Ahead Count"
{
    SingleInstance = true;
    procedure Bump() begin Count += 1; end;
    var Count: Integer;
}
codeunit 50263 "Singles Ahead Flag"
{
    SingleInstance = true;
    procedure SetFlag(V: Text) begin Flag := V; end;
    procedure GetFlag(): Text begin exit(Flag); end;
    var Flag: Text;
}
"#;

/// Chain members: each takes a number of the install code's sequence (so it is in the carry chain and hands the number
/// on) and reads and writes the SingleInstance count. Each passes in any order. With `in_onrun` the OnRun trigger takes
/// the number (`ChainWhy::OnRunWritesState`: the walk keeps the single instances);
/// otherwise the test does (`ChainWhy::TestsTakeNumbers`: fresh single instances, amendment 11).
const MEMBERS: u32 = 40;

fn source(in_onrun: bool) -> String {
    (0..MEMBERS)
        .map(|i| {
            let id = 60260 + i;
            let (onrun, take) = if in_onrun {
                (
                    "trigger OnRun() var N: BigInteger; begin N := NumberSequence.Next('SHARED'); end;",
                    "",
                )
            } else {
                ("", "N := NumberSequence.Next('SHARED');")
            };
            format!(
                r#"
codeunit {id} "Singles Ahead {id}"
{{
    Subtype = Test;
    {onrun}
    [Test] procedure Bumps{id}()
    var I: Integer; N: BigInteger; W: BigInteger; S: Codeunit "Singles Ahead Count";
    begin
        {take}
        S.Bump();
    end;
}}
"#
            )
        })
        .collect()
}

fn run(src: &str, opts: &RunOptions) -> CorpusRuntime {
    CorpusRuntime::try_run_suites_with(
        vec![app("main", &["base"], src), app("base", &[], BASE)],
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        &[manifest("Me"), manifest("Microsoft")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    )
    .expect("the run starts")
}

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.into())],
    }
}

fn manifest(p: &str) -> Manifest {
    Manifest {
        unsourced: Default::default(),
        implied_dependencies: Vec::new(),
        propagate_dependencies: None,
        listed_dependencies: None,
        publisher: p.into(),
        version: "1.0.0.0".into(),
        resources: vec![],
        include_source: false,
        target: String::new(),
        logo: None,
        description: None,
        layout_files: Vec::new(),
        id_ranges: Vec::new(),
        translations: false,
        package_data: false,
        package_data_files: Vec::new(),
        web_services: Default::default(),
        translation_files: Vec::new(),
        translation_source: None,
        runtime: None,
        app_json_keys: Vec::new(),
        internals_visible_to: Vec::new(),
        symbols: vec![],
    }
}

#[test]
fn a_chain_whose_members_use_single_instance_state_keeps_it_from_member_to_member() {
    let rt = run(
        &source(true),
        &RunOptions {
            strict_order: true,
            ..Default::default()
        },
    );
    for r in rt.results() {
        assert_eq!(r.outcome, Outcome::Pass, "{}", r.test);
    }
    let chain = &rt.phases.chain;
    assert_eq!(
        chain.members.len(),
        MEMBERS as usize,
        "every codeunit's OnRun takes numbers"
    );
    assert!(
        chain.members.iter().all(|m| m.why == ChainWhy::OnRunWritesState),
        "{:?}",
        chain.members
    );
    assert_eq!(chain.singles_kept, MEMBERS as usize, "{:?}", chain);
}

/// ADR-070 (gap 1 of its review, numbers-only members with fresh state, closed): members that are in the chain only for
/// the numbers their tests take keep the walk's single instances like every other codeunit of the strict walk, and none
/// is flagged (P7: corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft against corpus:"CU P7 A Setter"/OnRun, corpus:"CU P7 A Setter"/P7A_SetsSingleInstanceValueAndInsertsRows, corpus:"CU P7 A Setter"/P7A_SecondTestSeesFirstTestsStateAndRows).
#[test]
fn members_that_take_numbers_keep_the_single_instances_in_the_strict_walk() {
    let rt = run(
        &source(false),
        &RunOptions {
            strict_order: true,
            ..Default::default()
        },
    );
    for r in rt.results() {
        assert_eq!(r.outcome, Outcome::Pass, "{}", r.test);
    }
    let chain = &rt.phases.chain;
    assert_eq!(
        chain.members.len(),
        MEMBERS as usize,
        "every codeunit's tests take numbers"
    );
    assert!(
        chain.members.iter().all(|m| m.why == ChainWhy::TestsTakeNumbers),
        "{:?}",
        chain.members
    );
    let flagged = rt.results().iter().filter(|r| !r.assumptions.is_empty()).count();
    assert_eq!(flagged, 0, "`Count += 1` is a write first (amendment 3, R1)");
    assert_eq!(chain.singles_kept, MEMBERS as usize, "{chain:?}");
}

/// ADR-070: a member that takes numbers and needs the SingleInstance state an earlier member left (P7:
/// corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft against corpus:"CU P7 A Setter"/OnRun, corpus:"CU P7 A Setter"/P7A_SetsSingleInstanceValueAndInsertsRows, corpus:"CU P7 A Setter"/P7A_SecondTestSeesFirstTestsStateAndRows) runs once, in BC's order, and passes unflagged
/// in the strict walk.
#[test]
fn a_member_that_takes_numbers_and_needs_an_earlier_members_state_passes_unflagged_in_the_strict_walk() {
    let src = r#"
codeunit 60300 "Numbers Setter"
{
    Subtype = Test;
    [Test] procedure SetsTheFlag()
    var N: BigInteger; S: Codeunit "Singles Ahead Flag";
    begin
        N := NumberSequence.Next('SHARED');
        S.SetFlag('left');
    end;
}
codeunit 60301 "Numbers Reader"
{
    Subtype = Test;
    [Test] procedure ReadsTheFlag()
    var N: BigInteger; S: Codeunit "Singles Ahead Flag";
    begin
        N := NumberSequence.Next('SHARED');
        if N <> 1 then Error('number %1', N);
        if S.GetFlag() <> 'left' then Error('flag is %1', S.GetFlag());
    end;
}
"#;
    let rt = run(
        src,
        &RunOptions {
            strict_order: true,
            ..Default::default()
        },
    );
    let result = |t: &str| {
        rt.results()
            .iter()
            .find(|r| r.test == t)
            .unwrap_or_else(|| panic!("{t} ran"))
    };
    let chain = &rt.phases.chain;
    assert!(
        chain.members.iter().all(|m| m.why == ChainWhy::TestsTakeNumbers),
        "{:?}",
        chain.members
    );
    assert_eq!(result("ReadsTheFlag").outcome, Outcome::Pass, "{:?}", rt.results());
    assert!(result("ReadsTheFlag").assumptions.is_empty(), "{:?}", rt.results());
    assert_eq!(result("SetsTheFlag").outcome, Outcome::Pass);
    assert!(result("SetsTheFlag").assumptions.is_empty());
}

/// Two codeunits on the TestRunnerHub that insert into one table. Its subscriber turns the insert event on once a flag row is
/// there and counts its asks in a SingleInstance codeunit; the event's subscriber writes a row that says it ran. The first
/// codeunit (`Disabled`) inserts without the flag row, then commits it.
const SETUP_ASKED_AGAIN: &str = r#"
table 60400 "Asked Row" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 60401 "Turns On" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 60402 "Event Ran" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 60403 "Ask Count"
{
    SingleInstance = true;
    procedure Add() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end;
    var N: Integer;
}
codeunit 60404 "Setup Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", GetDatabaseTableTriggerSetup, '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var T: Record "Turns On"; C: Codeunit "Ask Count";
    begin
        if TableId <> Database::"Asked Row" then exit;
        C.Add();
        OnDatabaseInsert := not T.IsEmpty();
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", OnDatabaseInsert, '', false, false)]
    local procedure Inserted(RecRef: RecordRef)
    var E: Record "Event Ran";
    begin
        if RecRef.Number <> Database::"Asked Row" then exit;
        E.No := 1;
        if E.Insert() then;
    end;
}
codeunit 60410 "Asks First"
{
    Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Disabled;
    [Test] procedure AsksFirst()
    var R: Record "Asked Row"; T: Record "Turns On"; E: Record "Event Ran";
    begin
        R.No := 1; R.Insert();
        T.No := 1; T.Insert();
        Commit();
        if not E.IsEmpty() then Error('the event ran');
    end;
}
codeunit 60411 "Asks Later"
{
    Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = ISOLATION;
    [Test] procedure TakesTheFirstAnswer()
    var R: Record "Asked Row"; T: Record "Turns On"; E: Record "Event Ran";
    begin
        if T.IsEmpty() then Error('the first codeunit left no row');
        R.No := 2; R.Insert();
        if not E.IsEmpty() then Error('the event ran');
    end;
    [Test] procedure AsksNothing()
    var R: Record "Asked Row"; C: Codeunit "Ask Count"; Before: Integer;
    begin
        Before := C.Get();
        R.No := 3; R.Insert();
        if (Before <> 1) or (C.Get() <> 1) then Error('asked %1, then %2 times', Before, C.Get());
    end;
}
"#;

/// BC asks for a table's Global Triggers setup once per session and runs the codeunits of the hub in one: in BC's order the
/// later codeunit's insert takes the first answer and asks nothing (al-vm `moved_setups.rs`, which has the citations).
#[test]
fn an_asked_trigger_setup_moves_with_the_single_instances_in_the_strict_walk() {
    for isolation in ["Disabled", "Codeunit", "Function"] {
        let rt = run(&SETUP_ASKED_AGAIN.replace("ISOLATION", isolation), &strict());
        for r in rt.results() {
            assert_eq!(r.outcome, Outcome::Pass, "{isolation} {}", r.test);
        }
        assert_eq!(rt.results().len(), 3, "{isolation}");
    }
}

/// BC's order on the TestRunnerHub, each codeunit under its RequiredTestIsolation.
fn strict() -> RunOptions {
    RunOptions {
        strict_order: true,
        required_isolation: true,
        ..Default::default()
    }
}

/// A codeunit under `FIRST_ISOLATION` runs `FIRST_BODY`, a later one `LATER_BODY` and then inserts into the asked table and
/// counts the asks. The setup subscriber computes a power whose products are rounded (assumption
/// `power-whole-exponent-products`), so the ask has a mark of its own.
const SETUP_MOVES: &str = r#"
table 2000000006 Company { DataPerCompany = false;
    fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { }
        field(8000; Id; Guid) { } }
    keys { key(PK; Name) { } } }
codeunit 60402 "Adds Other Company"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var C: Record Company;
    begin
        if not C.Get(CompanyName()) then begin C.Name := CompanyName(); C.Insert(); Commit(); end;
        CopyCompany(CompanyName(), 'Other');
    end;
}
table 60400 "Asked Row" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 60403 "Ask Count"
{
    SingleInstance = true;
    procedure Add() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end;
    var N: Integer;
}
codeunit 60404 "Setup Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", GetDatabaseTableTriggerSetup, '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var C: Codeunit "Ask Count";
    begin
        if TableId <> Database::"Asked Row" then exit;
        C.Add();
        OnDatabaseInsert := Power(1.0000001, 8) > 1;
    end;
}
codeunit 60405 "Bound Setup Subs"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", GetDatabaseTableTriggerSetup, '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;
}
codeunit 60406 "Bound Other Subs"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", OnDatabaseInsert, '', false, false)]
    local procedure Inserted(RecRef: RecordRef) begin end;
}
codeunit 60410 "Asks First"
{
    Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = FIRST_ISOLATION;
    [Test] procedure AsksFirst()
    var Bound: Codeunit "Bound Setup Subs"; Other: Codeunit "Bound Other Subs";
    begin
        FIRST_BODY
    end;
    local procedure Ask(No: Integer) var R: Record "Asked Row"; begin R.No := No; R.Insert(); end;
    local procedure AskOther(No: Integer) var R: Record "Asked Row"; begin R.ChangeCompany('Other'); R.No := No; R.Insert(); end;
    local procedure AskOtherByRef(No: Integer)
    var R: RecordRef;
    begin
        R.Open(Database::"Asked Row", false, 'Other');
        R.Field(1).Value := No;
        R.Insert();
    end;
}
codeunit 60411 "Asks Later"
{
    Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Codeunit;
    [Test] procedure Later()
    var C: Codeunit "Ask Count"; Bound: Codeunit "Bound Setup Subs"; Other: Codeunit "Bound Other Subs"; Before: Integer;
    begin
        Before := C.Get();
        LATER_BODY
        Ask(21);
        if C.Get() - Before <> WANT then Error('%1 asks', C.Get() - Before);
    end;
    [Test] procedure LaterAgain() begin Ask(22); end;
    local procedure Ask(No: Integer) var R: Record "Asked Row"; begin R.No := No; R.Insert(); end;
    local procedure AskOther(No: Integer) var R: Record "Asked Row"; begin R.ChangeCompany('Other'); R.No := No; R.Insert(); end;
}
codeunit 60412 "Asks Last"
{
    Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Codeunit;
    [Test] procedure Last() var R: Record "Asked Row"; begin R.No := 31; R.Insert(); end;
}
"#;

/// Runs [`SETUP_MOVES`] and checks that the later codeunit's insert asked `asks` times, and that the first test of each
/// codeunit to use the answer carries the ask's mark, asked again or not, and its second test does not.
fn setup_moves(first_isolation: &str, first: &str, later: &str, asks: u32) {
    let src = (SETUP_MOVES.replace("FIRST_ISOLATION", first_isolation))
        .replace("FIRST_BODY", first)
        .replace("LATER_BODY", later)
        .replace("WANT", &asks.to_string());
    let rt = run(&src, &strict());
    let shape = format!("{first_isolation}: {first} / {later}");
    assert_eq!(rt.results().len(), 4, "{shape}");
    for r in rt.results() {
        assert_eq!(r.outcome, Outcome::Pass, "{shape}: {}", r.test);
        let marks = format!("{:?}", r.assumptions);
        assert_eq!(
            marks.contains("PowerWholeExponentProducts"),
            r.test != "LaterAgain",
            "{shape}: {} {marks}",
            r.test
        );
    }
}

/// Whether BC keeps the answer of an ask by a write in another company is not measured: the later codeunit asks again. An
/// answer asked in the session's company stays for a write in another one
/// (corpus:"LT AZ Event Tests"/GlobalTriggerSetup_SecondCompany).
#[test]
fn a_setup_asked_by_a_write_in_another_company_is_asked_again() {
    setup_moves("Disabled", "AskOther(1); Commit();", "", 1);
    setup_moves("Disabled", "AskOther(1); Ask(2); Commit();", "", 1);
    setup_moves("Disabled", "AskOtherByRef(1); Commit();", "", 1);
    setup_moves("Disabled", "Ask(1); AskOther(2); Commit();", "", 0);
    setup_moves("Disabled", "Ask(1); Commit();", "AskOther(20);", 0);
}

/// The first test that takes a moved answer rests on what the ask rested on.
#[test]
fn a_mark_of_the_ask_stays_on_the_moved_setup() {
    setup_moves("Disabled", "Ask(1); Commit();", "", 0);
}

/// Whether BC keeps the answer where the work of the codeunit that asked is rolled back is not measured: the later codeunit
/// asks again.
#[test]
fn a_setup_asked_in_work_that_is_rolled_back_is_asked_again() {
    setup_moves("Codeunit", "Ask(1);", "", 1);
    setup_moves("Function", "Ask(1);", "", 1);
    setup_moves("Disabled", "asserterror begin Ask(1); Error('undone'); end;", "", 1);
}

/// Whether BC keeps the answer once a manual subscriber of the setup event was bound or unbound is not measured: the later
/// codeunit asks again. A subscriber of another event changes nothing, and an answer the codeunit took before the bind stays.
#[test]
fn a_setup_is_asked_again_after_a_bind_or_unbind_of_a_setup_subscriber() {
    setup_moves("Disabled", "Ask(1); Commit();", "BindSubscription(Bound);", 1);
    setup_moves(
        "Disabled",
        "Ask(1); Commit(); BindSubscription(Bound); UnbindSubscription(Bound);",
        "",
        1,
    );
    setup_moves("Disabled", "BindSubscription(Bound); Ask(1); Commit();", "", 1);
    setup_moves("Disabled", "Ask(1); Commit();", "BindSubscription(Other);", 0);
    setup_moves("Disabled", "Ask(1); Commit();", "Ask(20); BindSubscription(Bound);", 0);
}
