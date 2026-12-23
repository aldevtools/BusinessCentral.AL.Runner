//! `Record.ModifyAll` with several field and value pairs (runtime 30.0, al-runner issue 10437). No CI leg and no corpus leg
//! runs BC 30, and the neighbor job runs BC 29, so the shapes are pinned here: `modify_all_pairs.al`.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};

const APP: &str = include_str!("modify_all_pairs.al");

/// Each test's outcome and assumption ids on BC `bc`.
fn run(src: &str, bc: &str) -> Vec<(String, Outcome, Vec<&'static str>)> {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), src.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        Some(&target),
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    );
    rt.results()
        .iter()
        .map(|r| {
            let ids = r.assumptions.iter().map(|a| a.info().id).collect();
            (r.test.clone(), r.outcome.clone(), ids)
        })
        .collect()
}

#[test]
fn issue_10437_several_pairs_run_through_the_assumption() {
    let results = run(APP, "30.0");
    let of = |test: &str| {
        results
            .iter()
            .find(|r| r.0 == test)
            .unwrap_or_else(|| panic!("no {test} in {results:?}"))
    };
    for test in [
        "TwoPairsTrigger",
        "TwoPairsFalseAndNone",
        "ThreePairsFiltered",
        "FivePairs",
        "Subscribers",
        "ServedTemporary",
        "ServedHeldWithSubscriber",
        "ServedHeldWithTrigger",
        "ServedMarkedOnly",
        "ServedNoRow",
    ] {
        let (_, outcome, ids) = of(test);
        assert_eq!(outcome, &Outcome::Pass, "{test}");
        assert!(ids.contains(&"modifyall-several-pairs"), "{test}: {ids:?}");
    }
    let (_, outcome, ids) = of("OnePairRunTriggerVariable");
    assert_eq!((outcome, ids.len()), (&Outcome::Pass, 0));
    for (test, reason) in [
        ("RefuseValueTooLong", "a value its field cannot take"),
        ("RefusePrimaryKey", "a primary key field"),
        ("RefuseSystemId", "of a normal table"),
        ("RefuseAudit", "an audit field"),
        ("RefuseBoolean", "of a normal table"),
        ("RefuseFlowField", "of a normal table"),
        ("RefuseRecordRef", "builtin RecordRef.ModifyAll#1 is not implemented"),
    ] {
        let (_, outcome, _) = of(test);
        assert!(
            matches!(outcome, Outcome::NotRun(why) if why.contains(reason)),
            "{test}: {outcome:?}"
        );
    }
}

/// A codeunit that calls `ModifyAll` with `args`.
fn calling(args: &str) -> String {
    format!(
        r#"table 50490 "MAP Sema Row"
{{
    fields
    {{
        field(1; "No."; Integer) {{ }}
        field(2; A; Integer) {{ }}
        field(3; B; Integer) {{ }}
    }}
}}
codeunit 50491 "MAP Sema Tests"
{{
    Subtype = Test;

    [Test]
    procedure Call()
    var
        Row: Record "MAP Sema Row";
        V: Integer;
    begin
        Row.ModifyAll({args});
    end;
}}
"#
    )
}

#[test]
fn issue_10437_before_bc_30_several_pairs_do_not_run() {
    let results = run(&calling("A, 1, B, 2"), "29.0");
    assert!(results.iter().all(|r| r.1 != Outcome::Pass), "{results:?}");
}

/// The repro's shape (al-runner issue 10437): without triggers or events the rows that hold the values are written.
#[test]
fn issue_10437_rows_that_hold_the_values_are_written_without_triggers() {
    let call = calling("A, 0, B, 0").replace(
        "begin\n        Row.ModifyAll",
        "begin\n        Row.Insert();\n        Row.ModifyAll",
    );
    let results = run(&call, "30.0");
    assert_eq!(results[0].1, Outcome::Pass, "{results:?}");
}

/// A dependency app has the overloads of the runtime its manifest declares, and of the newest runtime of the BC major
/// without one (Microsoft's Test Runner source archive declares none and calls the runtime 30.0 `ModifyAll`).
#[test]
fn issue_10437_a_dependency_app_has_the_overloads_of_its_own_runtime() {
    let dep = calling("A, 1, B, 2")
        .replace("    Subtype = Test;\n\n    [Test]\n", "")
        .replace("Row.ModifyAll", "Row.Insert();\n        Row.ModifyAll");
    let test = r#"codeunit 50492 "MAP Caller"
{
    Subtype = Test;

    [Test]
    procedure Call()
    var
        Dep: Codeunit "MAP Sema Tests";
    begin
        Dep.Call();
    end;
}
"#;
    let outcome_of = |declared: Option<(u32, u32)>| {
        let app = |id: &str, deps: Vec<String>, src: &str| AppSource {
            id: id.into(),
            name: id.into(),
            dependencies: deps,
            files: vec![(format!("{id}.al"), src.into())],
        };
        let manifest = |runtime| Manifest {
            runtime,
            ..Default::default()
        };
        // The tested app declares 18.0, so the target's runtime hides the overloads newer than that.
        let mut target = al_version::Target::for_bc(al_version::BcVersion::parse("30.0").unwrap());
        target.runtime = al_version::Runtime::parse("18.0").unwrap();
        let rt = CorpusRuntime::run_suites_with(
            vec![app("dep", vec![], &dep), app("a", vec!["dep".into()], test)],
            vec![al_sema::AppKind::Dependency, al_sema::AppKind::Workspace],
            &[manifest(declared), manifest(Some((18, 0)))],
            &Default::default(),
            Some(&target),
            Default::default(),
            &[SuiteRun::everything()],
            &RunOptions::default(),
        );
        rt.results()[0].outcome.clone()
    };
    assert_eq!(outcome_of(None), Outcome::Pass);
    assert_eq!(outcome_of(Some((30, 0))), Outcome::Pass);
    assert_ne!(outcome_of(Some((18, 0))), Outcome::Pass);
}

/// Extended tables, unique keys, array elements and dates before 1753: the cells of corpus PR 2498.
#[test]
fn issue_10437_the_extended_table_cells() {
    let results = run(include_str!("modify_all_pairs_ext.al"), "30.0");
    assert_eq!(results.len(), 13, "{results:?}");
    for (test, outcome, _) in &results {
        // BC raises nothing there; what decides it is not measured, so the runner does not run it.
        if test == "D2_OldDateTimeInSecondPairWithNoMatchingRow" {
            assert!(matches!(outcome, Outcome::NotRun(_)), "{outcome:?}");
        } else {
            assert_eq!(outcome, &Outcome::Pass, "{test}");
        }
    }
}

/// A field named through another variable does not compile (AL0166), one pair or several; another element of the
/// receiver's array does.
#[test]
fn issue_10437_a_field_of_another_variable_does_not_compile() {
    let call = |args: &str| {
        calling(args)
            .replace("        V: Integer;\n", "        V: Integer;\n        Other: Record \"MAP Sema Row\";\n")
    };
    for args in ["Other.A, 1", "Other.A, 1, B, 2", "A, 1, Other.B, 2"] {
        assert_ne!(run(&call(args), "30.0")[0].1, Outcome::Pass, "{args}");
    }
    assert_ne!(run(&call("Other.A, 1"), "29.0")[0].1, Outcome::Pass);
    assert_eq!(run(&call("Row.A, 1"), "29.0")[0].1, Outcome::Pass);
}

/// Over no row, the error of a value the column cannot hold is measured only for a table without code.
#[test]
fn issue_10437_an_old_date_over_no_row() {
    let src = calling("A, 1, D, 17520101D").replace("field(3; B; Integer) { }", "field(3; D; Date) { }");
    let outcome = &run(&src, "30.0")[0].1;
    assert!(
        matches!(outcome, Outcome::Fail(f) if format!("{f:?}").contains("Cannot write the value")),
        "{outcome:?}"
    );
}
