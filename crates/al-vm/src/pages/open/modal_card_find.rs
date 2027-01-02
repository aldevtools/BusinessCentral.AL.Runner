//! The first OnFindRecord call of a card or dialog run modally on a record that names no row (al-runner issue 6924).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// A card with OnFindRecord, run modally with a record that names no stored row (a blank one, with or without a filter),
    /// is asked `=` first, which finds nothing, and then `=><` (corpus pages/properties/DataCaptionExprOrder.al:171
    /// DCE_RunModal_TableProcedure_Rows `OnFindRecord(=) | OnFindRecord(=><)`, :195 _NoFilter_Rows, :224 _Empty). Page.Run asks
    /// `=><` alone (:262 DCE_PageRun_Rows). A card in lookup mode or a list keeps what it asked before.
    /// A StandardDialog or NavigatePage asks it by the route it was opened by, with or without a record (`handed`).
    pub(super) fn modal_page_asks_find_equals(&mut self, st: &St, handed: bool) -> Result<(), Signal> {
        let shape = {
            let s = st.borrow();
            s.modal && !s.lookup && s.host.is_none()
        };
        let dialog = self.dialog_asks_find_equals(st);
        if shape
            && (dialog.is_some() || handed)
            && !self.is_list(st)
            && self.declares(st, "onfindrecord")
            && self.stored_row(&self.page_rec(st))?.is_none()
        {
            match dialog {
                // A dialog an action opened asks `=><` alone, where a card with a handed record asks `=` first (runner PR
                // 10778, cells AN/AL/AV_*_Find*).
                Some(false) if handed => assume(Assumption::OpenNewDialogFirstRow),
                Some(false) => {}
                Some(true) => {
                    // RunModal asks it without a handed record too, where no card does (cells *_R_FindDlg).
                    if !handed {
                        assume(Assumption::OpenNewDialogFirstRow);
                    }
                    self.nav_find(st, "=")?;
                }
                None => {
                    self.nav_find(st, "=")?;
                }
            }
        }
        Ok(())
    }
}
