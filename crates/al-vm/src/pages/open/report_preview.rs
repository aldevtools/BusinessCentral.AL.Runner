//! The open of a ReportPreview page (assumption report-preview-open-layout-format-error; open corpus PR 1913,
//! testpage/ReportPreviewOpen.al, abbreviated F below; corpus PR 1538, merged and not yet pinned,
//! testpage/GetFieldByControlId.al:2648). On BC 27 and 28 (`al_version::report_preview_open_raises`) the server's open raises
//! "The identifier 'ReportLayoutFormat' could not be found." (code Expression) before the page shows, and the TestPage stays
//! not open (F:2281 Close and F:2308 a field read then raise 'The TestPage is not open.', F:2335 a second open raises again).
//! On every version Page.RunModal of such a page is answered as a request page (F:2486-2560).
//! A session whose permissions a test lowered keeps main's result for every open (the order of the permission abort and this
//! error is not measured: probe cell). Every other open keeps main's result. Entry points: `Session::report_preview_open`, `Session::report_preview_run`.

use super::*;

/// The measured text and code (F:568-584; GetFieldByControlId.al:2652).
const NOT_FOUND: &str = "The identifier 'ReportLayoutFormat' could not be found.";
const NOT_FOUND_CODE: &str = "Expression";

impl Session {
    /// Called by `open_page_as_inner` for every open, before the page's instance is built. On a major where the open raises,
    /// it raises for the two measured opens: a TestPage's OpenEdit, OpenView or OpenNew of a ReportPreview page, of any layout,
    /// source, properties, triggers, extension, subscriber or app (F:568-2148, F:2583); and a TestPage's open of a Card with
    /// a ReportPreview page as a part (F:2415, :2436: a Card with a source table, no code, no extension, no subscriber).
    pub(super) fn report_preview_open(&self, st: &St, test_open: bool, as_part: bool) -> Result<(), Signal> {
        let measured = test_open
            && !as_part
            && self.permissions.is_none()
            && (self.is_report_preview(st) || self.card_hosts_report_preview(st));
        if measured && self.report_preview_open_raises() {
            return Err(self.report_preview_raised());
        }
        Ok(())
    }

    /// Called by `run_page_ui_with` for `Page.Run` and `Page.RunModal` before the page opens: the trapped run and the modal run
    /// below; `None`: main's path.
    pub(in crate::pages) fn report_preview_run(
        &mut self,
        st: &St,
        (modal, trapped): (bool, bool),
        record: bool,
    ) -> Result<Option<Value>, Signal> {
        if trapped {
            self.report_preview_trapped_run(st, record)?;
        }
        match modal {
            true => self.report_preview_run_modal(st, record).transpose(),
            false => Ok(None),
        }
    }

    /// `Page.Run(Id)` without a record into a Trap of the page's TestPage (F:2194), on a page with a source table, no code,
    /// no extension and no subscriber: raises on a major where the open raises; the TestPage stays not open.
    fn report_preview_trapped_run(&self, st: &St, record: bool) -> Result<(), Signal> {
        if !record
            && self.permissions.is_none()
            && self.is_report_preview(st)
            && self.plain_page(st)
            && self.report_preview_open_raises()
        {
            return Err(self.report_preview_raised());
        }
        Ok(())
    }

    /// `Page.RunModal(Id)` without a record of a ReportPreview page with a source table, no code, no extension and no
    /// subscriber, when the test bound no ModalPageHandler for it, is answered as a request page (`None`: another shape, main's
    /// path). With no RequestPageHandler bound for the report with the page's id: 'Unhandled UI: RequestPage <id>' (F:2486;
    /// a handler of another report is not used, F:2530). With one: on a major where the open raises, it counts as executed and
    /// does not run, and the open raises (F:2500 `calls` 0); on the others it runs once and RunModal returns Cancel (`calls` 1,
    /// `action` Cancel), measured for a handler that does not read its TestRequestPage (another one keeps main's path).
    fn report_preview_run_modal(&mut self, st: &St, record: bool) -> Option<Result<Value, Signal>> {
        let object = st.borrow().object;
        let static_run = st.borrow().modal_run == ModalRun::Static;
        if record
            || self.permissions.is_some()
            || !static_run
            || !self.is_report_preview(st)
            || !self.plain_page(st)
            || self.has_page_handler(UiKind::ModalPage, object)
        {
            return None;
        }
        let report = self.same_id_report(object);
        let Some(report) = report.filter(|r| self.has_page_handler(UiKind::RequestPage, *r as u32)) else {
            assume(Assumption::ReportPreviewOpenLayoutFormatError);
            return Some(Err(self.unhandled_page(UiKind::RequestPage, object)));
        };
        if self.report_preview_open_raises() {
            if let Err(e) = self.try_bind_page_handler(UiKind::RequestPage, report as u32) {
                return Some(Err(e));
            }
            return Some(Err(self.report_preview_raised()));
        }
        let (hobject, hroutine, hinst) = self.page_handler_of(UiKind::RequestPage, report as u32)?;
        if crate::pages::param_read::reads_first_param(&self.engine().program.objects[hobject].routines[hroutine].body)
        {
            return None;
        }
        assume(Assumption::ReportPreviewOpenLayoutFormatError);
        if let Err(e) = self.try_bind_page_handler(UiKind::RequestPage, report as u32) {
            return Some(Err(e));
        }
        let shown: St = Rc::new(RefCell::new(PageState::closed(report as u32)));
        Some(
            self.call(hobject, hroutine, hinst, vec![page_value(&shown)])
                .map(|_| al_builtins::value::action_value("Cancel")),
        )
    }

    fn is_report_preview(&self, st: &St) -> bool {
        self.engine.object_facts[st.borrow().object as usize].page_type_lower() == "reportpreview"
    }

    /// The page facts of F:66 "LT RPO Pinned": a source table, no trigger, no extension, no subscriber.
    fn plain_page(&self, st: &St) -> bool {
        self.has_source(st) && !self.page_code_runs(st, true) && self.unextended_unsubscribed(st)
    }

    /// The host of F:477 "LT RPO Host Card": a Card with the plain facts and a part whose page is a ReportPreview page.
    fn card_hosts_report_preview(&self, st: &St) -> bool {
        let engine = self.engine();
        let card = engine.object_facts[st.borrow().object as usize].page_type_lower() == "card";
        let hosts = page_of(&engine, st)
            .controls
            .iter()
            .filter_map(|c| c.part_page)
            .any(|p| engine.object_facts[p].page_type_lower() == "reportpreview");
        card && hosts && self.plain_page(st)
    }

    /// The report whose id is the page's id.
    fn same_id_report(&self, page: u32) -> Option<usize> {
        let engine = self.engine();
        let id = engine.program.objects[page as usize].id?;
        engine
            .program
            .objects
            .iter()
            .position(|o| o.kind == al_ir::ObjKind::Report && o.id == Some(id))
    }

    /// The raised open, through the assumption.
    fn report_preview_raised(&self) -> Signal {
        assume(Assumption::ReportPreviewOpenLayoutFormatError);
        error_code(NOT_FOUND.to_string(), NOT_FOUND_CODE)
    }

    /// `al_version::report_preview_open_raises` on the run's target.
    fn report_preview_open_raises(&self) -> bool {
        let target = self.engine.target.as_ref();
        al_builtins::assumptions::inherited_in(target, al_version::report_preview_open_raises(target))
    }
}

use al_builtins::assumptions::{Assumption, assume};
