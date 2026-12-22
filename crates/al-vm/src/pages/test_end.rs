//! A TestPage local to the test method that is still open when the test method returns closes then, as `Close()` closes
//! it: OnQueryClosePage with the action OK, then OnClosePage; an unsaved SetValue is saved first; a Confirm in the trigger
//! goes to the test's ConfirmHandler; a veto (the trigger answers false) leaves the test passing. OpenEdit and OpenView are
//! measured for a page with OnQueryClosePage; a global TestPage is not closed (corpus:"LT Y47 QC Left Open"/Y47_T01_LeftOpen_Enabled_NoHandler, corpus:"LT Y47 QC Left Open"/Y47_T02_Read, corpus:"LT Y47 QC Left Open"/Y47_T03_LeftOpen_NotEnabled_ConfirmYes, corpus:"LT Y47 QC Left Open"/Y47_T04_Read, corpus:"LT Y47 QC Left Open"/Y47_T05_LeftOpen_NotEnabled_ConfirmNo, corpus:"LT Y47 QC Left Open"/Y47_T06_Read, corpus:"LT Y47 QC Left Open"/Y47_T07_LeftOpen_Edited_NoHandler, corpus:"LT Y47 QC Left Open"/Y47_T08_Read, corpus:"LT Y47 QC Left Open"/Y47_T09_LeftOpen_OpenView_NoHandler, corpus:"LT Y47 QC Left Open"/Y47_T10_Read, corpus:"LT Y47 QC Left Open"/Y47_T11_GlobalVariable_LeftOpen, corpus:"LT Y47 QC Left Open"/Y47_T12_GlobalVariable_NextTest, corpus:"LT Y47 QC Left Open"/TryReadGlobal, corpus:"LT Y47 QC Left Open"/TryCloseGlobal, corpus:"LT Y47 QC Left Open"/Y47_T13_ExplicitClose_NotEnabled_ConfirmYes;
//! al-runner issue 6587). Two or more close in reverse order of their declaration, whatever order they were opened in
//! (corpus:"LT Y86 Close Order"). What the page's code reaches through its part afterwards: `held_page_part.rs`
//! (`closes_like_test_close`, `mark_closed_at_test_end`; corpus-pr1983:"PGA HA Held Across Tests"/F02 to F12).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Closes the open TestPages among the declared locals of `frame`, the frame of `routine` that just returned with
    /// `outcome`, when it is the outermost frame of a `[Test]` method that passed so far.
    pub(crate) fn close_test_pages_at_test_end(
        &mut self,
        frame: &crate::Frame,
        routine: &al_ir::Routine,
        outcome: Result<(), Signal>,
    ) -> Result<(), Signal> {
        if outcome.is_err()
            // Under a test runner codeunit (ADR-066) its frames stay below the test method's.
            || self.frames.len() != self.test_frame_base()
            || !routine.attributes.iter().any(|a| a.name.eq_ignore_ascii_case("Test"))
        {
            return outcome;
        }
        let mut pages: Vec<St> = Vec::new();
        for v in frame.locals.iter().take(routine.locals.len()) {
            if let Value::TestPage(st) = v
                && let st = st_of(st)
                && st.borrow().open
                // A page whose save failed at Close() is left alone (pages/close_save_failed.rs).
                && !st.borrow().close.save_failed()
                && !pages.iter().any(|p| Rc::ptr_eq(p, st))
                && self.closes_at_test_end(st)?
            {
                // One whose `TestPage.Close()` raised does not close again (`CloseOutcome::failed`).
                if st.borrow().close.failed() {
                    assume(Assumption::HeldHostClosedAtTestEnd);
                } else {
                    pages.push(st.clone());
                }
            }
        }
        pages.reverse();
        for st in pages {
            let like = self.closes_like_test_close(&st);
            st.borrow_mut().close.at_test_end(like);
            let closed = self.page_close(&st);
            st.borrow_mut().close.at_test_end(false);
            self.mark_closed_at_test_end(&st, like);
            match closed {
                Ok(_) => {}
                // An error of OnQueryClosePage (a Confirm with no ConfirmHandler, an AL Error with no MessageHandler) stops the
                // close and the test passes; OnClosePage does not run (corpus CI of branch al-runtime-rs-staging-y65,
                // testpage/lifecycle/Y65ClosePageTypes.al:853 Y65_Open07, :907 Y65_Open10, :977 Y65_Open12,
                // :996 Y65_Open13 and their _Read tests `open card;qc card OK;`; al-runner issue 6673). Not on the pinned corpus
                // yet: assumption test-page-close-query-close-unhandled.
                Err(Signal::Error(_)) if st.borrow().close.error() => {}
                // Every other error of the close is swallowed too, and nothing after it runs: OnClosePage, a subscriber of
                // OnQueryClosePageEvent or OnClosePageEvent, OnInsertRecord, OnModifyRecord, the table's OnInsert and OnModify
                // (corpus-pr2432:"R2 H3 Errors", Card, Document and List alike; "HR Held Host" S4 `Ev*Err*`).
                Err(Signal::Error(_)) if like => assume(Assumption::HeldHostClosedAtTestEnd),
                Err(Signal::Error(_)) => {
                    return Err(Signal::Unsupported(
                        "an error while an open TestPage closes at the end of the test (not pinned)".into(),
                    ));
                }
                Err(e) => return Err(e),
            }
        }
        outcome
    }

    /// Whether an open TestPage closes at the end of the test. A page that declares a close trigger and was opened with
    /// OpenEdit or OpenView does (corpus:"LT Y47 QC Left Open"). A Card does too, with or without OnQueryClosePage, opened with
    /// OpenEdit or OpenNew (on a new key, or then moved to a stored row with GoToRecord): the value set on it is saved as
    /// `Close()` saves it, and OnQueryClosePage runs with CloseAction OK after the value is set (corpus
    /// corpus:"LT SC Tests"/Y7345_Write1_EditValid_NoQuery, corpus:"LT SC Tests"/Y7345_Write2_EditValid_Query _Write2_EditValid_Query, corpus:"LT SC Tests"/Y7345_Write6_OpenNewNewKey_NoQuery
    /// _Write6_OpenNewNewKey_NoQuery, corpus:"LT SC Tests"/Y7345_Write7_OpenNewNewKey_Query _Write7, corpus:"LT SC Tests"/Y7345_Write8_OpenNewGoToExisting_NoQuery _Write8_OpenNewGoToExisting_NoQuery, corpus:"LT SC Tests"/Y7345_Write9_OpenNewGoToExisting_Query _Write9, read by corpus:"LT SC Tests"/Y7345_Read2_RowsAfterAllCards
    /// Y7345_Read2_RowsAfterAllCards; al-runner issue 7345). A Card whose last SetValue failed in OnValidate does not close:
    /// nothing is saved, a valid value set before the failed one neither, and OnQueryClosePage does not run (corpus:"LT SC Tests"/Y7345_Write3_EditInvalid_NoQuery
    /// _Write3_EditInvalid_NoQuery, corpus:"LT SC Tests"/Y7345_Write4_EditInvalid_Query _Write4, corpus:"LT SC Tests"/Y7345_Write5_EditValidThenInvalid_Query _Write5_EditValidThenInvalid_Query, corpus:"LT SC Tests"/Y7345_Write11_OpenNewNewKeyInvalid_NoQuery _Write11, corpus:"LT SC Tests"/Y7345_Write12_OpenNewNewKeyInvalid_Query _Write12).
    ///
    /// Every other page the test left open closes too, in any mode and with any triggers (`closes_like_test_close`,
    /// assumption `held-host-closed-at-test-end`), unless a failure marks it (`closes_unmarked`): that page stays as it was.
    fn closes_at_test_end(&mut self, st: &St) -> Result<bool, Signal> {
        let top_card = self.is_card(st) && st.borrow().host.is_none();
        if top_card && !st.borrow().errors.is_empty() {
            return Ok(false);
        }
        // Main's two rules first: what they close is pinned, so the held-host assumption is not asked for it.
        if st.borrow().mode != crate::pages::PageMode::New
            && ["onqueryclosepage", "onclosepage"].iter().any(|t| self.declares(st, t))
        {
            return Ok(true);
        }
        let measured = {
            let s = st.borrow();
            // A Card whose save at the first call on a part without a link failed with a TestField error, left open, does
            // not close: the test passes (corpus PR 2213 NewHostTypedPartCallShapes.al Fail_Card_TestField_Open;
            // assumption unlinked-part-call-save-failure-swallowed, `part_save_swallowed.rs`).
            top_card
                && s.cursor == Cursor::Row
                && !s.draft
                && !s.save_failed
                && !s.refused
                && s.part_save_swallowed
                    .as_ref()
                    .is_none_or(|p| p.kind != SwallowedSave::TestField)
        };
        if measured
            && self.has_source(st)
            && !flag_denied(&self.engine(), st.borrow().object as usize, "ModifyAllowed")?
            && self.row_is_stored(st)?
        {
            return Ok(true);
        }
        let held = self.closes_like_test_close(st) && self.closes_unmarked(st)?;
        // A close nothing can see assumes nothing; its part read later asks on its own (`closed_page_part`).
        if held && self.close_observable(st) {
            assume(Assumption::HeldHostClosedAtTestEnd);
        }
        Ok(held)
    }

    /// Whether no state the cells do not hold marks the page `st`, which neither pinned rule above closes: no refused entry,
    /// no refused or failed save, no started line outside a new page, and a changed row is a new one, or still
    /// stored, and may be modified. Main left a page in such a state open.
    fn closes_unmarked(&mut self, st: &St) -> Result<bool, Signal> {
        let (unmarked, dirty, is_new) = {
            let s = st.borrow();
            let is_new = s.mode == crate::pages::PageMode::New;
            // A new page stands on its started line: with nothing typed the close inserts nothing, with a key typed it
            // inserts the row (corpus-pr2432:"R2 H3 Errors" `key_ErrInsert`, `key_ErrTabInsert`).
            let draft = s.draft && !is_new;
            let failed = !s.errors.is_empty() || s.save_failed || s.refused;
            (!failed && !draft, s.dirty, is_new)
        };
        Ok(unmarked
            && (!dirty
                || ((is_new || self.row_is_stored(st)?)
                    && !flag_denied(&self.engine(), st.borrow().object as usize, "ModifyAllowed")?)))
    }

    /// Whether the row the page's `Rec` holds is stored (a Get on a copy of it).
    fn row_is_stored(&mut self, st: &St) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        let mut key = self.row_key(&probe)?;
        self.ret_used = true;
        Ok(matches!(
            self.record_op(al_builtins::record_op::RecordOp::Get, &probe, &mut key)?,
            Value::Boolean(true)
        ))
    }
}
