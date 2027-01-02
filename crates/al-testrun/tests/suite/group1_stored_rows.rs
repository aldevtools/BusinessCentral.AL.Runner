//! A test codeunit reads rows without the filter group 1 set of their table, and what it read goes on to the next one: in a
//! stored row under TestIsolation = Disabled, in a single instance in BC's order. The later codeunit's call that is refused
//! without assumption `group-one-filter-forms-other-variable` runs, flagged: the read counts for the codeunit that made it
//! (al-vm `group1_sessions/main_rows.rs`).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const OBJECTS: &str = r#"
table 60000 "GSR Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Id) { } } }
table 60001 "GSR Host"
{
    fields { field(1; Id; Integer) { } field(2; Kept; Integer) { } field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("GSR Row"); } }
    keys { key(PK; Id) { } }
}
codeunit 60010 "GSR First"
{
    Subtype = Test;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Stores()
    var R, Holder : Record "GSR Row"; H: Record "GSR Host"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Insert();
        end;
        Holder.FilterGroup(1); Holder.SetRange(Flag, true); Holder.FilterGroup(0);
        H.Id := 1; H.Insert();
        H.CalcFields(Cnt); H.Kept := 7;
        H.Modify();
        Commit();
    end;
}
codeunit 60011 "GSR Second"
{
    Subtype = Test;
    [Test]
    procedure ReadsAndCalls()
    var H: Record "GSR Host"; Holder, Other : Record "GSR Row";
    begin
        H.Get(1);
        Holder.FilterGroup(1); Holder.SetRange(Flag, true); Holder.FilterGroup(0);
        if Other.Count() <> 2 then Error('count');
        if H.Kept <> 7 then Error('kept %1', H.Kept);
    end;
}
"#;

/// The two tests' outcomes under Disabled isolation, each with whether it carries an assumption mark.
fn outcomes(objects: &str) -> Vec<(Outcome, bool)> {
    let opts = RunOptions {
        isolation: Some(TestIsolation::Disabled),
        ..Default::default()
    };
    outcomes_with(objects, &opts)
}

fn outcomes_with(objects: &str, opts: &RunOptions) -> Vec<(Outcome, bool)> {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), objects.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    );
    (rt.results().iter())
        .map(|r| (r.outcome.clone(), !r.assumptions.is_empty()))
        .collect()
}

/// What the read gave is not asserted: BC applies the set to a FlowField count over the table (probe cells
/// B_FlowCount_*, measured on the 28 series); al-runner answers that read without the set (issue 12500).
#[test]
fn a_later_codeunit_s_call_is_served_after_a_read_past_the_set() {
    let o = outcomes(OBJECTS);
    assert_eq!(o.len(), 2, "{o:?}");
    assert_eq!(o[0].0, Outcome::Pass, "{o:?}");
    assert_eq!(o[1], (Outcome::Pass, true), "{o:?}");
}

/// The codeunit that read past the set, and then a codeunit with a call on a table of its own that is refused without the
/// assumption.
const ONE_SESSION: &str = r#"
table 60000 "GSR Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Id) { } } }
table 60001 "GSR Host"
{
    fields { field(1; Id; Integer) { } field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("GSR Row"); } }
    keys { key(PK; Id) { } }
}
table 60002 "GSL Own" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Id) { } } }
codeunit 60020 "GSL Keeper"
{
    SingleInstance = true;
    var N: Integer;
    procedure Set(V: Integer) begin N := V; end;
}
codeunit 60010 "GSL First"
{
    Subtype = Test;
    [Test]
    procedure ReadsPastTheSet()
    var R, Holder : Record "GSR Row"; H: Record "GSR Host"; K: Codeunit "GSL Keeper"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Insert();
        end;
        Holder.FilterGroup(1); Holder.SetRange(Flag, true); Holder.FilterGroup(0);
        H.Id := 1; H.Insert();
        H.CalcFields(Cnt);
        KEEP
    end;
CALL_IN_FIRST
}
codeunit 60011 "GSL Second"
{
    Subtype = Test;
    CALL
}
"#;

const CALL: &str = r#"
    [Test]
    procedure Calls()
    var R, Holder, Other : Record "GSL Own"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Insert();
        end;
        Holder.FilterGroup(1); Holder.SetRange(Flag, true); Holder.FilterGroup(0);
        if Other.Count() <> 2 then Error('count');
    end;"#;

/// The outcomes in BC's order, where the test codeunits share one session.
fn in_one_session(keep: &str, call_in_first: &str) -> Vec<(Outcome, bool)> {
    let objects = (ONE_SESSION.replace("CALL_IN_FIRST", call_in_first))
        .replace("CALL", CALL)
        .replace("KEEP", keep);
    let opts = RunOptions {
        strict_order: true,
        ..Default::default()
    };
    outcomes_with(&objects, &opts)
}

#[test]
fn a_later_codeunit_of_the_session_runs_after_a_read_past_the_set() {
    for keep in ["", "K.Set(H.Cnt);"] {
        let o = in_one_session(keep, "");
        assert_eq!(o.len(), 2, "{o:?}");
        assert_eq!(o[0].0, Outcome::Pass, "{o:?}");
        assert_eq!(o[1], (Outcome::Pass, true), "{keep}: {o:?}");
    }
}

/// The next test of the codeunit that read past the set stays refused; the codeunit after it runs.
#[test]
fn a_read_past_the_set_counts_for_the_later_tests_of_its_codeunit_only() {
    let o = in_one_session("", CALL);
    assert_eq!(o.len(), 3, "{o:?}");
    assert_eq!(o[0].0, Outcome::Pass, "{o:?}");
    assert!(matches!(o[1].0, Outcome::NotRun(_)), "{o:?}");
    assert_eq!(o[2], (Outcome::Pass, true), "{o:?}");
}

/// The same rows and stored value without the read past the set: the call is served, flagged.
#[test]
fn a_later_codeunit_s_call_is_served_when_nothing_was_read_past_the_set() {
    let plain = OBJECTS.replace("H.CalcFields(Cnt); ", "");
    assert_ne!(plain, OBJECTS);
    let o = outcomes(&plain);
    assert_eq!(o.len(), 2, "{o:?}");
    assert_eq!(o[0].0, Outcome::Pass, "{o:?}");
    assert_eq!(o[1], (Outcome::Pass, true), "{o:?}");
}

/// Install code reads past the set, in the codeunit's own session: the read came with the rows that codeunit hands on.
const INSTALL_READS: &str = r#"
table 60000 "GSR Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Id) { } } }
table 60001 "GSR Host"
{
    fields { field(1; Id; Integer) { } field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("GSR Row"); } }
    keys { key(PK; Id) { } }
}
codeunit 60005 "GSI Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var R, Holder : Record "GSR Row"; H: Record "GSR Host"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Insert();
        end;
        Holder.FilterGroup(1); Holder.SetRange(Flag, true); Holder.FilterGroup(0);
        H.Id := 1; H.Insert();
        H.CalcFields(Cnt);
    end;
}
codeunit 60010 "GSI First"
{
    Subtype = Test;
    [Test]
    procedure Nothing()
    begin
    end;
}
codeunit 60011 "GSI Second"
{
    Subtype = Test;
    [Test]
    procedure Calls()
    var Holder, Other : Record "GSR Row";
    begin
        Holder.FilterGroup(1); Holder.SetRange(Flag, true); Holder.FilterGroup(0);
        if Other.Count() <> 2 then Error('count');
    end;
}
"#;

#[test]
fn a_read_of_install_code_in_the_codeunit_s_session_reaches_the_next_codeunit() {
    for trace in [false, true] {
        let opts = RunOptions {
            isolation: Some(TestIsolation::Disabled),
            trace,
            ..Default::default()
        };
        let o = outcomes_with(INSTALL_READS, &opts);
        assert_eq!(o.len(), 2, "{o:?}");
        assert_eq!(o[0].0, Outcome::Pass, "{o:?}");
        assert!(matches!(o[1].0, Outcome::NotRun(_)), "trace {trace}: {o:?}");
    }
}
