//! ADR-070 amendment 1: a corpus run runs its order probes (`RunOptions::strict_after`) in BC's order first, and the
//! default run then knows which tables a probe under Disabled isolation changes. The shape is corpus codeunit 85634:
//! its test needs the SingleInstance state an earlier codeunit leaves, so it fails in the default order, and what a failed
//! Disabled codeunit leaves is not pinned (the file header of corpus:"LT QU Codeunit A").

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, StrictAfter, SuiteRun};

/// `Both` is changed in both orders, `In Order` only when the setter ran first, `Reached` never: a routine the probe can
/// call writes it, and any other table through a RecordRef.
const PROBE: &str = r#"
table 50700 "Both" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 50701 "In Order" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 50702 "Reached" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50703 "Probe State"
{
    SingleInstance = true;
    procedure SetFlag(V: Text) begin Flag := V; end;
    procedure GetFlag(): Text begin exit(Flag); end;
    var Flag: Text;
}
codeunit 60700 "Probe Setter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure SetsTheFlag() var S: Codeunit "Probe State"; begin S.SetFlag('left'); end;
}
codeunit 60701 "Probe Reader"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure ReadsTheFlag()
    var S: Codeunit "Probe State"; B: Record "Both"; O: Record "In Order";
    begin
        B.K := 'A'; B.Insert(); Commit();
        if S.GetFlag() = 'never' then WritesAnything(Database::"Reached");
        if S.GetFlag() <> 'left' then Error('flag is %1', S.GetFlag());
        O.K := 'A'; O.Insert();
        {more}
    end;
    local procedure WritesAnything(T: Integer) var R: Record "Reached"; Ref: RecordRef;
    begin R.Insert(); Ref.Open(T); Ref.Insert(); end;
}
codeunit 60702 "Later Reads Reached"
{
    Subtype = Test;
    [Test] procedure ReadsReached() var R: Record "Reached"; begin if R.Count() <> 0 then Error('reached %1', R.Count()); end;
}
codeunit 60703 "Later Reads Both"
{
    Subtype = Test;
    [Test] procedure ReadsBoth() var B: Record "Both"; begin if B.Count() <> 1 then Error('both %1', B.Count()); end;
}
codeunit 60704 "Later Reads In Order"
{
    Subtype = Test;
    [Test] procedure ReadsInOrder() var O: Record "In Order"; begin if O.Count() <> 1 then Error('in order %1', O.Count()); end;
}
"#;

const SETTER: u32 = 60700;
const READER: u32 = 60701;

/// More codeunits after the probe. `Copies Reached` runs under Disabled isolation and hands on what it read of "Reached".
const AFTER: &str = r#"
table 50704 "Copied" { fields { field(1; N; Integer) { } } keys { key(PK; N) { Clustered = true; } } }
codeunit 60705 "Later Tests In Turn"
{
    Subtype = Test;
    [Test] procedure ReadsNothing() begin end;
    [Test] procedure ThenReadsReached() var R: Record "Reached"; begin if not R.IsEmpty() then Error('rows'); end;
    [Test] procedure ThenReadsNothing() begin end;
}
codeunit 60706 "Later OnRun Reads"
{
    Subtype = Test;
    trigger OnRun() var R: Record "Reached"; begin if R.IsEmpty() then; end;
    [Test] procedure AfterOnRun() begin end;
}
codeunit 60707 "Copies Reached"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Copies() var R: Record "Reached"; C: Record "Copied"; begin C.N := R.Count(); C.Insert(); end;
}
codeunit 60708 "Later Reads Copied"
{
    Subtype = Test;
    [Test] procedure ReadsCopied() var C: Record "Copied"; begin C.FindFirst(); if C.N <> 0 then Error('copied %1', C.N); end;
}
"#;

fn run(more: &str, opts: RunOptions) -> CorpusRuntime {
    run_source(PROBE.replace("{more}", more), opts)
}

fn run_source(source: String, opts: RunOptions) -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), source)],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            required_isolation: true,
            ..opts
        },
    )
}

/// A corpus run that lists `probes`.
fn listing(probes: &[u32]) -> RunOptions {
    RunOptions {
        strict_after: Some(StrictAfter {
            only: probes.iter().map(|&id| (0, id)).collect(),
            listed: probes.iter().map(|&id| (String::new(), id)).collect(),
        }),
        ..Default::default()
    }
}

/// The outcome the run ends with for `test`.
fn outcome(rt: &CorpusRuntime, codeunit: u32, test: &str) -> Outcome {
    let name = test.into();
    rt.outcome_in("", &al_testrun::CaseId { codeunit, name })
}

/// `test` is not run, because of what the probe left.
fn refused(rt: &CorpusRuntime, codeunit: u32, test: &str) -> bool {
    matches!(outcome(rt, codeunit, test), Outcome::NotRun(why) if why.contains("Probe Reader") && why.contains("is not pinned"))
}

/// Condition 2: a later codeunit that reads only what the probe could have changed, and did not change in BC's order, runs.
/// Condition 3: one that reads a table the probe changed is refused, also when only the run in BC's order changed it.
#[test]
fn the_default_run_knows_the_tables_a_listed_probe_changed() {
    let rt = run("", listing(&[SETTER, READER]));
    assert_eq!(outcome(&rt, READER, "ReadsTheFlag"), Outcome::Pass, "in BC's order");
    let in_default = rt.default_order_recorded(
        None,
        &al_testrun::CaseId {
            codeunit: READER,
            name: "ReadsTheFlag".into(),
        },
    );
    assert!(matches!(in_default, Some(Outcome::Fail(_))), "{in_default:?}");
    assert_eq!(outcome(&rt, 60702, "ReadsReached"), Outcome::Pass);
    assert!(refused(&rt, 60703, "ReadsBoth"), "{:?}", rt.results());
    assert!(refused(&rt, 60704, "ReadsInOrder"), "{:?}", rt.results());
    assert_eq!(rt.phases.compiles, 1);
}

/// Condition 1: without a list (every `al-runner` run) both orders answer as before: the default order refuses each reader
/// of a table the failed codeunit can reach, and BC's order runs them all.
#[test]
fn a_run_without_listed_probes_keeps_its_answers_in_both_orders() {
    let rt = run("", RunOptions::default());
    assert!(matches!(outcome(&rt, READER, "ReadsTheFlag"), Outcome::Fail(_)));
    for (id, test) in [(60702, "ReadsReached"), (60703, "ReadsBoth"), (60704, "ReadsInOrder")] {
        assert!(refused(&rt, id, test), "{test}: {:?}", rt.results());
    }
    let strict = RunOptions {
        strict_order: true,
        ..Default::default()
    };
    let rt = run("", strict);
    for r in rt.results() {
        assert_eq!(r.outcome, Outcome::Pass, "{}", r.test);
        assert!(r.assumptions.is_empty(), "{}", r.test);
    }
}

/// The ids `test` ran through.
fn ids(rt: &CorpusRuntime, codeunit: u32, test: &str) -> Vec<&'static str> {
    let name = test.into();
    let hits = rt.assumptions_in("", &al_testrun::CaseId { codeunit, name });
    hits.iter().map(|a| a.info().id).collect()
}

/// A record from a pass that ran through an assumption hands the id on to each test it lets run: from the first test of a
/// codeunit that reads such a table on, to every test when its OnRun does, and to a reader of what such a codeunit left. A
/// record from a clean pass hands on nothing.
#[test]
fn a_test_that_the_record_of_a_flagged_pass_lets_run_has_its_ids() {
    const ID: &str = "decimal-limit-rounds-down";
    let source = |more: &str| {
        let probe = PROBE.replace("{more}", more);
        let probe = probe.replace("O: Record \"In Order\";\n", "O: Record \"In Order\"; D: Decimal;\n");
        [probe, AFTER.to_string()].concat()
    };
    let tests = [
        (60702, "ReadsReached", true),
        (60705, "ReadsNothing", false),
        (60705, "ThenReadsReached", true),
        (60705, "ThenReadsNothing", true),
        (60706, "AfterOnRun", true),
        (60707, "Copies", true),
        (60708, "ReadsCopied", true),
    ];
    for (more, flagged) in [("D := 1;", false), ("D := 79228162514264337593543950335.0;", true)] {
        let rt = run_source(source(more), listing(&[SETTER, READER]));
        assert_eq!(outcome(&rt, READER, "ReadsTheFlag"), Outcome::Pass, "{more}");
        assert_eq!(ids(&rt, READER, "ReadsTheFlag").contains(&ID), flagged, "{more}");
        let mut wrong = vec![];
        for (codeunit, test, reads) in tests {
            let (o, got) = (outcome(&rt, codeunit, test), ids(&rt, codeunit, test));
            if o != Outcome::Pass || got.contains(&ID) != (flagged && reads) {
                wrong.push((test, o, got));
            }
        }
        assert!(wrong.is_empty(), "{more}: {wrong:?}");
    }
}

/// A probe that ran after a refused step, in either order, keeps the answer of a codeunit that is not recorded. In BC's
/// order: a listed codeunit before it was refused while it ran. In the default order: the probe fails after it touched a
/// table that install code which was stopped writes, on a branch it does not take in BC's order.
#[test]
fn a_probe_that_ran_after_a_refused_step_counts_as_not_known() {
    let sets = "[Test] procedure SetsTheFlag()";
    let refused_before = PROBE.replace(
        sets,
        &format!("[Test] procedure AIsRefused() begin Sleep(-1); end;\n    {sets}"),
    );
    let install = r#"
table 50705 "Seeded" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50706 "Stopped Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var S: Record "Seeded"; begin GlobalLanguage(-5); S.K := 'A'; S.Insert(); end;
}
"#;
    let touches =
        "if S.GetFlag() <> 'left' then begin Ref.Open(50705); if Ref.IsEmpty() then; Ref.Close(); end;\n        {more}";
    let in_default = [
        &PROBE
            .replace("O: Record \"In Order\";\n", "O: Record \"In Order\"; Ref: RecordRef;\n")
            .replace(
                "if S.GetFlag() <> 'left' then Error",
                &touches.replace("{more}", "if S.GetFlag() <> 'left' then Error"),
            ),
        install,
    ]
    .concat();
    for (what, source, after_refused) in [
        ("in BC's order", refused_before, true),
        ("in the default order", in_default, false),
    ] {
        let rt = run_source(source.replace("{more}", ""), listing(&[SETTER, READER]));
        assert_eq!(outcome(&rt, READER, "ReadsTheFlag"), Outcome::Pass, "{what}");
        let marked = ids(&rt, READER, "ReadsTheFlag").contains(&"ran-after-refused-step");
        assert_eq!(marked, after_refused, "{what}");
        assert!(refused(&rt, 60702, "ReadsReached"), "{what}: {:?}", rt.results());
    }
}

/// Condition 2: a probe the run in BC's order did not measure to its end is not recorded, so what it left counts as not
/// known: one that fails there too, and one that passes there but changed isolated storage or a number sequence.
#[test]
fn a_probe_that_is_not_recorded_still_counts_as_not_known() {
    let cases = [
        (
            "it fails in BC's order",
            "Error('later');",
            &[SETTER, READER][..],
            false,
        ),
        (
            "it changes isolated storage",
            "IsolatedStorage.Set('K', 'V');",
            &[SETTER, READER][..],
            true,
        ),
        (
            "it makes a number sequence",
            "NumberSequence.Insert('PROBESEQ');",
            &[SETTER, READER][..],
            true,
        ),
        (
            "it asks for a number sequence, and the numbers taken before it are not handed on",
            "if NumberSequence.Exists('PROBESEQ') then Error('exists');",
            &[SETTER, READER][..],
            true,
        ),
        (
            "what it reads is not known: it can run any codeunit",
            "if S.GetFlag() = 'never' then Codeunit.Run(StrLen(S.GetFlag()));",
            &[SETTER, READER][..],
            true,
        ),
    ];
    let mut wrong = vec![];
    for (what, more, probes, passes_in_order) in cases {
        let rt = run(more, listing(probes));
        let in_order = outcome(&rt, READER, "ReadsTheFlag");
        assert_eq!(in_order == Outcome::Pass, passes_in_order, "{what}: {in_order:?}");
        if !refused(&rt, 60702, "ReadsReached") {
            wrong.push((what, outcome(&rt, 60702, "ReadsReached")));
        }
    }
    assert!(wrong.is_empty(), "{wrong:?}");
}

/// An unlisted codeunit under Disabled isolation that runs before the probe, in place of `{more}` in the setter's.
const UNLISTED: &str = r#"
table 50706 "Left Before" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 60699 "Unlisted Writer"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure LeavesARow() var L: Record "Left Before"; begin L.K := 'A'; L.Insert(); {more} end;
}
"#;

/// `PROBE` and an unlisted writer before it; the probe changes "Reached" only when that writer left its row.
fn with_unlisted_writer(more: &str) -> String {
    let probe = PROBE
        .replace(
            "O: Record \"In Order\";\n",
            "O: Record \"In Order\"; L: Record \"Left Before\"; R: Record \"Reached\";\n",
        )
        .replace("{more}", "if not L.IsEmpty() then begin R.K := 'A'; R.Insert(); end;");
    [probe, UNLISTED.replace("{more}", more)].concat()
}

/// The run in BC's order also holds an unlisted codeunit that leaves rows before a listed one: without it the probe passes
/// there and changes less, and a later reader of "Reached" would run on rows BC does not have.
#[test]
fn a_probe_is_recorded_after_the_unlisted_codeunits_that_leave_rows_before_it() {
    let rt = run_source(with_unlisted_writer(""), listing(&[SETTER, READER]));
    assert_eq!(outcome(&rt, READER, "ReadsTheFlag"), Outcome::Pass);
    assert!(refused(&rt, 60702, "ReadsReached"), "{:?}", rt.results());
}

/// An unlisted codeunit before the probe that fails in BC's order, or is refused there: the probe after it is not recorded.
#[test]
fn a_probe_after_an_unlisted_codeunit_that_did_not_end_is_not_recorded() {
    for more in ["Error('fails');", "Sleep(-1);"] {
        let source = [PROBE.replace("{more}", ""), UNLISTED.replace("{more}", more)].concat();
        let rt = run_source(source, listing(&[SETTER, READER]));
        assert_eq!(outcome(&rt, READER, "ReadsTheFlag"), Outcome::Pass, "{more}");
        assert!(refused(&rt, 60702, "ReadsReached"), "{more}: {:?}", rt.results());
    }
}

/// An unlisted codeunit on the probe's leg that leaves no row, before the probe.
const UNLISTED_STATE: &str = r#"
codeunit 50707 "Left State"
{
    SingleInstance = true;
    procedure Set() begin IsLeft := true; end;
    procedure Get(): Boolean begin exit(IsLeft); end;
    procedure SetOther() begin Other := true; end;
    var IsLeft: Boolean; Other: Boolean;
}
table 50708 "Event Written" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50709 "Sets At Event"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure TurnOn(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin if TableId = Database::"Event Written" then OnDatabaseInsert := true; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure Inserted(RecRef: RecordRef) var S: Codeunit "Left State";
    begin if RecRef.Number = Database::"Event Written" then S.Set(); end;
}
codeunit 60699 "Unlisted State Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure Leaves() var S: Codeunit "Left State"; E: Record "Event Written"; begin {more} end;
}
"#;

/// `PROBE` after the unlisted writer with the body `writes`; the probe changes "Reached" when that writer called `Set`.
fn after_unlisted_state(writes: &str) -> CorpusRuntime {
    let reads = "if LeftState.Get() then begin R.K := 'A'; R.Insert(); end;";
    let probe = PROBE.replace("{more}", reads).replace(
        "O: Record \"In Order\";\n",
        "O: Record \"In Order\"; LeftState: Codeunit \"Left State\"; R: Record \"Reached\";\n",
    );
    let rt = run_source(
        probe + &UNLISTED_STATE.replace("{more}", writes),
        listing(&[SETTER, READER]),
    );
    assert_eq!(outcome(&rt, READER, "ReadsTheFlag"), Outcome::Pass, "{writes}");
    rt
}

/// The run in BC's order also holds an unlisted codeunit that leaves no row and writes a global of a SingleInstance
/// codeunit that the probe reads: the probe branches on that state and changes "Reached".
#[test]
fn a_probe_is_recorded_after_the_unlisted_writer_of_a_global_it_reads() {
    let rt = after_unlisted_state("S.Set();");
    assert_eq!(outcome(&rt, 60699, "Leaves"), Outcome::Pass);
    assert!(refused(&rt, 60702, "ReadsReached"), "{:?}", rt.results());
}

/// It does not hold an unlisted codeunit that writes another global, also one of the same codeunit. This one is refused
/// where it runs, and a probe after a refused codeunit has no record: with the record, "Reached" is known.
#[test]
fn an_unlisted_writer_of_a_global_the_probe_does_not_read_is_not_held() {
    let rt = after_unlisted_state("S.SetOther(); Sleep(-1);");
    assert_eq!(outcome(&rt, 60702, "ReadsReached"), Outcome::Pass);
    let held = after_unlisted_state("S.Set(); Sleep(-1);");
    assert!(refused(&held, 60702, "ReadsReached"), "{:?}", held.results());
}

/// Nor one that writes the global the probe reads only through a subscriber of a database event, which the row it inserts
/// runs (the Limit of ADR-070 amendment 1). It is refused after that, so a run that held it has no record of the probe.
#[test]
fn an_unlisted_writer_through_a_database_event_only_is_not_held() {
    let rt = after_unlisted_state("E.Insert(); if not S.Get() then Error('not set'); Sleep(-1);");
    let writer = outcome(&rt, 60699, "Leaves");
    assert!(matches!(writer, Outcome::NotRun(_)), "{writer:?}");
    assert_eq!(outcome(&rt, 60702, "ReadsReached"), Outcome::Pass);
}

/// The shape of Microsoft's change log: a subscriber of the database events keeps its setup in a SingleInstance codeunit
/// and writes "Reached" for each row of "Both" when the setup switches it on. An unlisted codeunit, which runner 130450
/// rolls back, writes that setup and has it read.
const SWITCHED_LOG: &str = r#"
table 402 "Log Setup" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50712 "Log Of Rows"
{
    SingleInstance = true;
    procedure ReadSetup() var LogSetup: Record "Log Setup"; begin IsOn := not LogSetup.IsEmpty(); IsRead := true; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure TurnOn(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin if TableId = Database::"Both" then OnDatabaseInsert := true; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure Inserted(RecRef: RecordRef) var R: Record "Reached";
    begin
        if RecRef.Number <> Database::"Both" then exit;
        if not IsRead then ReadSetup();
        if IsOn then begin R.K := 'LOG'; R.Insert(); end;
    end;
    var IsOn: Boolean; IsRead: Boolean;
}
codeunit 60699 "Unlisted Switches On"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure SwitchesOn() var S: Record "Log Setup"; Log: Codeunit "Log Of Rows"; begin S.K := 'A'; S.Insert(); Log.ReadSetup(); end;
}
"#;

/// `PROBE` after the unlisted codeunit of `SWITCHED_LOG`.
fn after_switched_log(opts: RunOptions) -> CorpusRuntime {
    after_log(SWITCHED_LOG, opts)
}

/// `PROBE` after the unlisted codeunit of `log`, a form of `SWITCHED_LOG`.
fn after_log(log: &str, opts: RunOptions) -> CorpusRuntime {
    let rt = run_source(PROBE.replace("{more}", "") + log, opts);
    assert_eq!(outcome(&rt, 60699, "SwitchesOn"), Outcome::Pass);
    rt
}

/// The run in BC's order also holds an unlisted codeunit whose own code writes table 402, 403 or 404, before the probe: the
/// probe's row is then logged as on BC, so its record has "Reached", and a later reader of it is refused.
#[test]
fn a_probe_is_recorded_after_the_unlisted_writer_of_a_change_log_setup_table() {
    for table in ["402", "403", "404"] {
        let log = SWITCHED_LOG.replace("table 402 ", &format!("table {table} "));
        let rt = after_log(&log, listing(&[SETTER, READER]));
        assert!(refused(&rt, 60702, "ReadsReached"), "{table}: {:?}", rt.results());
    }
}

/// Another setup table such a subscriber reads does not count (the Limit of ADR-070 amendment 1): its writer is not held,
/// the record misses "Reached", and the later reader runs.
#[test]
fn an_unlisted_writer_of_another_setup_table_of_a_database_event_is_not_held() {
    let log = SWITCHED_LOG.replace("table 402 ", "table 50710 ");
    let rt = after_log(&log, listing(&[SETTER, READER]));
    assert_eq!(outcome(&rt, 60702, "ReadsReached"), Outcome::Pass);
}

/// A writer of that setup under Disabled isolation leaves its rows, and the log reads them at the probe's row: the writer
/// runs before the probe too, so the table the log writes is not known to a later reader. Under Codeunit isolation the same
/// writer commits too, but the rows are rolled back and the log stays off, so the record does not have that table.
#[test]
fn what_a_log_writes_after_a_setup_that_stays_is_not_known_to_later_readers() {
    let commits = SWITCHED_LOG.replace(" Log.ReadSetup(); end;", " Commit(); end;");
    let rt = after_log(&commits, listing(&[SETTER, READER]));
    assert_eq!(outcome(&rt, 60702, "ReadsReached"), Outcome::Pass);

    let stays = commits.replace("TestPermissions = Disabled;", "RequiredTestIsolation = Disabled;");
    let rt = after_log(&stays, listing(&[SETTER, READER]));
    assert!(refused(&rt, 60702, "ReadsReached"), "{:?}", rt.results());
}

/// Condition 1 with such a codeunit: without a list (every `al-runner` run) both orders answer as before. The default order refuses the reader of "Reached"
/// for the failed probe, and `--strict-order` runs every codeunit, so the reader meets the row the log wrote.
#[test]
fn a_writer_of_the_setup_of_a_database_event_changes_no_run_without_a_list() {
    let rt = after_switched_log(RunOptions::default());
    assert!(matches!(outcome(&rt, READER, "ReadsTheFlag"), Outcome::Fail(_)));
    assert!(refused(&rt, 60702, "ReadsReached"), "{:?}", rt.results());
    let strict = RunOptions {
        strict_order: true,
        ..Default::default()
    };
    let rt = after_switched_log(strict);
    assert_eq!(outcome(&rt, READER, "ReadsTheFlag"), Outcome::Pass);
    let reads = outcome(&rt, 60702, "ReadsReached");
    assert!(
        matches!(&reads, Outcome::Fail(why) if format!("{why:?}").contains("reached 1")),
        "{reads:?}"
    );
}

/// The report has the outcome of an unlisted codeunit in the default order, once, also when it ran in BC's order before a
/// listed one and ended otherwise there: this one needs the state of a listed setter.
#[test]
fn an_unlisted_codeunit_keeps_its_outcome_of_the_default_run() {
    const EARLY_SETTER: &str = r#"
codeunit 60698 "Early Setter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure SetsTheFlagEarly() var S: Codeunit "Probe State"; begin S.SetFlag('left'); end;
}
"#;
    let needs = "NeedsTheFlag();";
    let unlisted = UNLISTED.replace("{more}", needs).replace(
        "    [Test] procedure LeavesARow()",
        "    local procedure NeedsTheFlag() var S: Codeunit \"Probe State\"; begin if S.GetFlag() <> 'left' then Error('no flag'); end;\n    [Test] procedure LeavesARow()",
    );
    let source = [&PROBE.replace("{more}", ""), EARLY_SETTER, &unlisted].concat();
    let told = std::sync::Arc::new(std::sync::Mutex::new(vec![]));
    let sink = told.clone();
    let mut opts = listing(&[60698, SETTER, READER]);
    opts.hooks.on_test = Some(std::sync::Arc::new(move |e: al_testrun::events::TestEvent| {
        sink.lock().unwrap().push((e.codeunit, e.outcome));
    }));
    let rt = run_source(source, opts);
    let is_default = |o: &Outcome| matches!(o, Outcome::Fail(why) if format!("{why:?}").contains("no flag"));
    let reported = outcome(&rt, 60699, "LeavesARow");
    assert!(is_default(&reported), "{reported:?}");
    let case = al_testrun::CaseId {
        codeunit: 60699,
        name: "LeavesARow".into(),
    };
    assert_eq!(rt.default_order_recorded(None, &case), None);
    let told = told.lock().unwrap();
    let mine: Vec<_> = told.iter().filter(|(id, _)| *id == 60699).collect();
    assert!(mine.len() == 1 && is_default(&mine[0].1), "{mine:?}");
}

/// Under runner 130450: a listed codeunit meets the row and the isolated storage an unlisted OnRun before it left
/// (corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunCommittedStorage), and the number a listed test before it took stays
/// taken (corpus:"LT Y35 B2 Reads Test"/C302_B2_TestWritesStorage): a codeunit whose tests only take numbers is held when
/// it is listed (`writes-for`).
#[test]
fn a_listed_codeunit_runs_after_what_an_unlisted_onrun_and_a_listed_number_taker_left() {
    const SOURCE: &str = r#"
table 50700 "Left" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50701 "Seeds"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() begin NumberSequence.Insert('PROBESEQ', 1, 1); end;
}
codeunit 60700 "OnRun Writer"
{
    Subtype = Test;
    trigger OnRun() var L: Record "Left"; begin L.K := 'A'; L.Insert(); Commit(); end;
    [Test] procedure Nothing() begin end;
}
codeunit 60701 "Number Taker"
{
    Subtype = Test;
    [Test] procedure Takes() begin if NumberSequence.Next('PROBESEQ') = 0 then; end;
}
codeunit 60697 "Unlisted Storing OnRun"
{
    Subtype = Test;
    trigger OnRun() begin IsolatedStorage.Set('LEFT', 'x'); end;
    [Test] procedure Own() begin end;
}
codeunit 60702 "Listed Reader"
{
    Subtype = Test;
    [Test] procedure ReadsTheRow() var L: Record "Left"; begin if L.Count() <> 1 then Error('rows %1', L.Count()); end;
    [Test] procedure ReadsTheStorage() begin if not IsolatedStorage.Contains('LEFT') then Error('no storage'); end;
    [Test] procedure TakesTheSecond()
    var N: BigInteger;
    begin N := NumberSequence.Next('PROBESEQ'); if N <> 2 then Error('number %1', N); end;
}
"#;
    let rt = run_source(SOURCE.into(), listing(&[60701, 60702]));
    assert_eq!(outcome(&rt, 60702, "ReadsTheRow"), Outcome::Pass);
    assert_eq!(outcome(&rt, 60702, "ReadsTheStorage"), Outcome::Pass);
    assert_eq!(outcome(&rt, 60702, "TakesTheSecond"), Outcome::Pass);
}
