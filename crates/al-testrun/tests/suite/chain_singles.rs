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
        links: Default::default(),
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
