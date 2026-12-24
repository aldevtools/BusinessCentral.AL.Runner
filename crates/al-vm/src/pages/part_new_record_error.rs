//! An error of a linked ListPart's own OnNewRecord while the client runs the part's blank line or its New() (al-runner issue
//! 10688, corpus PR 2595, assumption `part-new-record-error`). Business Central does not fail the test page step for an
//! `Error` or a failing Get: the part's OnAfterGetCurrRecord does not run, the page counts one validation error per run of an
//! `Error`, and GetLastErrorText reads the text. FieldError and TestField keep failing the step. Every other shape keeps
//! main's answer, the raised error.
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, ErrorOrigin, PERSONAL_DATA_REMOVED};

/// The control index of a page-level validation error whose text no cell reads.
const UNREAD_TEXT: usize = usize::MAX - 1;

/// `Error(ErrorInfo)` is another error source no cell raises (docs/probes-needed.md): it keeps main's answer. Only
/// al-builtins `errorinfo.rs` `dialog_error` gives an error this text for `GetLastErrorText(true)`.
fn from_error_info(e: &AlError) -> bool {
    matches!(&e.origin, ErrorOrigin::Redacted(t) if t == PERSONAL_DATA_REMOVED)
}

impl Session {
    /// The part `st` and its host are the shape of the cells: an editable List or Card host opened by the test (OpenEdit or
    /// RunModal), a ListPart with one field link, no extension and no subscriber on either page.
    fn part_new_record_shape(&self, st: &St) -> Option<St> {
        let (host, control) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))?;
        let measured = {
            let h = host.borrow();
            let kind = &self.engine.object_facts[h.object as usize].page_type;
            matches!(kind, Some(al_ir::PageType::List | al_ir::PageType::Card))
                && h.mode == PageMode::Edit
                && (h.opened_by_test || h.modal)
                && h.host.is_none()
        };
        (measured
            && self.engine.object_facts[st.borrow().object as usize].page_type_lower() == "listpart"
            && self.page_editable(&host)
            && self.unextended_unsubscribed(&host)
            && self.unextended_unsubscribed(st)
            && self.measured_new_part_link(&host, control))
        .then_some(host)
    }

    /// Runs the part's OnNewRecord. `Some` is an error of it that the step does not raise. `measured` is the caller's own
    /// part of the shape. A List host on its new line (no row, or Next past the last row) keeps main's answer for `Error`:
    /// without rows Business Central's client timed out, and past the last row the host goes back, which is not built.
    pub(super) fn part_new_record(&mut self, st: &St, measured: bool) -> Result<Option<Box<AlError>>, Signal> {
        let (run, origin) = self.traced(st, |s| s.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)]));
        let e = match run {
            Ok(_) => return Ok(None),
            Err(Signal::Error(e)) if measured && origin.as_deref() == Some("onnewrecord") => e,
            Err(other) => return Err(other),
        };
        let Some(host) = self.part_new_record_shape(st) else {
            return Err(Signal::Error(e));
        };
        let list_new_line = self.is_list(&host) && {
            let h = host.borrow();
            h.draft || h.cursor == Cursor::NewLine
        };
        match e.code.as_str() {
            "Dialog" if !list_new_line && !from_error_info(&e) => Ok(Some(e)),
            "DB:RecordNotFound" => Ok(Some(e)),
            // FieldError and TestField fail the step, and the part shows a blank line afterwards.
            "TestField" | "NCLCSRTS:TableErrorStr" => {
                self.blank_part_line(st);
                assume(Assumption::PartNewRecordError);
                Err(Signal::Error(e))
            }
            _ => Err(Signal::Error(e)),
        }
    }

    /// GetValidationError of a page holding an error of a part's OnNewRecord: no cell reads the text.
    pub(super) fn refuse_unread_error_text(st: &St) -> Result<(), Signal> {
        if st.borrow().errors.iter().any(|(c, _)| *c == UNREAD_TEXT) {
            return unsupported("GetValidationError after an error of a part's OnNewRecord (the text is not pinned)");
        }
        Ok(())
    }

    /// The part reads again with its host: the validation errors of the line it left are gone from both pages.
    pub(super) fn drop_part_new_record_errors(host: &St, part: &St) {
        for page in [host, part] {
            page.borrow_mut().errors.retain(|(c, _)| *c != UNREAD_TEXT);
        }
    }

    pub(super) fn blank_part_line(&mut self, st: &St) {
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let blank = self.initial_fields(table);
        rec.borrow_mut().fields = blank;
    }

    /// What one swallowed run leaves behind: the last error, and for `Error` one validation error on the part and its host.
    pub(super) fn swallow_part_new_record(&mut self, st: &St, e: &AlError) {
        if e.code == "Dialog" {
            let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
            for page in host.iter().chain([st]) {
                page.borrow_mut().errors.push((UNREAD_TEXT, e.message.clone()));
            }
        }
        self.last_error = e.clone();
        assume(Assumption::PartNewRecordError);
    }

    /// How many times the client runs the blank line when its OnNewRecord raises `e`.
    pub(super) fn part_new_record_runs(e: &AlError) -> usize {
        match e.code.as_str() {
            "Dialog" => 2,
            _ => 3,
        }
    }

    /// New() on the part: an `Error` or a failing Get of its OnNewRecord does not fail the step (corpus PR 2595).
    pub(super) fn part_new_swallows(&self, st: &St, e: &AlError) -> bool {
        matches!(e.code.as_str(), "Dialog" | "DB:RecordNotFound")
            && !from_error_info(e)
            && self.part_new_record_shape(st).is_some()
    }

    /// After an `Error` the part reads its host's rows again; after a failing Get it stays on the blank line.
    pub(super) fn after_part_new_error(&mut self, st: &St, e: &AlError) -> Result<(), Signal> {
        if e.code == "Dialog" {
            let host = st
                .borrow()
                .host
                .as_ref()
                .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)));
            if let Some((host, control)) = host {
                self.sync_part(&host, control, st)?;
            }
        } else {
            self.blank_part_line(st);
        }
        self.swallow_part_new_record(st, e);
        Ok(())
    }
}
