//! The refresh of a list after an action or a control's OnValidate reads its rows again from the row it stands on
//! (`actions.rs` `read_list_again_from_row_in_view`); this module holds its entry and the reads around a full window.

use super::empty_after_action::SettledRow;
use super::validate_left_row::LeftSettle;
use super::*;
use crate::pages::state::ValidateStart;
use std::ops::ControlFlow;

impl Session {
    /// [`Self::read_list_again_from_row`]; `read_first` false leaves out the read of the row before the others (a refresh after a
    /// control's OnValidate, `refresh_after_validate_filter`).
    pub(super) fn read_list_again_from_row_as(
        &mut self,
        st: &St,
        rec: &Rec,
        key: &[Value],
        read_first: bool,
    ) -> Result<(), Signal> {
        // A collapsed or expanded tree with row triggers reads the rows it hides too, as when it opens (corpus writer Y28, branch
        // al-runtime-rs-staging-y28, corpus:"LT Y28 Collapsed Tree Tests"/Y28_ActionResetAndUpdate
        // `agr1;reset count=5;agr1;agr1;agr2;agr3;agr4;agr5;agr1;agr1;agcr1`, corpus:"LT Y28 Collapsed Tree Tests"/Y28_ActionCountOnRoot).
        if self.tree_expand_all_with_row_triggers(st)
            && self.read_tree_rows_whole(st, |this| {
                this.read_list_again_from_row_in_view(st, rec, key, read_first)
            })?
        {
            return Ok(());
        }
        self.read_list_again_from_row_in_view(st, rec, key, read_first)
    }

    /// After a forward read that filled a window, a refresh by an action that changed the list's view reads one row more: an action that widens the view of a list standing on its second row
    /// runs OnAfterGetRecord 25 times when 20 rows or more follow it and 24 times with 19 (corpus:"LT Y15 WV Tests"/Y15_WV_FromLast25
    /// Y15_WV_FromLast25 `A02 25:A02-A01`, corpus:"LT Y15 WV Tests"/Y15_WV_FromLast20 `A02 24:A02-A01`, corpus:"LT Y15 WV Tests"/Y15_WV_FromLast21, corpus:"LT Y15 WV Tests"/Y15_WV_FromLast40
    /// Y15_WV_FromLast40). Which row the extra read is for is not pinned (the first and the last read are): the runtime reads the last row of
    /// the window again (docs/probes-needed.md). Pinned for a page
    /// without OnFindRecord and OnAfterGetCurrRecord (`plain`); elsewhere the reads stay as they were.
    pub(super) fn read_start_after_full_window(&mut self, st: &St, read: usize, plain: bool) -> Result<(), Signal> {
        if plain && is_a_load(read) && self.view_changed_by_action(st) {
            self.populate_current(st)?;
        }
        Ok(())
    }

    /// A list whose filters no longer hold the row it stands on, when CurrPage.Update asked for the refresh: which row
    /// it settles on, and what a move reads then, is pinned only after an action (`read_list_again_from_row`,
    /// corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_Plain). Tests-SCM 137831
    /// BinContentsPage_CanSwitchLocationFilterWithoutRenamingRecord reaches it: Bin Contents (page 7374) filters to a
    /// location without rows in a control's OnValidate. On a page without the row triggers, the list settles on the
    /// next row of the view after the old key, else the one before it, as after an action (the file header of
    /// corpus:"LT RZ Update From Validate": the same row on the Worksheet and the List, with and without OnFindRecord
    /// and OnNextRecord; without the row triggers nothing else is seen). The pages with the row triggers go through
    /// `refresh_after_validate_filter`; there, or with a view left without rows, it stays refused.
    ///
    /// `Break`: the refresh is done. `Continue(Some(first))`: a left-row cell, so the caller sets the window at the
    /// settled row (`window_at_settled_row`) after its reads.
    pub(super) fn settle_list_off_its_row(
        &mut self,
        st: &St,
        rec: &Rec,
        by_update: bool,
        validate_start: Option<&ValidateStart>,
        without_curr: bool,
    ) -> Result<ControlFlow<(), Option<bool>>, Signal> {
        let mut left_row_window_first = None;
        if by_update && self.is_list(st) && !st.borrow().dirty {
            let refused = || {
                unsupported(
                    "CurrPage.Update on a list whose filters left the row it stands on, outside an action (which row it shows then is not pinned)",
                )
            };
            let settled = match self.settled_row(rec)? {
                SettledRow::InView => None,
                SettledRow::Moved(fields) => {
                    match self.settles_left_row(st, validate_start, without_curr, rec, &fields)? {
                        Some(settle) => Some((fields, settle)),
                        None => return refused(),
                    }
                }
                SettledRow::NoRow => {
                    if self.refresh_left_row_empty(st, validate_start, without_curr, rec)? {
                        return Ok(ControlFlow::Break(()));
                    }
                    return refused();
                }
            };
            if let Some((fields, settle)) = settled {
                rec.borrow_mut().fields = fields;
                if let LeftSettle::Cell { first } = settle {
                    left_row_window_first = Some(first);
                }
            } else {
                left_row_window_first = self.kept_row_window(st, validate_start, without_curr, rec)?;
            }
        }
        Ok(ControlFlow::Continue(left_row_window_first))
    }
}
