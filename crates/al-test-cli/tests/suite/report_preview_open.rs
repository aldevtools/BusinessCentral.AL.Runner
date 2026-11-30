//! The open of a ReportPreview page on BC 27 and 28 (al-vm pages/open/report_preview.rs, gate
//! `ReportPreviewTestPageOpensFrom29`; corpus testpage/GetFieldByControlId.al:2648-2652): the measured OpenEdit raises the
//! pinned text with an unpinned code, every other open of such a page refuses, and BC 29 opens every one as main. The AL is the
//! neighbor app's (tests/neighbors/fix-pin-contradictions), one copy.

use al_test_cli::report::Outcome;

const SRC: &str = include_str!("../../../../tests/neighbors/fix-pin-contradictions/src/ReportPreviewOpen.al");

/// The tests of the neighbor codeunit, run as Business Central `bc`.
fn outcomes_on(bc: &str) -> Vec<(String, Outcome)> {
    let l = al_testkit::compile_apps(vec![al_testkit::app(SRC)]);
    let target = Some(al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap()));
    let engine = al_vm::Engine::with_config(l.program.clone(), al_testkit::blocked(&l), target, Default::default());
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "NB RP Tests")
        .expect("the codeunit");
    al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut Vec::new(),
        None,
        al_testrun::host::RunClock::begin(),
    )
}

fn outcome<'a>(o: &'a [(String, Outcome)], name: &str) -> &'a Outcome {
    &o.iter()
        .find(|(n, _)| n == name)
        .unwrap_or_else(|| panic!("{name}: {o:#?}"))
        .1
}

const OTHER_OPENS: [&str; 7] = [
    "OpenView",
    "OpenNew",
    "OpenEdit_WithTrigger",
    "OpenEdit_NoSource",
    "OpenEdit_Extended",
    "OpenEdit_Subscribed",
    "Trap_PageRun",
];

#[test]
fn bc27_and_28_raise_the_measured_open_and_refuse_the_others() {
    for bc in ["27.5", "28.5"] {
        let o = outcomes_on(bc);
        assert_eq!(*outcome(&o, "Pinned_OpenEdit"), Outcome::Pass, "{bc}: {o:#?}");
        assert_eq!(*outcome(&o, "Card_OpenEdit"), Outcome::Pass, "{bc}: {o:#?}");
        // The open raised: the code reader refuses, since the code is not measured.
        assert!(
            matches!(outcome(&o, "Pinned_OpenEdit_ErrorCode"), Outcome::NotRun(r) if r.contains("GetLastErrorCode")),
            "{bc}: {o:#?}"
        );
        for t in OTHER_OPENS {
            assert!(
                matches!(outcome(&o, t), Outcome::NotRun(r) if r.contains("ReportPreview page where its TestPage OpenEdit raises")),
                "{bc} {t}: {o:#?}"
            );
        }
    }
}

#[test]
fn bc29_opens_every_report_preview_page() {
    let o = outcomes_on("29.0");
    assert!(o.iter().all(|(_, r)| *r == Outcome::Pass), "{o:#?}");
}
