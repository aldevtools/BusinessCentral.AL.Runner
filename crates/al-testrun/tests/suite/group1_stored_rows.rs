//! A value read without the filter group 1 set of its table goes to the next test codeunit in a stored row: under
//! TestIsolation = Disabled the rows of a codeunit stay. The later codeunit's call that is refused without assumption
//! `group-one-filter-forms-other-variable` stays refused beside it (al-vm `group1_sessions/main_rows.rs`, issue 10646).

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
        H.CalcFields(Cnt); H.Kept := H.Cnt;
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
        if H.Kept <> 5 then Error('kept %1', H.Kept);
    end;
}
"#;

/// The two tests' outcomes under Disabled isolation, each with whether it carries an assumption mark.
fn outcomes(objects: &str) -> Vec<(Outcome, bool)> {
    let opts = RunOptions {
        isolation: Some(TestIsolation::Disabled),
        ..Default::default()
    };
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
        &opts,
    );
    (rt.results().iter())
        .map(|r| (r.outcome.clone(), !r.assumptions.is_empty()))
        .collect()
}

#[test]
fn a_later_codeunit_s_refused_call_stays_refused_beside_a_stored_value_read_past_the_set() {
    let o = outcomes(OBJECTS);
    assert_eq!(o.len(), 2, "{o:?}");
    assert_eq!(o[0].0, Outcome::Pass, "{o:?}");
    assert!(matches!(o[1].0, Outcome::NotRun(_)), "{o:?}");
}

/// The same rows with a stored value that no read past the set gave: the call is served, flagged.
#[test]
fn a_later_codeunit_s_call_is_served_when_nothing_was_read_past_the_set() {
    let plain = OBJECTS.replace("H.CalcFields(Cnt); H.Kept := H.Cnt;", "H.Kept := 5;");
    assert_ne!(plain, OBJECTS);
    let o = outcomes(&plain);
    assert_eq!(o.len(), 2, "{o:?}");
    assert_eq!(o[0].0, Outcome::Pass, "{o:?}");
    assert_eq!(o[1], (Outcome::Pass, true), "{o:?}");
}
