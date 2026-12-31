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
/// known: one that fails there too (its writer is not listed, or it has an error of its own), and one that passes there
/// but changed isolated storage or a number sequence.
#[test]
fn a_probe_that_is_not_recorded_still_counts_as_not_known() {
    let cases = [
        ("its writer is not listed", "", &[READER][..], false),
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
