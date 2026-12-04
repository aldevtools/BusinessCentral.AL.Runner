//! The open of a ReportPreview page on BC 27 and 28 (al-vm pages/open/report_preview.rs, version fact
//! `al_version::report_preview_open_edit_raises`; assumption report-preview-openedit-layout-format-error, corpus PR 1538,
//! testpage/GetFieldByControlId.al:2648-2652): the measured OpenEdit raises the measured text with an unpinned code, through
//! the assumption; every other open of such a page opens as on main, and BC 29 opens every one as main. The AL is the
//! neighbor app's (tests/neighbors/fix-pin-contradictions), one copy.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SRC: &str = include_str!("../../../../tests/neighbors/fix-pin-contradictions/src/ReportPreviewOpen.al");

type Row = (String, Outcome, Vec<Assumption>);

/// The tests of the neighbor codeunit, run as Business Central `bc`, with the assumptions each ran through.
fn outcomes_on(bc: &str) -> Vec<Row> {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    al_testkit::outcomes_and_marks_on(SRC, "NB RP Tests", Some(target))
}

fn row<'a>(o: &'a [Row], name: &str) -> &'a Row {
    o.iter()
        .find(|(n, ..)| n == name)
        .unwrap_or_else(|| panic!("{name}: {o:#?}"))
}

const OTHER_OPENS: [&str; 8] = [
    "OpenView",
    "OpenNew",
    "OpenEdit_WithTrigger",
    "OpenEdit_NoSource",
    "OpenEdit_Extended",
    "OpenEdit_Subscribed",
    "Trap_PageRun",
    "Card_OpenEdit",
];

#[test]
fn bc27_and_28_raise_the_measured_open_and_keep_mains_result_for_the_others() {
    for bc in ["27.5", "28.5"] {
        let o = outcomes_on(bc);
        let pinned = row(&o, "Pinned_OpenEdit");
        assert_eq!(pinned.1, Outcome::Pass, "{bc}: {o:#?}");
        assert_eq!(
            pinned.2,
            [Assumption::ReportPreviewOpenEditLayoutFormatError],
            "{bc}: {o:#?}"
        );
        // The open raised: the code reader refuses, since the code is not measured.
        assert!(
            matches!(&row(&o, "Pinned_OpenEdit_ErrorCode").1, Outcome::NotRun(r) if r.contains("GetLastErrorCode")),
            "{bc}: {o:#?}"
        );
        for t in OTHER_OPENS {
            let r = row(&o, t);
            assert!(r.1 == Outcome::Pass && r.2.is_empty(), "{bc} {t}: {o:#?}");
        }
    }
}

#[test]
fn bc29_opens_every_report_preview_page() {
    let o = outcomes_on("29.0");
    assert!(o.iter().all(|(_, r, a)| *r == Outcome::Pass && a.is_empty()), "{o:#?}");
}
