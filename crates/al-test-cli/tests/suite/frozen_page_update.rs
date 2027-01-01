//! A frozen page after `CurrPage.Update` (assumption `page-keeps-row-of-control-trigger`, al-vm
//! `pages/control_trigger_row/frozen_page.rs`), and the shapes beside the measured ones, which keep main's answer.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SOURCE: &str = include_str!("frozen_page_update.al");

/// The cells of corpus PR 3253, codeunit "LT FZS Tests": the name of the test, and the text BC ends it with. M is page G with a
/// procedure that sets an order on another record: the start of cell G_cA_U_N.
const MEASURED: [(&str, &str); 6] = [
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
    (
        "M_cA_U_N",
        "u tm2 v2d / gr2 gr3 gr4 gr2 gr1 N 2d / Y 3n3 | 1n1 2d 3n3 4n4",
    ),
];

/// Pages that do not freeze (`freeze_measured`); the texts are what main answers. D, E and F: rows in an order no cell has, a
/// database table in another key, ascending and descending, and a temporary one in the primary key descending. L, a List
/// without OnAfterGetRecord, and D_Z, a database List: the cells of corpus PR 3253 are not served, because the test can turn
/// the order of such a page before or after its Update, which no cell has or the page does not build. K: a procedure of the
/// page can set an order on Rec. X: the page can call CurrPage.SaveRecord and has an extension.
///
/// I_cD_S_N is a known difference: BC ends cell I_cD_S_N of corpus PR 3253 with
/// `u ir2 ti2 v2c / N 2c / | 1n1 2c 3n3 4n4`. A page that calls CurrPage.SaveRecord and has OnInsertRecord does not freeze yet.
const KEEPS_MAIN: [(&str, &str); 9] = [
    ("D_U_N", "u gr2 / N 2n2 / qc | 1n1 2n2 3c 4n4"),
    ("E_U_N", "u gr3 / N 3n3 / qc | 1n1 2c 3n3 4n4"),
    ("F_U_N", "u gr2 / N 2n2 / qc | 1n1 2n2 3c 4n4"),
    ("L_cA_U_OK", "u v3d / qc3 cl3 | 1n1 2c 3n3 4n4"),
    ("L_cA_U_NEW", "u v3d / 0 / N 0 / qc0 cl0 | 1n1 2c 3n3 4n4"),
    (
        "D_Z_U_N",
        "/ gr4 gr3 gr2 gr1 gr4 4n4 / u v4d gr4 / N 4n4 / qc4 cl4 | 1n1 2c 3n3 4n4",
    ),
    ("I_cD_S_N", "u v3n3 / Y 4n4 / qc4 cl4 | 1n1 2c 4n4"),
    ("K_cA_U_N", "u v3d gr3 / N 3n3 / N 3n3 | 1n1 2c 3n3 4n4"),
    ("X_cA_U_N", "u v3d gr3 / N 3n3 / N 3n3 | 1n1 2c 3n3 4n4"),
];

/// Steps that main refuses and no cell has. H: only an extension has OnAfterGetRecord, and the action deleted the row. KG: the
/// test sets another key after a drill-down that changed the row, with and without CurrPage.SaveRecord.
const REFUSED: [(&str, &str); 3] = [
    ("H_DU_GO", "after its action deleted the row it stood on"),
    (
        "G_cA_S_KG",
        "a drill-down that changed the row without storing it on a list",
    ),
    (
        "G_cA_KG",
        "a drill-down that changed the row without storing it on a list",
    ),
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
    let mut wrong = Vec::new();
    for (cells, flagged) in [(&MEASURED[..], true), (&KEEPS_MAIN[..], false)] {
        for (name, expected) in cells {
            let (outcome, held) = of(name);
            let answers = matches!(outcome, Outcome::Fail(text) if text.starts_with(&format!("OBS<{expected}>")));
            if !answers || held != flagged {
                wrong.push(format!("{name}: {outcome:?}, flagged {held}"));
            }
        }
    }
    for (name, reason) in REFUSED {
        let outcome = of(name).0;
        if !matches!(outcome, Outcome::NotRun(_)) || !format!("{outcome:?}").contains(reason) {
            wrong.push(format!("{name}: {outcome:?}"));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
