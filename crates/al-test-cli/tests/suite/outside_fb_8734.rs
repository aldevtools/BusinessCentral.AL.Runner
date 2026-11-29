//! The probe of al-runner issue 8734 (pin pages/currpage/ListNewLineExtraCodeFactbox.al): extra code
//! around `CurrPage.SaveRecord()` and `CurrPage.Update(false)` on the new line the table field's OnValidate inserted, on a List
//! page with OnAfterGetRecord, OnAfterGetCurrRecord and a CardPart FactBox (`al-vm` pages/code_inserted_new_line.rs,
//! `Triggers::FactboxExtra`). The probe is read from its copy in the neighbor app.

use al_builtins::assumptions::Assumption::{HostSaveRecordRefreshesLinkedParts, TransactionTypeCarriesToNextTest};
use al_test_cli::report::Outcome;

/// The marks a cell may carry: the CardPart FactBox read again after the save runs through the kept entry
/// `host-save-record-refreshes-linked-parts` (`al-vm` pages/parts.rs), which this pin does not measure.
fn only_part_refresh(marks: &[al_builtins::assumptions::Assumption]) -> bool {
    marks.iter().all(|m| *m == HostSaveRecordRefreshesLinkedParts)
}

/// The marks a neighbor that runs may carry besides the part refresh: the transaction type an earlier refused test of its
/// codeunit left (kept entry `transaction-type-carries-to-next-test`), which this pin does not measure either.
fn only_part_refresh_or_carried_type(marks: &[al_builtins::assumptions::Assumption]) -> bool {
    marks
        .iter()
        .all(|m| *m == HostSaveRecordRefreshesLinkedParts || *m == TransactionTypeCarriesToNextTest)
}

/// The corpus probe, whole, as the neighbor app holds it (its first line says so).
const PROBE: &str = include_str!("../../../../tests/neighbors/8734-new-line-extra-code-factbox/src/Probe.al");

/// The neighbors just past the cells, each with BC's answer (3 runs of 3 on BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/8734-new-line-extra-code-factbox/src/Neighbors.al");

/// Every cell passes, flagged at most by the part refresh ([`only_part_refresh`]): the repro of 8734 on an empty group and with a row before, and the logging
/// page (the page's and the part's triggers, step by step) with the repro's code, only the save, a modify through another record
/// after the save and a field set before it, each on an empty group and with a row before; and after the save, a field of Rec
/// set, a row of another table inserted or one deleted, each on an empty group and with a row before; and the save without an
/// Update after it, alone, followed by a field of Rec set or by a row of another table inserted or modified, each on an empty
/// group and with a row before (the codeunit after the tests, :664-837).
#[test]
fn issue_8734_probe_cells() {
    let mut o = super::outside_fb_8712::outcomes(PROBE, "LT NK Tests");
    assert_eq!(o.len(), 10);
    let more = super::outside_fb_8712::outcomes(PROBE, "LT NK More Tests");
    assert_eq!(more.len(), 14);
    o.extend(more);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(only_part_refresh(marks), "{name}: {marks:?}");
    }
}

/// Code just past the cells keeps a refusal: the page's OnAfterGetRecord sets a field of Rec, the part's OnAfterGetRecord
/// writes another table, a modify of the row through another record before the save, a write of another table before the save,
/// a page without OnAfterGetCurrRecord, CurrPage.Update(true) or Update() without a save or Update(true) after it (only the
/// page without triggers measures Update(true) after the save, ListNewLineExtraCode.al:476), Previous() or Next() after the
/// landing, Previous(), Previous() then Next(), or Close() after a SetValue, Close() right after the landing,
/// OnAfterGetCurrRecord setting a field of the new line at New(), and OnAfterGetCurrRecord setting a filter on Rec in the
/// refresh, and after a save without an Update: a primary-key field of Rec set, Rec moved to another row, or a key field set
/// with a write of another table. The save without an Update after it, with a row before, Rec read again by its key after
/// it, and a row of another table modified after it run as the cells :701, :713 and :816 measure them, flagged at most by the part refresh and the carried transaction type
/// ([`only_part_refresh_or_carried_type`]).
#[test]
fn issue_8734_neighbors_are_refused() {
    let mut o = super::outside_fb_8712::outcomes(NEIGHBORS, "LT NG Tests");
    assert_eq!(o.len(), 15);
    // Each in its own codeunit, so that no earlier refused test hides its result.
    for cu in [
        "LT NG Prev Next Tests",
        "LT NG Close Tests",
        "LT NG Key Kept Tests",
        "LT NG Key Set Tests",
        "LT NG Key Moved Tests",
        "LT NG Key Other Tests",
        "LT NG Other Modified Tests",
    ] {
        let one = super::outside_fb_8712::outcomes(NEIGHBORS, cu);
        assert_eq!(one.len(), 1, "{cu}");
        o.extend(one);
    }
    let ran: Vec<_> = o
        .iter()
        .filter(|(name, r, marks)| match name.as_str() {
            "NewLine_SaveRecordWithoutUpdate_RowBefore_ShowsAndSavesTheRow"
            | "NewLine_RecFoundAgainAfterSaveRecordWithoutUpdate_KeepsTheRow"
            | "NewLine_AnotherTableModifiedAfterSaveRecordWithoutUpdate_ShowsAndSavesTheRow" => {
                !(*r == Outcome::Pass && only_part_refresh_or_carried_type(marks))
            }
            _ => !matches!(r, Outcome::NotRun(_)),
        })
        .map(|(name, r, _)| format!("{name}: {r:?}"))
        .collect();
    assert!(ran.is_empty(), "{ran:#?}");
}
