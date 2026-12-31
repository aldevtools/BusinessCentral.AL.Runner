//! The save of a pending DateTime 0002-01-01 00:00, which the table column cannot store, on a page the test opened
//! (assumption `testpage-typed-clock-text`, corpus-pr3118:"CTX Clock Route Tests").
//!
//! One rule for the measured page kinds: the first `TestPage.Close()` raises the storage error with the code TestWrapped and
//! the second closes. `GoToRecord` to another row, `Next()` and `OK().Invoke()` swallow the error: the page stays, the row
//! keeps its stored value and the change is dropped. A page that had such a save once saves no second one (not measured):
//! `records/sql_range.rs` refuses it, as every save outside these routes.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The page types of a page the test opened itself (`OtherPageKinds_YearTwo_FirstCloseRaisesSecondCloses`,
/// `CardField_YearTwo`, `ListRepeater_YearTwo`, `PageVariable_YearTwo`).
const PAGES: [&str; 6] = ["card", "document", "standarddialog", "list", "listplus", "worksheet"];
/// The part types, on a Card without a source table (`ListPartRepeater_YearTwo` and the CardPart host).
const PARTS: [&str; 2] = ["listpart", "cardpart"];
/// The page types measured with `OpenNew` and a `GoToRecord` to the row: on a list that GoToRecord raises TestRowNotFound.
const OPENED_NEW: [&str; 3] = ["card", "document", "standarddialog"];
/// The page types measured with `OpenView` and `Edit()`: BC has no Edit action on the others.
const OPENED_VIEW: [&str; 4] = ["card", "document", "list", "listplus"];

impl Session {
    /// Whether the test's own step on `st` may raise the year-2 storage error.
    pub(super) fn year2_save_measured(&self, st: &St) -> bool {
        let (object, modal, host, failed) = {
            let s = st.borrow();
            let host = s.host.as_ref().and_then(|(h, _)| h.upgrade());
            (s.object as usize, s.modal, host, s.close.year2_save_failed())
        };
        if failed || modal || self.ui_state.page_handler_depth != 0 || !self.has_source(st) {
            return false;
        }
        let page_type = |object: usize| self.engine.object_facts[object].page_type_lower();
        // The mode of the page the test opened, the host of a part.
        let opened = host.as_ref().unwrap_or(st).borrow().close.opened_in();
        let kind = page_type(host.as_ref().map_or(object, |h| h.borrow().object as usize));
        let in_mode = match opened {
            PageMode::New => OPENED_NEW.contains(&kind),
            PageMode::View => OPENED_VIEW.contains(&kind),
            PageMode::Edit => true,
        };
        if !in_mode {
            return false;
        }
        match host {
            None => PAGES.contains(&page_type(object)),
            Some(host) => {
                let (of_host, host_modal, nested) = {
                    let h = host.borrow();
                    (h.object as usize, h.modal, h.host.is_some())
                };
                PARTS.contains(&page_type(object))
                    && page_type(of_host) == "card"
                    && !host_modal
                    && !nested
                    && !self.has_source(&host)
            }
        }
    }

    /// `save_parts` of a close; the year-2 error of a part's row at the test's Close is wrapped too.
    pub(super) fn save_parts_at_close(
        &mut self,
        st: &St,
        handler_close: Option<bool>,
        test_close: bool,
    ) -> Result<(), Signal> {
        let dirty: Vec<St> = st
            .borrow()
            .parts
            .iter()
            .filter(|(_, p)| p.borrow().dirty)
            .map(|(_, p)| p.clone())
            .collect();
        let armed = test_close && !dirty.is_empty() && dirty.iter().all(|p| self.year2_save_measured(p));
        self.pages.close_save_year2 = armed.then_some(false);
        let saved = self.save_parts(st, handler_close);
        match (self.pages.close_save_year2.take(), saved) {
            (Some(true), Err(Signal::Error(mut e))) => {
                // The second Close succeeds and the row is unchanged: the part drops its change.
                for part in &dirty {
                    self.swallow_year2_save(part);
                }
                e.code = "TestWrapped".into();
                Err(Signal::Error(e))
            }
            (_, saved) => saved,
        }
    }

    /// Runs a move of the test off a pending row (`GoToRecord`, `Next()`). `None`: its save raised the year-2 error, which
    /// the page swallows and the cursor stays.
    pub(super) fn year2_move<T>(
        &mut self,
        st: &St,
        step: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<Option<T>, Signal> {
        if !self.year2_save_measured(st) {
            return step(self).map(Some);
        }
        self.pages.close_save_year2 = Some(false);
        let r = step(self);
        let raised = self.pages.close_save_year2.take() == Some(true);
        match r {
            Err(Signal::Error(_)) if raised => {
                self.swallow_year2_save(st);
                Ok(None)
            }
            r => r.map(Some),
        }
    }

    /// The page drops the change whose save raised.
    pub(super) fn swallow_year2_save(&mut self, st: &St) {
        assume(Assumption::TestPageTypedClockText);
        let mut s = st.borrow_mut();
        s.dirty = false;
        s.close.note_year2_save_failed();
    }

    /// Whether `GoToRecord(key)` names a row other than the current one, the measured move.
    pub(super) fn goes_to_another_row(&mut self, st: &St, key: &[Value]) -> Result<bool, Signal> {
        if !self.has_source(st) || !st.borrow().dirty {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let current = rec.borrow();
        Ok(table.keys[0].len() == key.len()
            && table.keys[0]
                .iter()
                .zip(key)
                .any(|(&f, k)| !Self::same_values(std::slice::from_ref(&current.fields[f]), std::slice::from_ref(k))))
    }
}
