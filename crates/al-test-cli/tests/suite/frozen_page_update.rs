//! A frozen page after `CurrPage.Update` (assumption `page-keeps-row-of-control-trigger`, al-vm
//! `pages/control_trigger_row/frozen_page.rs`), and the shapes beside the measured ones, which keep main's answer.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SOURCE: &str = include_str!("frozen_page_update.al");

/// The cells of corpus PR 3253, codeunit "LT FZS Tests": the name of the test, and the text BC ends it with.
const MEASURED: [(&str, &str); 8] = [
    (
        "G_cA_U_N",
        "u tm2 v2d / gr2 gr3 gr4 gr2 gr1 N 2d / Y 3n3 / gr3 qc3 cl3 | 1n1 2d 3n3 4n4",
    ),
    (
        "G_cA_U_GO",
        "u tm2 v2d / gr2 gr3 gr4 gr2 gr1 gr2 gr2 go2d gr2 gr2 gr3 gr4 gr2 gr1 2d / Y 3n3 / gr3 qc3 cl3 | 1n1 2d 3n3 4n4",
    ),
    (
        "G_cA_U_SX",
        "u tm2 v2d / gr3 gr4 gr3 3n3 / N 3n3 / Y 4n4 / gr4 qc4 cl4 | 1n1 2d 3n3 4n4",
    ),
    (
        "A_cA_U_KE",
        "u tm2 v2d / gr2 gr3 gr4 gr1 gr2 N 2d / gr3 Y 3n3 / qc3 cl3 | 1n1 2d 3n3 4n4",
    ),
    (
        "A_cA_U_SF",
        "u tm2 v2d / gr2 2d / N 2d / gr3 Y 3n3 / N 3n3 / N 3n3 / qc3 cl3 | 1n1 2d 3n3 4n4",
    ),
    ("I_cD_S_N", "u ir2 ti2 v2c / N 2c / | 1n1 2c 3n3 4n4"),
    ("L_cA_U_OK", "u tm2 v2d / qc2 cl2 | 1n1 2d 3n3 4n4"),
    ("L_cA_U_NEW", "u tm2 v2d / 2d / N 2d / qc2 cl2 | 1n1 2d 3n3 4n4"),
];

/// Rows in an order no cell has: a database table in another key, ascending and descending, and a temporary one in the
/// primary key descending. The texts are what main answers.
const UNMEASURED_ORDER: [(&str, &str); 3] = [
    ("D_U_N", "u gr2 / N 2n2 / qc | 1n1 2n2 3c 4n4"),
    ("E_U_N", "u gr3 / N 3n3 / qc | 1n1 2c 3n3 4n4"),
    ("F_U_N", "u gr2 / N 2n2 / qc | 1n1 2n2 3c 4n4"),
];

#[test]
fn an_update_on_a_frozen_page_reads_as_measured_and_keeps_mains_answer_beside() {
    let out = al_testkit::outcomes_and_marks_in(SOURCE, "FU Tests");
    let of = |name: &str| {
        let (_, outcome, marks) = out
            .iter()
            .find(|(test, ..)| test.ends_with(name))
            .unwrap_or_else(|| panic!("{name}: {out:?}"));
        (outcome, marks.contains(&Assumption::PageKeepsRowOfControlTrigger))
    };
    for (cells, flagged) in [(&MEASURED[..], true), (&UNMEASURED_ORDER[..], false)] {
        for (name, expected) in cells {
            let (outcome, held) = of(name);
            let Outcome::Fail(text) = outcome else {
                panic!("{name}: {outcome:?}")
            };
            assert!(text.starts_with(&format!("OBS<{expected}>")), "{name}: {text}");
            assert_eq!(held, flagged, "{name}");
        }
    }
    // Ascending turns a database list before its Update: BC reads in the turned order, which is not built, so the page
    // answers as main does (corpus PR 3253, codeunit "LT FZU Tests", D_Z_U_N). The refused move before it keeps the id.
    let (outcome, held) = of("D_Z_U_N");
    let text = format!("{outcome:?}");
    assert!(
        text.contains("OBS</ gr4 gr3 gr2 gr1 gr4 4n4 / u v4d gr4 / N 4n4 / qc4 cl4 | 1n1 2c 3n3 4n4>"),
        "{text}"
    );
    assert!(held);
    // Only an extension has OnAfterGetRecord: no cell has an action after the row is gone, so main's refusal stays.
    let (outcome, _) = of("H_DU_GO");
    let text = format!("{outcome:?}");
    assert!(text.contains("after its action deleted the row it stood on"), "{text}");
}
