//! The open of a ReportPreview page (al-vm pages/open/report_preview.rs, version fact `al_version::report_preview_open_raises`;
//! assumption report-preview-open-layout-format-error, open corpus PR 1913, testpage/ReportPreviewOpen.al): which tests of the
//! neighbor app (tests/neighbors/fix-pin-contradictions, one copy of the AL) run through the assumption on each major, and
//! which keep main's path without it.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SRC: &str = include_str!("../../../../tests/neighbors/fix-pin-contradictions/src/ReportPreviewOpen.al");

type Row = (String, Outcome, Vec<Assumption>);

/// The tests of a neighbor codeunit, run as Business Central `bc`, with the assumptions each ran through.
fn outcomes_on(bc: &str, codeunit: &str) -> Vec<Row> {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    // The corpus symbols the neighbor's `#if` reads (BC27PLUS, BC29PLUS), as the CLI sets them from the run's version.
    let major = al_version::BcVersion::parse(bc).unwrap().major;
    let defines: String = (27..=major)
        .step_by(2)
        .map(|m| format!("#define BC{m}PLUS\n"))
        .collect();
    al_testkit::outcomes_and_marks_on(&format!("{defines}{SRC}"), codeunit, Some(target))
}

fn row<'a>(o: &'a [Row], name: &str) -> &'a Row {
    o.iter()
        .find(|(n, ..)| n == name)
        .unwrap_or_else(|| panic!("{name}: {o:#?}"))
}

/// The tests that run through the assumption on BC 27 and 28: the raised opens and the request page answers.
const SERVED_27_28: [&str; 14] = [
    "Pinned_OpenEdit",
    "OpenView",
    "OpenNew",
    "OpenEdit_WithTrigger",
    "OpenEdit_NoSource",
    "OpenEdit_Extended",
    "OpenEdit_Subscribed",
    "Trap_PageRun",
    "HostCard_OpenEdit",
    "AfterRaise_Close",
    "AfterRaise_FieldRead",
    "RunModal_NoHandler",
    "RunModal_SameIdHandler",
    "RunModal_OtherIdHandler",
];

/// The tests whose shape is not measured: main's path, no assumption.
const MAINS: [&str; 9] = [
    "Card_OpenEdit",
    "Trap_PageRun_WithTrigger",
    "Trap_PageRun_WithRecord",
    "HostList_OpenEdit",
    "HostCardTrigger_OpenEdit",
    "RunModal_ModalPageHandler",
    "RunModal_WithRecord",
    "RunModal_PageVariable",
    "RunModal_TriggerPage",
];

fn outcomes(bc: &str) -> Vec<Row> {
    let mut o = outcomes_on(bc, "NB RP Tests");
    o.extend(outcomes_on(bc, "NB RP RunModal Tests"));
    o
}

#[test]
fn bc27_and_28_raise_every_measured_open_through_the_assumption() {
    for bc in ["27.5", "28.5"] {
        let o = outcomes(bc);
        for t in SERVED_27_28.iter().chain(&["RunModal_ReadingHandler"]) {
            let r = row(&o, t);
            assert_eq!(
                (&r.1, &r.2[..]),
                (&Outcome::Pass, &[Assumption::ReportPreviewOpenLayoutFormatError][..]),
                "{bc} {t}: {o:#?}"
            );
        }
        for t in MAINS {
            assert!(row(&o, t).2.is_empty(), "{bc} {t}: {o:#?}");
        }
    }
}

#[test]
fn bc29_opens_and_answers_runmodal_as_a_request_page() {
    let o = outcomes("29.0");
    for t in &SERVED_27_28[..11] {
        let r = row(&o, t);
        assert!(r.1 == Outcome::Pass && r.2.is_empty(), "{t}: {o:#?}");
    }
    for t in &SERVED_27_28[11..] {
        let r = row(&o, t);
        assert_eq!(
            (&r.1, &r.2[..]),
            (&Outcome::Pass, &[Assumption::ReportPreviewOpenLayoutFormatError][..]),
            "{t}: {o:#?}"
        );
    }
    for t in MAINS.iter().chain(&["RunModal_ReadingHandler"]) {
        assert!(row(&o, t).2.is_empty(), "{t}: {o:#?}");
    }
}
