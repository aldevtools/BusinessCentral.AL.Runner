//! The `Global Triggers` setup ask of a partial Disabled codeunit counts only when it reads nothing that can differ from
//! Business Central there (`carry_after/uncertain.rs`): tables that a codeunit which did not run to its end can write, what
//! a whole codeunit that read one of them can write, and the SingleInstance globals an earlier codeunit can write. Else the
//! full reach stays and the later reader is not run, as on main. BC runs the codeunits in one session
//! (corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const APP: &str = r#"
table 51900 "Asked Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 51901 "Whole Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 51902 "Switch Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 51903 "Source Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 51904 "Second Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 51905 "Step Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
codeunit 51901 "Flag"
{
    SingleInstance = true;
    var On: Boolean;
    procedure Set() begin On := true; end;
    procedure Get(): Boolean begin exit(On); end;
}
codeunit 51900 "Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"Source Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnSource(var Rec: Record "Source Row"; RunTrigger: Boolean) var S: Record "Switch Row"; begin if S.Insert() then; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var Flag: Codeunit "Flag"; Switch: Record "Switch Row"; Second: Record "Second Row";
    begin
        {setup}
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef) var Again: RecordRef;
    begin
        Again.Open(RecRef.Number + 1);
        if Again.Insert() then;
    end;
    {subscriber}
}
codeunit 51910 "First" { Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = {isolation};
    [Test] procedure T1First() var Flag: Codeunit "Flag"; {source} begin {first} end; }
codeunit 51911 "Second" { Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Disabled;
    [Test] procedure T2Second() var Flag: Codeunit "Flag"; Switch: Record "Switch Row"; Second: Record "Second Row"; Step: Record "Step Row"; begin {second} end; }
codeunit 51912 "Asks" { Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Disabled;
    [Test] procedure T3Asks() var Asked: Record "Asked Row"; begin if Asked.Insert() then; Commit(); Error('asked'); end; }
codeunit 51913 "Writes" { Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Disabled;
    [Test] procedure T4Writes() var W: Record "Whole Row"; begin W.K := 'W'; W.Insert(); Commit(); end; }
codeunit 51914 "Reads" { Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Function;
    [Test] procedure T5Reads() var W: Record "Whole Row"; begin if W.Count() <> 1 then Error('%1 rows', W.Count()); end; }
"#;

/// Whether the reader of the whole table runs and passes. `order`: BC's order in one session (`--strict-order`).
fn reader_passes(replace: &[(&str, &str)], strict_order: bool, second_passes: bool) -> bool {
    let app = replace.iter().fold(APP.to_string(), |app, (k, v)| app.replace(k, v));
    let app = ["{subscriber}", "{source}"]
        .iter()
        .fold(app, |app, k| app.replace(k, ""));
    let opts = RunOptions {
        required_isolation: true,
        strict_order,
        ..Default::default()
    };
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), app)],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    );
    let of = |test: &str| {
        let r = rt.results().iter().find(|r| r.test == test);
        r.unwrap_or_else(|| panic!("{test}: no result")).outcome.clone()
    };
    assert_eq!(
        of("T2Second") == Outcome::Pass,
        second_passes,
        "{replace:?}: {:?}",
        of("T2Second")
    );
    assert_ne!(of("T3Asks"), Outcome::Pass, "{replace:?}");
    let reader = of("T5Reads");
    assert!(!matches!(reader, Outcome::Fail(_)), "{replace:?}: {reader:?}");
    reader == Outcome::Pass
}

const READS_SECOND: &str =
    "if TableId = Database::\"Asked Row\" then if not Second.IsEmpty() then OnDatabaseInsert := true;";
const READS_FLAG: &str = "if TableId = Database::\"Asked Row\" then if Flag.Get() then OnDatabaseInsert := true;";

/// The first codeunit stops before it inserts a row whose subscriber writes the switch.
const STOPS: [&str; 2] = [
    "Sleep(-1); Source.Insert();",
    "if Source.IsEmpty() then Error('early'); Source.Insert();",
];

#[test]
fn a_whole_codeunit_that_read_an_uncertain_table_makes_what_it_can_write_uncertain() {
    const ON_STEP: &str = r#"[EventSubscriber(ObjectType::Table, Database::"Step Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnStep(var Rec: Record "Step Row"; RunTrigger: Boolean) var S: Record "Switch Row"; Second: Record "Second Row"; begin if not S.IsEmpty() then Second.Insert(); end;"#;
    let asks = format!(
        "if TableId = Database::\"Step Row\" then if not Switch.IsEmpty() then OnDatabaseInsert := true; {READS_SECOND}"
    );
    for first in STOPS {
        for (second, setup, subscriber, passes) in [
            ("if not Switch.IsEmpty() then Second.Insert();", READS_SECOND, "", false),
            ("Step.Insert();", READS_SECOND, ON_STEP, false),
            ("Step.Insert();", asks.as_str(), "", false),
            // It reads no uncertain table: what it did not write here it does not write in BC either.
            ("if 1 = 2 then Second.Insert();", READS_SECOND, "", true),
        ] {
            let app = [
                ("{isolation}", "Disabled"),
                ("{source}", "Source: Record \"Source Row\";"),
                ("{first}", first),
                ("{second}", second),
                ("{setup}", setup),
                ("{subscriber}", subscriber),
            ];
            for strict in [false, true] {
                assert_eq!(reader_passes(&app, strict, true), passes, "strict {strict}: {app:?}");
            }
        }
    }
}

#[test]
fn a_single_instance_global_an_earlier_codeunit_can_write_is_uncertain_for_the_ask() {
    for (isolation, first, passes) in [
        ("Disabled", "Flag.Set();", false),
        ("Function", "Flag.Set();", false),
        ("Disabled", "Sleep(-1); Flag.Set();", false),
        ("Disabled", "if not Flag.Get() then Error('early'); Flag.Set();", false),
        ("Disabled", "", true),
    ] {
        let app = [
            ("{isolation}", isolation),
            ("{first}", first),
            ("{second}", ""),
            ("{setup}", READS_FLAG),
        ];
        for strict in [false, true] {
            assert_eq!(reader_passes(&app, strict, true), passes, "strict {strict}: {app:?}");
        }
    }
}

const READS_WORK_DATE: &str =
    "if TableId = Database::\"Asked Row\" then if WorkDate() = 20300101D then OnDatabaseInsert := true;";
const READS_FILE: &str =
    "if TableId = Database::\"Asked Row\" then if 1 = 2 then if File.Exists('x') then OnDatabaseInsert := true;";
const RAISES: &str = "if TableId = Database::\"Asked Row\" then OnAsk(OnDatabaseInsert);";
/// A manual subscriber of an event the setup raises, which a SingleInstance codeunit can keep bound.
const MANUAL: &str = r#"[IntegrationEvent(false, false)] local procedure OnAsk(var On: Boolean) begin end;
}
codeunit 51920 "Manual Sub"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Subscribers", 'OnAsk', '', false, false)]
    local procedure OnAsk(var On: Boolean) begin On := true; end;
}
codeunit 51921 "Holder"
{
    SingleInstance = true;
    var Sub: Codeunit "Manual Sub";
    procedure Bind() begin BindSubscription(Sub); end;"#;

/// BC keeps WorkDate, the session language and a manual binding in the session, as it does a SingleInstance global.
#[test]
fn session_state_an_earlier_codeunit_can_write_is_uncertain_for_the_ask() {
    let binds = "Holder.Bind();";
    for (isolation, first, setup, subscriber, passes) in [
        ("Disabled", "WorkDate(20300101D);", READS_WORK_DATE, "", false),
        ("Function", "WorkDate(20300101D);", READS_WORK_DATE, "", false),
        (
            "Disabled",
            "Sleep(-1); WorkDate(20300101D);",
            READS_WORK_DATE,
            "",
            false,
        ),
        ("Disabled", "if WorkDate() = 0D then;", READS_WORK_DATE, "", true),
        // The ask does not read what the first codeunit writes.
        ("Disabled", "WorkDate(20300101D);", READS_SECOND, "", true),
        ("Disabled", binds, RAISES, MANUAL, false),
        ("Function", binds, RAISES, MANUAL, false),
        ("Disabled", binds, READS_SECOND, MANUAL, true),
        ("Disabled", "", RAISES, MANUAL, true),
        // The language: any subscriber can read it.
        ("Disabled", "GlobalLanguage(1031);", READS_SECOND, "", false),
        // A file: the setup counts as reading it when its code can.
        ("Disabled", "if f.Create('x') then f.Close();", READS_FILE, "", false),
        ("Function", "if f.Create('x') then f.Close();", READS_FILE, "", false),
        ("Disabled", "", READS_FILE, "", true),
        ("Disabled", "if f.Create('x') then f.Close();", READS_SECOND, "", true),
    ] {
        let source = match first {
            _ if first == binds => "Holder: Codeunit \"Holder\";",
            _ if first.contains("f.Create") => "f: File;",
            _ => "",
        };
        let app = [
            ("{isolation}", isolation),
            ("{source}", source),
            ("{first}", first),
            ("{second}", ""),
            ("{setup}", setup),
            ("{subscriber}", subscriber),
        ];
        assert_eq!(reader_passes(&app, false, true), passes, "{app:?}");
    }
}

/// The flag reaches the ask through a table that a whole codeunit writes only when the flag is set.
#[test]
fn a_whole_codeunit_that_read_a_global_an_earlier_one_can_write_makes_what_it_can_write_uncertain() {
    for (first, passes) in [("Flag.Set();", false), ("Sleep(-1); Flag.Set();", false), ("", true)] {
        let app = [
            ("{isolation}", "Function"),
            ("{first}", first),
            ("{second}", "if Flag.Get() then if Second.Insert() then;"),
            ("{setup}", READS_SECOND),
        ];
        assert_eq!(reader_passes(&app, false, true), passes, "{app:?}");
    }
}
