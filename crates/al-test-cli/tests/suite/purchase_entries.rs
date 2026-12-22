//! The purchase entries of `guarded-run-consistent-preview-purchase` (al-vm `consistent_marks/posting_entry.rs`,
//! `preview_args.rs`) reached with a stand-in of the Base Application: `fixtures/purchase-entry-standin.al` runs as a
//! dependency app with the Base Application's app id and publisher Microsoft, `fixtures/purchase-entry-partner.al` as a
//! partner app with the tests and a subscriber inside codeunit 90 "Purch.-Post". A neighbor app cannot carry this: the
//! runner drops a `--dep` package with a Microsoft per-build app id of another major than the run's (al-deps
//! `artifact.rs`, "per-build apps of another major") and loads the artifact's Base Application instead.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::{AppKind, AppSource};
use al_test_cli::report::Outcome;
use al_vm::Engine;

const BASE_APPLICATION: &str = "437dbf0e-84ff-417a-965d-ed2bb9650972";
const PARTNER: &str = "8d1a2b3c-0000-4000-8000-000000089702";

/// Runs the partner app's test codeunit `codeunit` over the stand-in, published by `publisher`, in a session of its own:
/// each test's outcome and the assumptions it passed through. The tests that bind the subscriber and are refused sit in
/// codeunits of their own, since a refused test leaves its subscriber bound for the next test of the session.
fn run(publisher: &str, codeunit: &str) -> Vec<(String, Outcome, Vec<Assumption>)> {
    let app = |id: &str, deps: Vec<String>, file: &str, src: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps,
        files: vec![(file.into(), src.into())],
    };
    let sources = vec![
        app(
            BASE_APPLICATION,
            Vec::new(),
            "standin.al",
            include_str!("../fixtures/purchase-entry-standin.al"),
        ),
        app(
            PARTNER,
            vec![BASE_APPLICATION.into()],
            "partner.al",
            include_str!("../fixtures/purchase-entry-partner.al"),
        ),
    ];
    let (ws, l) = al_sema::lower::compile_apps(
        sources,
        vec![AppKind::Dependency, AppKind::Workspace],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let mut program = (*l.program).clone();
    for a in program.apps.iter_mut().filter(|a| a.id == BASE_APPLICATION) {
        a.publisher = publisher.into();
    }
    let engine = Engine::new(std::sync::Arc::new(program), blocked);
    let oi = l.program.objects.iter().position(|o| o.name == codeunit).unwrap();
    let mut hits = Vec::new();
    let out = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Disabled,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    out.into_iter()
        .map(|(n, o)| {
            let marks = hits
                .iter()
                .filter(|(h, _)| *h == n)
                .flat_map(|(_, m)| m.clone())
                .collect();
            (n, o, marks)
        })
        .collect()
}

const CODEUNITS: [&str; 6] = [
    "Partner Purchase Tests",
    "Partner Purchase Reads Doc Tests",
    "Partner Purchase Reads Post Tests",
    "Partner Purchase Reads No Lift Tests",
    "Partner Purchase Header Doc Tests",
    "Partner Purchase Header Post Tests",
];

/// Every test of the partner app, each codeunit in a session of its own.
fn run_all(publisher: &str) -> Vec<(String, Outcome, Vec<Assumption>)> {
    CODEUNITS.iter().flat_map(|cu| run(publisher, cu)).collect()
}

/// The refusal of a guarded run that ends with `Consistent(false)` marks of `table` in a shape no probe measured.
fn unmeasured(table: &str) -> String {
    format!("A guarded Codeunit.Run ends while Consistent(false) marks table {table} in a shape no probe measured")
}

/// The deep cells of corpus PR 1709 from the stand-in entries pass, flagged; a partner subscriber that runs no record
/// method inside the run does not change that, and nor do the two exact sets of uses of the marking variable that the
/// Microsoft tests measure, and a partner subscriber that only reads a field of the run's record and takes a RecordRef of it.
/// A partner subscriber that runs a record method (also on the run's own argument) while a mark is held, Modify, Insert or
/// Get of the variable that marks another table or marks it again before its own mark, a release of GRV Y's mark by a third
/// variable or by the variable that marked it again, Evaluate, a record assignment or a write-back into the run's own argument,
/// `Modify` on the marking global after its `Consistent`, a lift by another variable, the Post shape with one or three
/// Commits or with a holder's marks before a Commit, a stream write while a mark is held and every set of uses of the
/// marking variable but the two exact ones are refused, as on main, each with the refusal of its own table (the Document
/// shapes mark GRV X, the Post shapes GRV W: a reason of inherited session state would name neither).
#[test]
fn purchase_entries_serve_the_deep_cells_of_microsoft_code_only() {
    let served = [
        "Standin_Doc_Order_DeepHolders",
        "Standin_Doc_Invoice_DeepHolders",
        "Standin_Post_DeepHoldersTwoCommitsThenFieldError",
        "Standin_Doc_Invoice_PartnerSubscriberNoRecord",
        "Standin_Doc_Invoice_LedgerUsesPreviewSet",
        "Standin_Post_LedgerUsesPostSet",
        "Standin_Doc_Invoice_OtherFieldAssign",
        "Standin_Post_OtherFieldAssign",
        "Standin_Doc_Invoice_PartnerSubscriberReadsFields",
        "Standin_Post_PartnerSubscriberReadsFields",
    ];
    let results = run_all("Microsoft");
    assert_eq!(results.len(), 58, "{results:?}");
    let mut wrong = Vec::new();
    for (name, outcome, marks) in &results {
        if served.contains(&name.as_str()) {
            if outcome != &Outcome::Pass || !marks.contains(&Assumption::GuardedRunConsistentPreviewPurchase) {
                wrong.push(format!("{name}: served expected, got {outcome:?} {marks:?}"));
            }
        } else {
            let table = if name.starts_with("Standin_Post_") {
                "GRV W"
            } else {
                "GRV X"
            };
            if !matches!(outcome, Outcome::NotRun(why) if why.starts_with(&unmeasured(table))) {
                wrong.push(format!("{name}: refusal expected, got {outcome:?}"));
            }
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// The same apps with the stand-in published by another publisher: its code is not Microsoft's, every deep cell is
/// refused. A refused test leaves the subscriber it bound bound, so a later test of its codeunit that binds it again fails
/// on that, after the refused test (ADR-083 decision 5: the failure keeps the reporter line); none passes.
#[test]
fn purchase_entries_refuse_the_deep_cells_of_another_publisher() {
    let results = run_all("YN Neighbors");
    assert_eq!(results.len(), 58, "{results:?}");
    for (name, outcome, marks) in &results {
        let refused = matches!(outcome, Outcome::NotRun(why) if why.contains("Consistent(false)"));
        let after_refused = matches!(outcome, Outcome::Fail(m)
            if m.starts_with("The binding of codeunit") && m.lines().last().is_some_and(|l| l.starts_with("ran after refused test ")))
            && marks.contains(&Assumption::RanAfterRefusedStep);
        assert!(refused || after_refused, "{name}: {outcome:?} {marks:?}");
    }
}
