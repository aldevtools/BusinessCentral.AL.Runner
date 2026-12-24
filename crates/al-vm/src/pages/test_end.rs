//! A TestPage local to the test method that is still open when the test method returns closes then, as `Close()` closes
//! it: OnQueryClosePage with the action OK, then OnClosePage; an unsaved SetValue is saved first; a Confirm in the trigger
//! goes to the test's ConfirmHandler; a veto (the trigger answers false) leaves the test passing. OpenEdit and OpenView are
//! measured for a page with OnQueryClosePage; a global TestPage is not closed (corpus:"LT Y47 QC Left Open"/Y47_T01_LeftOpen_Enabled_NoHandler, corpus:"LT Y47 QC Left Open"/Y47_T02_Read, corpus:"LT Y47 QC Left Open"/Y47_T03_LeftOpen_NotEnabled_ConfirmYes, corpus:"LT Y47 QC Left Open"/Y47_T04_Read, corpus:"LT Y47 QC Left Open"/Y47_T05_LeftOpen_NotEnabled_ConfirmNo, corpus:"LT Y47 QC Left Open"/Y47_T06_Read, corpus:"LT Y47 QC Left Open"/Y47_T07_LeftOpen_Edited_NoHandler, corpus:"LT Y47 QC Left Open"/Y47_T08_Read, corpus:"LT Y47 QC Left Open"/Y47_T09_LeftOpen_OpenView_NoHandler, corpus:"LT Y47 QC Left Open"/Y47_T10_Read, corpus:"LT Y47 QC Left Open"/Y47_T11_GlobalVariable_LeftOpen, corpus:"LT Y47 QC Left Open"/Y47_T12_GlobalVariable_NextTest, corpus:"LT Y47 QC Left Open"/TryReadGlobal, corpus:"LT Y47 QC Left Open"/TryCloseGlobal, corpus:"LT Y47 QC Left Open"/Y47_T13_ExplicitClose_NotEnabled_ConfirmYes;
//! al-runner issue 6587). Two or more close in reverse order of their declaration, whatever order they were opened in
//! (corpus:"LT Y86 Close Order"). A host of an unlinked part served at its open on no row does not close; its part reads the
//! row it stands on as `open/unlinked_part.rs` says (`unlinked_parts_read_at_test_end`).
//! After an error of the test, a page whose part holds an unsaved line, its link not applied, closes too,
//! and the error of the save takes the place of the test's (`part_host_state/typed_line.rs`).

use super::*;

impl Session {
    /// The page variables of `frame` as `routine` ends with `outcome`: the save of typed lines, then the close at a test's end.
    pub(crate) fn end_page_variables(
        &mut self,
        frame: &crate::Frame,
        routine: &al_ir::Routine,
        mut outcome: Result<(), Signal>,
    ) -> Result<(), Signal> {
        if outcome.is_ok() {
            outcome = self.save_typed_lines_at_scope_end(frame, routine.params, &routine.by_var);
        }
        self.close_test_pages_at_test_end(frame, routine, outcome)
    }

    /// Closes the open TestPages among the declared locals of `frame`, the frame of `routine` that just returned with
    /// `outcome`, when it is the outermost frame of a `[Test]` method that passed so far.
    fn close_test_pages_at_test_end(
        &mut self,
        frame: &crate::Frame,
        routine: &al_ir::Routine,
        outcome: Result<(), Signal>,
    ) -> Result<(), Signal> {
        // Under a test runner codeunit (ADR-066) its frames stay below the test method's.
        if self.frames.len() != self.test_frame_base()
            || !routine.attributes.iter().any(|a| a.name.eq_ignore_ascii_case("Test"))
        {
            return outcome;
        }
        if matches!(outcome, Err(Signal::Error(_))) {
            for v in frame.locals.iter().take(routine.locals.len()) {
                if let Value::TestPage(st) = v
                    && self.holds_unsaved_line_without_link(st_of(st))?
                {
                    self.page_close(st_of(st))?;
                }
            }
        }
        outcome?;
        // A host of an unlinked part served at its open on no row reads that part's row as the test ends
        // (`open/unlinked_part.rs`); it does not close.
        for v in frame.locals.iter().take(routine.locals.len()) {
            if let Value::TestPage(st) = v
                && st_of(st).borrow().open
            {
                self.unlinked_parts_read_at_test_end(st_of(st))?;
            }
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
                pages.push(st.clone());
            }
        }
        pages.reverse();
        for st in pages {
            let closed = self.page_close(&st);
            // Not `TestPage.Close()`: what the page's code reaches through a part afterwards is not measured
            // (`pages/held_page_part.rs`).
            if !st.borrow().open {
                st.borrow_mut().closed_by = Some(ClosedBy::Other);
            }
            match closed {
                Ok(_) => {}
                // An error of OnQueryClosePage (a Confirm with no ConfirmHandler, an AL Error with no MessageHandler) stops the
                // close and the test passes; OnClosePage does not run (corpus CI of branch al-runtime-rs-staging-y65,
                // testpage/lifecycle/Y65ClosePageTypes.al:853 Y65_Open07, :907 Y65_Open10, :977 Y65_Open12,
                // :996 Y65_Open13 and their _Read tests `open card;qc card OK;`; al-runner issue 6673). Not on the pinned corpus
                // yet: assumption test-page-close-query-close-unhandled.
                Err(Signal::Error(_)) if st.borrow().close.error() => {}
                Err(Signal::Error(_)) => {
                    return Err(unsaved_at_test_end());
                }
                Err(e) => return Err(e),
            }
        }
        Ok(())
    }

    /// The last variable of an open page goes away as `frame` ends, the test method's or a procedure's: BC saves what was typed on
    /// a part whose link is not applied (`Read_*` and `Proc_*` cells, assumption const-part-shows-no-row).
    fn save_typed_lines_at_scope_end(
        &mut self,
        frame: &crate::Frame,
        params: usize,
        by_var: &[bool],
    ) -> Result<(), Signal> {
        if self.pages.scope_saved.is_empty() {
            return Ok(());
        }
        self.pages.scope_saved.retain(|p| p.borrow().open);
        for page in self.pages.scope_saved.clone() {
            if self.last_variable_leaves(&page, frame, params, by_var) {
                self.pages.scope_saved.retain(|p| !Rc::ptr_eq(p, &page));
                self.save_lines_without_link(&page)?;
            }
        }
        Ok(())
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
    /// The probe measured a Card that stands on a stored row and may modify it. A Card without a close trigger, or opened with
    /// OpenNew, in another state (its row is no longer stored or changed its key, ModifyAllowed is false, a save already
    /// failed, a new row not inserted yet) is not measured, nor is another page type without a close trigger or opened with
    /// OpenNew: those pages stay as they were.
    fn closes_at_test_end(&mut self, st: &St) -> Result<bool, Signal> {
        let top_card = self.is_card(st) && st.borrow().host.is_none();
        if top_card && !st.borrow().errors.is_empty() {
            return Ok(false);
        }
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
        if !measured
            || !self.has_source(st)
            || flag_denied(&self.engine(), st.borrow().object as usize, "ModifyAllowed")?
        {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        let mut key = self.row_key(&probe)?;
        self.ret_used = true;
        Ok(matches!(
            self.record_op(al_builtins::record_op::RecordOp::Get, &probe, &mut key)?,
            Value::Boolean(true)
        ))
    }
}

/// The refusal of an error that ends the save of an open TestPage nobody closed.
fn unsaved_at_test_end() -> Signal {
    Signal::Unsupported("an error while an open TestPage closes at the end of the test (not pinned)".into())
}
