//! The request page of a report: the same test client as a page, over the report's own instance.
//!
//! A report whose request page opens (`Report.Run`, `RunModal`, `RunRequestPage`) opens it for the
//! test's `[RequestPageHandler]`, which receives a `TestRequestPage` for the report. The page's
//! controls bind to the report's global variables, so what a handler writes is what the report
//! reads (corpus:"Test Report ReqPage Control"); its data items are controls whose
//! filters a handler sets (`RequestPage.Rows.SetFilter`, corpus:"Test Report RunRequestPage").
//!
//! Every rule cites the corpus test that pins it; the rest is refused.
//!
//! Entry points: `RequestClosed`, `run_request_page`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageOp;

type Inst = Rc<RefCell<al_builtins::value::Instance>>;

use super::request_ext_triggers::raised_by_error;
pub(crate) use super::request_options::ParamsCall;
use super::request_options::{PARAMETERS_DECLARATION, UnknownField};

/// How the request page closed.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum RequestClosed {
    /// The handler confirmed with OK.
    Ok,
    /// The handler cancelled: no parameters, and a run stops
    /// (corpus:"Test Report Run RequestPage"/Report_Run_CancelledRequestPageRunsNothingAndRaisesNoError).
    Cancel,
    /// The page of a `RunRequestPage` whose close OnQueryClosePage refused, closed by the platform (`left_open_veto`): the
    /// report runs, and the parameters hold no options. Under a Run or RunModal that close is `Ok`.
    Vetoed,
    /// The handler called `SaveAsXml`: the report ran there, and the page is closed.
    SavedAsXml,
    /// The handler invoked the Preview action: the report runs as a preview.
    Preview,
    /// The handler invoked the Print action: the report runs as after OK.
    Print,
}

impl Session {
    /// Whether `st` is the request page of a report.
    pub(super) fn is_request_page(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine.program.objects[object].report.is_some()
    }

    /// The built-in actions of a request page. Plain OK is the confirmation of a processing-only
    /// report and is not offered otherwise; Cancel is always offered
    /// (corpus:"Test Report Run RequestPage"/Report_Run_NonProcessingOnlyRequestPageHasNoOKAction).
    /// The page `RunRequestPage` opens has OK whatever the report renders: it confirms the
    /// parameters (reports/TestReportRunRequestPage.al:TestReport_CapturedParameters_ReplayThroughSaveAs_
    /// FilterTheDataset, a report with an RDLC layout).
    pub(super) fn request_builtin_offered(&self, st: &St, which: &str) -> bool {
        let object = st.borrow().object as usize;
        let processing_only = self.engine.program.objects[object]
            .report
            .as_ref()
            .is_some_and(|r| r.processing_only);
        match which {
            "OK" => processing_only || st.borrow().parameters_wanted,
            "Cancel" => true,
            "Preview" | "Print" => !processing_only && !st.borrow().parameters_wanted,
            _ => false,
        }
    }

    /// `Visible` of a built-in action the page offers. OK and Cancel are visible (corpus:"PA Report Contracts":
    /// RequestPage_InvokeActionNotFound). On the request page of a report that renders, Preview is not visible when the
    /// report has no layout and Print is (corpus:"W3 Order Probe"/Run_NonProcessingOnly_ActionsOfThePage
    /// Run_NonProcessingOnly_ActionsOfThePage). With layouts it is visible exactly for an RDLC default layout, however the
    /// run was started (`al_ir::report_layouts::preview_visible`, assumption `report-extension-layout-properties`). A
    /// declaration without a cell is refused.
    pub(super) fn builtin_visible(&mut self, st: &St, name: &str) -> Result<Value, Signal> {
        if name != "Preview" || !self.is_request_page(st) {
            return Ok(Value::Boolean(true));
        }
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let Some(report) = engine.program.objects[object].report.as_ref() else {
            return Ok(Value::Boolean(true));
        };
        match self.preview_cell(report) {
            Some(visible) => {
                if visible || !report.preview_hidden {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::ReportExtensionLayoutProperties,
                    );
                }
                Ok(Value::Boolean(visible))
            }
            None if report.preview_hidden => Ok(Value::Boolean(false)),
            None => {
                unsupported("Visible of the Preview action on the request page of a report with a layout (not pinned)")
            }
        }
    }

    /// The measured `Visible` of Preview for the run now open: a run on a report variable has none for the declarations
    /// measured only under `Report.Run` and `Report.RunModal` (`PreviewVisible::by_variable`).
    fn preview_cell(&self, report: &ir::Report) -> Option<bool> {
        report
            .preview_visible
            .filter(|p| p.by_variable || !self.report.run_by_variable)
            .map(|p| p.visible)
    }

    /// `Enabled` of Preview is Yes wherever its `Visible` is known (corpus pull request 3053, codeunit 98354; assumption
    /// `report-extension-layout-properties`). `false`: not measured.
    pub(super) fn request_preview_enabled(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let report = self.engine.program.objects[object].report.as_ref();
        let known = report.is_some_and(|r| self.preview_cell(r).is_some() || r.preview_hidden);
        if known {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportExtensionLayoutProperties);
        }
        known
    }

    /// The Preview and Print actions are pinned on the request page of a report that renders, started by `Report.Run`
    /// (reports/W3ReportObjectIdPreviewLanguage.al:717-752 QV_Preview_Run_PreviewAction, QV_Preview_Run_PrintAction; :484-511
    /// Preview_RequestPagePreviewAction) and, with an Excel rendering default, by `RunModal` (corpus pull request 3053,
    /// codeunit 98355). The page `RunRequestPage` opens has no Preview action (codeunit 98354; assumption
    /// `report-extension-layout-properties`): the caller's lookup then finds none. On a processing-only report, for Print on
    /// the page of `RunRequestPage`, in another `RunModal` and on a report with SaveValues they are not pinned and refused.
    /// The CloseAction they close with formats as their name (:731 `rp close Preview`, :750 `rp close Print`), a member the
    /// Action type here does not have: a request page with an OnQueryClosePage is refused.
    ///
    /// The lookup of the action and its `Invoke` (`invoking`) both ask. In another `RunModal` only the lookup of a Preview
    /// with a measured `Visible` passes, so that `Visible` and `Enabled` can be read; `Invoke` stays refused.
    pub(super) fn request_preview_print_pinned(&self, st: &St, which: &str, invoking: bool) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let report = o.report.as_ref();
        let save_values = o
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("SaveValues") && v.trim().eq_ignore_ascii_case("true"));
        let on_query_close = self.declares(st, "onqueryclosepage")
            || o.page
                .as_ref()
                .is_some_and(|p| p.ext_triggers.iter().any(|(n, _, _)| n == "onqueryclosepage"));
        let why = if report.is_some_and(|r| r.processing_only) {
            "the request page of a processing-only report"
        } else if st.borrow().parameters_wanted {
            // Codeunit 98354 has neither SaveValues nor OnQueryClosePage: with one of them the lookup stays refused.
            if which == "Preview" && !save_values && !on_query_close {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportExtensionLayoutProperties);
                return Ok(());
            }
            "the page RunRequestPage opens"
        } else if self.report.run_modal
            && !report.is_some_and(|r| r.excel_rendering_default())
            && (invoking || which != "Preview" || report.and_then(|r| self.preview_cell(r)).is_none())
        {
            "the request page of a report started by RunModal"
        } else if save_values {
            "the request page of a report with SaveValues"
        } else if on_query_close {
            return unsupported(format!(
                "the {which} action on a request page with OnQueryClosePage (its CloseAction {which} is not built)"
            ));
        } else {
            return Ok(());
        };
        unsupported(format!("the {which} action on {why} (not pinned)"))
    }

    /// The moves and searches of a `TestRequestPage` whose request page has no SourceTable: it shows one set of
    /// controls and no rows. `None` hands the call on to the page client.
    /// corpus:"LT P105 RpNav Tests"/P105_First, corpus:"LT P105 RpNav Tests"/FirstHandler, corpus:"LT P105 RpNav Tests"/P105_Last, corpus:"LT P105 RpNav Tests"/LastHandler, corpus:"LT P105 RpNav Tests"/P105_Next, corpus:"LT P105 RpNav Tests"/NextHandler, corpus:"LT P105 RpNav Tests"/P105_Previous, corpus:"LT P105 RpNav Tests"/PreviousHandler, corpus:"LT P105 RpNav Tests"/P105_New, corpus:"LT P105 RpNav Tests"/NewHandler, corpus:"LT P105 RpNav Tests"/P105_GoToKey, corpus:"LT P105 RpNav Tests"/GoToKeyHandler, corpus:"LT P105 RpNav Tests"/P105_GoToRecord, corpus:"LT P105 RpNav Tests"/GoToRecordHandler, corpus:"LT P105 RpNav Tests"/P105_GoToKeyNoArg, corpus:"LT P105 RpNav Tests"/GoToKeyNoArgHandler: First is Yes; Last, Next and Previous are No;
    /// GoToKey() is Yes; GoToKey(1) and GoToRecord(Row) raise. corpus:"LT P105 RpFind Tests"/Exp, corpus:"LT P105 RpFind Tests"/P105_FindFirstText, corpus:"LT P105 RpFind Tests"/FindFirstTextHandler, corpus:"LT P105 RpFind Tests"/P105_FindNextText, corpus:"LT P105 RpFind Tests"/FindNextTextHandler, corpus:"LT P105 RpFind Tests"/P105_FindPrevText, corpus:"LT P105 RpFind Tests"/FindPrevTextHandler, corpus:"LT P105 RpFind Tests"/P105_FindFirstInt, corpus:"LT P105 RpFind Tests"/FindFirstIntHandler, corpus:"LT P105 RpFind Tests"/P105_FindNextInt, corpus:"LT P105 RpFind Tests"/FindNextIntHandler, corpus:"LT P105 RpFind Tests"/P105_FindPrevInt, corpus:"LT P105 RpFind Tests"/FindPrevIntHandler, corpus:"LT P105 RpFind Tests"/P105_FindFirstNoMatch, corpus:"LT P105 RpFind Tests"/FindFirstNoMatchHandler, corpus:"LT P105 RpFind Tests"/P105_FindFirstIntOther: FindFirstField of the value the
    /// control holds is Yes, of another value No; FindNextField and FindPreviousField of the value it holds are No.
    /// Not pinned and refused: a Find*Field whose result is not used, a FindNext/PreviousField of another value, a text
    /// value with filter characters or one that differs from the control's only in case, GoToKey with more than one value.
    pub(super) fn request_page_without_source_op(
        &mut self,
        st: &St,
        name: al_builtins::page_op::PageMethod,
        args: &mut [Value],
    ) -> Option<Result<Value, Signal>> {
        use al_builtins::page_op::PageMethod as M;
        if !matches!(
            name,
            M::First
                | M::Last
                | M::Next
                | M::Previous
                | M::GoToKey
                | M::GoToRecord
                | M::FindFirstField
                | M::FindNextField
                | M::FindPreviousField
        ) {
            return None;
        }
        if let Err(e) = self.require_open(st) {
            return Some(Err(e));
        }
        Some(match name {
            M::First => Ok(Value::Boolean(true)),
            M::Last | M::Next | M::Previous => Ok(Value::Boolean(false)),
            M::GoToKey => match args.len() {
                0 => Ok(Value::Boolean(true)),
                1 => Err(error_code(
                    "The number of arguments does not match the number of primary key fields.",
                    "TestInvalidNumberOfKeyFieldValues",
                )),
                n => unsupported(format!(
                    "TestRequestPage.GoToKey with {n} values on a request page without a SourceTable (only 0 and 1 are pinned)"
                )),
            },
            M::GoToRecord => Err(error_code(
                "The input record belongs to a table different from the one the page is based on.",
                "TestSourceTableMismatch",
            )),
            how => self.request_find_field(st, how, args),
        })
    }

    fn request_find_field(
        &mut self,
        st: &St,
        how: al_builtins::page_op::PageMethod,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        if !self.pages.result_used {
            return unsupported(format!(
                "TestRequestPage.{how} whose result is not used on a request page without a SourceTable (not pinned)"
            ));
        }
        let Some(Value::TestControl(c)) = args.first() else {
            return unsupported(format!("TestRequestPage.{how} without a control"));
        };
        let ControlTarget::Control(idx) = control_of(c).target else {
            return unsupported(format!("TestRequestPage.{how} on a built-in control"));
        };
        let wanted = args.get(1).cloned().unwrap_or(Value::Null);
        let here = self.control_value(st, idx)?;
        let pinned_kind = matches!(
            (&here, &wanted),
            (Value::Text(_), Value::Text(_)) | (Value::Integer(_), Value::Integer(_))
        );
        if !pinned_kind {
            return unsupported(format!(
                "TestRequestPage.{how} of {} on a control that holds {} (only Text and Integer are pinned)",
                wanted.describe(),
                here.describe()
            ));
        }
        if let (Value::Text(h), Value::Text(w)) = (&here, &wanted) {
            let filter_chars = ['*', '?', '@', '|', '&', '<', '>', '=', '(', ')', '\''];
            if w.contains(filter_chars) || w.contains("..") || (h != w && h.to_lowercase() == w.to_lowercase()) {
                return unsupported(format!(
                    "TestRequestPage.{how} of the text '{w}' (only a plain value is pinned)"
                ));
            }
        }
        let found = Self::variant_matches(&here, &wanted);
        match how {
            al_builtins::page_op::PageMethod::FindFirstField => Ok(Value::Boolean(found)),
            _ if found => Ok(Value::Boolean(false)),
            _ => unsupported(format!(
                "TestRequestPage.{how} of a value the control does not hold (not pinned)"
            )),
        }
    }

    /// Whether the request page's SourceTableView is the one shape the corpus pins: a SORTING that names the primary key and a
    /// WHERE of CONST conditions only (corpus:"LT Y Request Page Tests"/SourceTableView_RequestPageRecord_HasTheView, the request page's `Rec` then has
    /// neither the filter nor another key). Anything else is refused.
    pub(super) fn request_source_view_pinned(&mut self, st: &St, view: &str) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let refuse = || unsupported(format!("a request page with SourceTableView = {view} (not pinned)"));
        let mut rest = view.trim();
        while !rest.is_empty() {
            let Some(open) = rest.find('(') else {
                return refuse();
            };
            let word = rest[..open].trim().to_ascii_lowercase();
            let mut depth = 0i32;
            let mut close = None;
            for (i, c) in rest[open..].char_indices() {
                match c {
                    '(' => depth += 1,
                    ')' => {
                        depth -= 1;
                        if depth == 0 {
                            close = Some(open + i);
                            break;
                        }
                    }
                    _ => {}
                }
            }
            let Some(close) = close else {
                return refuse();
            };
            let inner = &rest[open + 1..close];
            match word.as_str() {
                "sorting" => {
                    let named: Vec<String> = split_conditions(inner)
                        .iter()
                        .map(|f| f.trim().trim_matches('"').to_ascii_lowercase())
                        .collect();
                    let pk: Vec<String> = table
                        .keys
                        .first()
                        .map(|k| k.iter().map(|&i| table.fields[i].name.to_ascii_lowercase()).collect())
                        .unwrap_or_default();
                    if named != pk {
                        return refuse();
                    }
                }
                "where" => {
                    let all_const = split_conditions(inner).iter().all(|c| {
                        c.split_once('=')
                            .is_some_and(|(_, cond)| cond.trim().to_ascii_lowercase().starts_with("const("))
                    });
                    if !all_const {
                        return refuse();
                    }
                }
                _ => return refuse(),
            }
            rest = rest[close + 1..].trim();
        }
        Ok(())
    }

    /// Opens the request page of the report `inst` is an instance of, hands it to the bound
    /// `[RequestPageHandler]` and reports how the handler closed it. The page's `OnInit` and
    /// `OnOpenPage` run before the handler sees it, and write the report's own variables
    /// (corpus:"RPI OnInit Tests", corpus:"Test Report RunRequestPage": `rp-open`).
    /// The page that two reportextensions of independent apps extend with triggers opens only as `request_ok_only_open` lets it,
    /// one with triggers on its run-changing extensions' request pages only as `request_ext_triggers_open` lets it.
    pub(crate) fn run_request_page(
        &mut self,
        inst: &Inst,
        object: usize,
        seed: Option<&str>,
        run_ext: Vec<(usize, Inst)>,
        want_parameters: bool,
    ) -> Result<(RequestClosed, Option<String>), Signal> {
        self.request_ok_only_open(object, want_parameters, |s| {
            s.request_ext_triggers_open(object, |s| {
                s.open_request_page(inst, object, seed, run_ext, want_parameters)
            })
        })
    }

    /// The instance each reportextension `extensions` of a request page runs its triggers on: the one the run uses when the
    /// extension changes the run (`run_ext`), else a fresh one.
    pub(crate) fn request_page_extension_instances(
        &mut self,
        extensions: &[usize],
        run_ext: &[(usize, Inst)],
    ) -> Vec<(usize, Inst)> {
        extensions
            .iter()
            .map(|&e| match run_ext.iter().find(|(re, _)| *re == e) {
                Some((_, i)) => (e, i.clone()),
                None => (e, self.instance(e)),
            })
            .collect()
    }

    fn open_request_page(
        &mut self,
        inst: &Inst,
        object: usize,
        seed: Option<&str>,
        run_ext: Vec<(usize, Inst)>,
        want_parameters: bool,
    ) -> Result<(RequestClosed, Option<String>), Signal> {
        let engine = self.engine();
        let name = engine.program.objects[object].name.clone();
        let Some(page) = engine.program.objects[object].page.as_ref() else {
            return unsupported(format!(
                "report \"{name}\" has no request page the test client can drive"
            ));
        };
        if let Some(why) = page.unsupported.first() {
            return unsupported(format!("the request page of report \"{name}\": {why}"));
        }
        // A parameters string without the XML declaration fails before the page opens: no handler is needed, and a bound one
        // does not run (corpus:"LT RPB Bare Root"/RPB_RunRequestPage_NoDeclaration).
        if let Some(xml) = seed.filter(|x| !x.is_empty() && !x.starts_with(PARAMETERS_DECLARATION)) {
            let call = super::request_options::ParamsCall::RunRequestPage;
            return Err(super::request_options::no_declaration_error(xml, call).unwrap_or_else(Signal::unsupported));
        }
        // reports/TestReportRuntimeContracts.al:425-429: with no [RequestPageHandler] the page
        // opens and the run is refused with "Unhandled UI: RequestPage <report id>".
        if !self.has_page_handler(UiKind::RequestPage, object as u32) {
            // `--dev-endpoint-ui` (al-runner issue 3697): the measured shape skips the page (`pages/dev_endpoint.rs`).
            if self.dev_endpoint_request_page(object, page, want_parameters) {
                return Ok((RequestClosed::Ok, None));
            }
            return Err(self.unhandled_page(UiKind::RequestPage, object as u32));
        }
        self.request_page_opens_after_caption_set(inst);
        let st: St = Rc::new(RefCell::new(PageState::closed(object as u32)));
        {
            let mut s = st.borrow_mut();
            s.instance = Some(inst.clone());
            s.modal = true;
            s.parameters_wanted = want_parameters;
        }
        // The OnInit ran at the procedure that used the variable first and does not run again when the page opens
        // (corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_TwoProceduresThenRun, corpus:"LT Y2 RP OnInit First Use"/OkHandler).
        if self.request_page_init_done(inst) {
            st.borrow_mut().inited = true;
        }
        inst.borrow_mut().globals[page.curr_page_slot] = page_value(&st);
        // Each reportextension that extends the request page runs on an instance of its own: the
        // one the run uses when it is the extension that changes the run, so that what a handler
        // writes into the extension's variables is what its triggers read.
        let exts = self.request_page_extension_instances(&page.extensions, &run_ext);
        // A parameters string is loaded after the page's OnInit and before its OnOpenPage: OnInit sets a variable,
        // OnOpenPage and the handler read the seeded value (corpus:"LT AQ Req Page Tests"/Seeded_OnInitSetsControl_HandlerReads,
        // Seeded_OnInitSetsControl_HandlerReads: `OnInit int=5 opt=Alpha;OnOpenPage int=9 opt=Gamma;`).
        st.borrow_mut().request_seed = seed.map(str::to_string);
        st.borrow_mut().ext_instances = exts.clone();
        let Some((hobject, hroutine, hinst)) =
            self.open_page_as(&st, PageMode::Edit, None, Some(UiKind::RequestPage), false)?
        else {
            return unsupported("a request page without a handler");
        };
        self.check_section_variables(&st)?;
        self.source_page_reaches_handler(&st);
        self.request_ok_only_handler(object, hobject, hroutine)?;
        self.request_page_takes_init_caption(inst, &st);
        self.ui_state.page_handler_depth += 1;
        let handled = self.in_request_handler_call(object, want_parameters, |s| {
            s.call(hobject, hroutine, hinst, vec![page_value(&st)])
        });
        self.ui_state.page_handler_depth -= 1;
        if let Err(refused) = self.page_save_error_caught(&handled) {
            self.mark_closed(&st);
            return Err(refused);
        }
        if let Err(e) = handled {
            let open = st.borrow().open;
            if let (Signal::Error(err), true) = (&e, open) {
                let closed = self.close_after_handler_error(&st, err);
                self.mark_closed(&st);
                closed?;
            }
            self.mark_closed(&st);
            return Err(e);
        }
        if st.borrow().open {
            if let Err(e) = self.close_left_open_request_page(&st) {
                if st.borrow().open {
                    self.mark_closed(&st);
                }
                return Err(e);
            }
        }
        let result = st.borrow().result.clone();
        match result.as_deref() {
            Some("OK") => {
                self.refuse_ext_save_values_close(&st, "OK")?;
                if !want_parameters {
                    return Ok((RequestClosed::Ok, None));
                }
                // On a RunRequestPage only `left_open_veto` closes the page as the platform with the result OK.
                // The report then runs first, and its parameters are read after it (`parameters_after_run`).
                if st.borrow().closed_by == Some(ClosedBy::Platform) {
                    return Ok((RequestClosed::Vetoed, None));
                }
                let seeded = seed.is_some_and(|x| !x.is_empty());
                let parameters = self.request_parameters(inst, &exts, object, seeded)?;
                Ok((RequestClosed::Ok, Some(parameters)))
            }
            Some("Cancel") => Ok((RequestClosed::Cancel, None)),
            Some("Preview") => Ok((RequestClosed::Preview, None)),
            Some("Print") => Ok((RequestClosed::Print, None)),
            Some("SaveAsXml" | "SaveAsPdf" | "SaveAsExcel") => Ok((RequestClosed::SavedAsXml, None)),
            other => unsupported(format!("a request page closed with {} (not pinned)", other.describe())),
        }
    }

    /// A handler that returns without OK, Cancel or another close action: the page closes with Cancel, OnQueryClosePage(Cancel)
    /// seeing what the handler set, then OnClosePage; the report does not run, `RunRequestPage` returns '' and a SaveValues page
    /// stores nothing (corpus:"W3 Order Probe"/Run_HandlerLeavesThePageOpen, corpus:"W3 Order Probe"/RunRequestPage_HandlerLeavesThePageOpen
    /// RunRequestPage_HandlerLeavesThePageOpen; corpus:"LT RpT Request Page"/Handler_DoesNotClosePage;
    /// corpus:"LT Y42 Rq Left Open"/RqOpen_SaveValues_NextRunShows_NotProcessing, corpus:"LT Y42 Rq Left Open"/RqOpen_SaveValues_NextRunShows_ProcessingOnly, corpus:"LT Y42 Rq Left Open"/RqOpen_RunRequestPage_SetValue, corpus:"LT Y42 Rq Left Open"/RqOpen_QueryCloseAnswersFalse, corpus:"LT Y42 Rq Left Open"/RqOpen_RunRequestPage_NotProcessing, corpus:"LT Y42 Rq Left Open"/RqOpen_RunRequestPage_NotProcessing_Layout, corpus:"LT Y42 Rq Left Open"/NotProcHandler, corpus:"LT Y42 Rq Left Open"/ProcHandler, al-runner issue 6996). Those pins hold no source table, parts, refused
    /// entries, OnAfterGetCurrRecord or close event subscribers: such a page is refused, but for the pages with a source table
    /// `source_page_left_open_measured` names. Close triggers of an extension run only
    /// on a page `platform_closes_ext_triggers` names (assumption `rpext-request-page-steps`). An OnQueryClosePage that raises
    /// here shows its message and the report runs as after OK where `left_open_query_error` holds (same assumption). An
    /// OnQueryClosePage that answers false runs the report where `left_open_veto` holds (`request_query_close.rs`), else refused.
    /// On a page with a source table nothing the handler set is written at this close (`request_source_table.rs`).
    fn close_left_open_request_page(&mut self, st: &St) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let refuse = |what: &str| {
            unsupported(format!(
                "a request page handler that left the page open, with {what} (not pinned)"
            ))
        };
        self.refuse_ext_save_values_close(st, "a handler that left it open")?;
        let ext_closes = page_of(&self.engine(), st)
            .ext_triggers
            .iter()
            .any(|(n, _, _)| n == "onqueryclosepage" || n == "onclosepage");
        if ext_closes && !self.ext_query_close_served(st) && !self.platform_closes_ext_triggers(st) {
            return refuse("close triggers in a request page extension");
        }
        let source = self.has_source(st);
        if source && !self.source_page_left_open_measured(st) {
            return refuse("a request page with a source table");
        }
        if !st.borrow().parts.is_empty() || !st.borrow().hidden_parts.is_empty() {
            return refuse("a request page with parts");
        }
        if !st.borrow().errors.is_empty() {
            return refuse("a refused entry on the request page");
        }
        if !source && self.declares(st, "onaftergetcurrrecord") {
            return refuse("OnAfterGetCurrRecord on the request page");
        }
        let engine = self.engine();
        if engine.events.is_subscribed(object, "onqueryclosepageevent")
            || engine.events.is_subscribed(object, "onclosepageevent")
        {
            return refuse("subscribers to the request page's close events");
        }
        // Closed as the Cancel action closes it: no SaveValues store.
        st.borrow_mut().close.handler_left_it_open();
        if source {
            // What the handler set stays in Rec and is not written (`source_page_left_open_measured`).
            st.borrow_mut().dirty = false;
        }
        let closed = self.close_with(st, "Cancel", false, true);
        if closed.is_ok() && self.left_open_query_error(st) {
            return Ok(());
        }
        if source && (st.borrow().close.error() || matches!(closed, Err(Signal::Error(_)))) {
            return refuse("a close trigger that raises, on a request page with a source table");
        }
        if ext_closes && st.borrow().close.error() {
            return refuse("an OnQueryClosePage that raises, on a page an extension adds close triggers to");
        }
        closed?;
        // A veto after the handler's own OK or Cancel was vetoed: assumption `request-page-query-close-false-handler`.
        if st.borrow().open && !self.left_open_veto(st) {
            return refuse("an OnQueryClosePage that answers false or raises");
        }
        Ok(())
    }

    /// An AL error the handler does not catch closes the still open request page with Cancel before it leaves the run:
    /// OnQueryClosePage(Cancel), then OnClosePage, and the handler's error is the one raised
    /// (corpus:"LT RpT Request Page"/Defaults_SeenByHandler, corpus:"LT RpT Request Page"/Field_VisibleEditableEnabledCaption, corpus:"LT RpT Request Page"/SetValue_HiddenField). The corpus pins this for a page without a
    /// source table, parts, close triggers of an extension or refused entries; any other shape, an answer of those triggers,
    /// and the page events are not pinned and are refused; of the pages with a source table only the shape
    /// `source_page_row_error_measured` names runs. Close triggers of an extension, and their errors, run on a page
    /// `platform_closes_ext_triggers` names; an error of a close trigger on a page without them is served where
    /// `request_close_error_measured` holds (both assumption `rpext-request-page-steps`). With SaveValues the values are not stored,
    /// as after a Cancel action (corpus:"Page SaveValues Tests"); whether BC stores them here is not pinned, and the
    /// earlier behavior is kept for corpus:"Rpt Multi-Line DataItem View"/GetDemandToReserve_HandlerError_ReachesTheTest.
    fn close_after_handler_error(&mut self, st: &St, err: &al_builtins::native::AlError) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let refuse = |what: &str| unsupported(format!("a request page handler error with {what} (close not pinned)"));
        self.refuse_ext_save_values_close(st, super::open::HANDLER_ERROR)?;
        let ext_closes = page_of(&self.engine(), st)
            .ext_triggers
            .iter()
            .any(|(n, _, _)| n == "onqueryclosepage" || n == "onclosepage");
        if ext_closes && !self.ext_query_close_served(st) && !self.platform_closes_ext_triggers(st) {
            return refuse("close triggers in a request page extension");
        }
        let source = self.has_source(st);
        if source && !self.source_page_row_error_measured(st, err) {
            return refuse("a request page with a source table");
        }
        if !st.borrow().parts.is_empty() {
            return refuse("a request page with parts");
        }
        // One refused entry whose own TestValidation error is the one leaving the handler (the handler did not catch its
        // SetValue) closes the page the same way: OnQueryClosePage(Cancel) sees the variable's old value, then OnClosePage
        // (corpus:"LT RpT Request Page"/RI_HandlerSetValue_OnValidateError_ReachesRun, an OnValidate
        // error; corpus:"LT RpT Request Page"/RI_HandlerSetValue_NotEvaluable_ReachesRun, a value that cannot be evaluated). Two refused entries,
        // an unsaved entry, or another error leaving the handler are not pinned.
        let refused_entry_left = {
            let s = st.borrow();
            match s.errors.as_slice() {
                [] => !s.dirty,
                [(idx, stored)] => {
                    let engine = self.engine();
                    let name = &page_of(&engine, st).controls[*idx].name;
                    !s.dirty
                        && err.code == "TestValidation"
                        && err.message == format!("Validation error for Field: {name},  Message = '{stored}'")
                }
                _ => false,
            }
        };
        if !refused_entry_left {
            return refuse("a refused or unsaved entry on the request page");
        }
        if !source && self.declares(st, "onaftergetcurrrecord") {
            return refuse("OnAfterGetCurrRecord on the request page");
        }
        let engine = self.engine();
        if engine.events.is_subscribed(object, "onqueryclosepageevent")
            || engine.events.is_subscribed(object, "onclosepageevent")
        {
            return refuse("subscribers to the request page's close events");
        }
        // An `Error` of OnQueryClosePage at the handler's own OK or Cancel whose message no handler took ends the handler: the
        // platform asks no second time and runs no OnClosePage (corpus PR 2391 N1_Err_Ext1_ErrorQuery_OK, _Cancel). A handler that
        // caught that error and ends with another one is not measured, also after a later query answered.
        let close = st.borrow().close.clone();
        if ext_closes && (close.query_message_delivered() || close.failed_query_code().is_some()) {
            return match close.failed_query_code().is_some_and(raised_by_error) && close.query_message_raised(err) {
                true => Ok(()),
                false => refuse("an error in OnQueryClosePage"),
            };
        }
        // An error of a close trigger at this close is measured with code Dialog on both sides, the handler's and the trigger's
        // (corpus PR 2966 `*HandlerRaises`); without close triggers of an extension also only at a page no earlier close failed.
        // Of the extension pages only those `platform_closes_ext_triggers` names, not those of `ext_query_close_served`.
        let errors_measured = raised_by_error(&err.code)
            && match ext_closes {
                true => self.platform_closes_ext_triggers(st),
                false => !st.borrow().close.error() && self.request_close_error_measured(st),
            };
        match self.query_close_answer(st, vec![crate::pages::platform_close::action_value("Cancel")]) {
            // OnClosePage does not run (assumption `request-page-query-close-false-handler`).
            Ok(Some(false)) if source || self.handler_error_veto(st, err) => return Ok(()),
            Ok(Some(false)) => return refuse("an OnQueryClosePage that answers false"),
            Ok(_) => {}
            // The handler's error stays the one raised, and no OnClosePage runs (corpus PR 2391 N1_End_HandlerRaises_Ext1QueryRaises).
            // The error of OnQueryClosePage is shown as a message (corpus PR 2966 `*QueryCloseError_HandlerRaises`).
            Err(Signal::Error(e)) if (source || errors_measured) && raised_by_error(&e.code) => {
                if !source {
                    assume(Assumption::RpextRequestPageSteps);
                }
                al_builtins::native::refuse_unpinned_text(&e, "The message shown for an error of OnQueryClosePage")?;
                return match self.ui_message(e.message) {
                    Ok(()) | Err(Signal::Error(_)) => Ok(()),
                    Err(other) => Err(other),
                };
            }
            Err(Signal::Error(_)) => return refuse("an error in OnQueryClosePage"),
            Err(other) => return Err(other),
        }
        match self.page_trigger(st, "onclosepage", vec![]) {
            Ok(_) => Ok(()),
            // The handler's error stays the one raised (corpus PR 2391 N1_End_HandlerRaises_Ext1CloseRaises).
            Err(Signal::Error(e)) if errors_measured && raised_by_error(&e.code) => {
                assume(Assumption::RpextRequestPageSteps);
                Ok(())
            }
            Err(Signal::Error(_)) => refuse("an error in OnClosePage"),
            Err(other) => Err(other),
        }
    }

    /// `TestRequestPage.SaveAsXml(ParametersFileName, ReportDataFileName)` from a request page handler: runs the
    /// report there and then with the page's values, writes the parameters file and the .NET DataSet of the
    /// rows, and closes the page. Pinned by corpus:"Probe RP SaveAsXml"
    /// (a Target = OnPrem app): one run with the request page's filters applied, two files, every later use
    /// of the handler's page raises "The TestPage is not open.". What the parameters file holds between the
    /// parts the corpus asserts is assumed (docs/probes-needed.md).
    pub(super) fn request_save_as_xml(&mut self, st: &St, args: &[Value]) -> Result<Value, Signal> {
        self.require_open(st)?;
        if !self.is_request_page(st) {
            return unsupported("SaveAsXml on a page that is not a request page");
        }
        let (Some(Value::Text(parameters_file)), Some(Value::Text(data_file))) = (args.first(), args.get(1)) else {
            return unsupported("SaveAsXml with file names that are not Text");
        };
        let (parameters_file, data_file) = (parameters_file.clone(), data_file.clone());
        let object = st.borrow().object as usize;
        let inst = st.borrow().instance.clone().expect("open page");
        let schema = self.report_schema_of(&inst)?;
        if let Some(why) = schema.report().save_as_refusal() {
            return unsupported(format!("SaveAsXml of \"{}\": {why}", schema.name()));
        }
        if schema.report().transaction_type.is_some() {
            return unsupported("SaveAsXml of a report that declares a TransactionType (not pinned)");
        }
        // A limit did not cancel this form at the same row counts as the others (`dataset_limit.rs`).
        self.dataset_limit_refuses_output(&schema)?;
        let items = self.item_view_copies(&inst);
        let (written, run) = self.request_page_report_run(st, object, &inst, &schema, (true, None))?;
        let declared = self.data_file_items(&run)?;
        let data = written.finish_data_set(&declared)?;
        let parameters = self.save_as_xml_parameters();
        self.placeholder_files.written(&parameters_file);
        self.placeholder_files.written(&data_file);
        self.host
            .files
            .write(&parameters_file, &parameters)
            .map_err(Signal::unsupported)?;
        self.host.files.write(&data_file, &data).map_err(Signal::unsupported)?;
        st.borrow_mut().result = Some("SaveAsXml".into());
        // SaveValues: the close stores the values of the page and of its extensions; the next run opens with them (al-language-onprem/
        // corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun).
        self.store_page_values(st, false, Some(&items))?;
        self.mark_closed(st);
        Ok(Value::Null)
    }

    /// `TestRequestPage.SaveAsPdf(FileName)` and `SaveAsExcel(FileName)` from a request page handler (ADR-040): for a
    /// report on the allow-list the report runs there and then with the page's values, no output is written, the file
    /// name is marked as pending, and the page is closed as after `SaveAsXml`. `SaveAsPdf` and `SaveAsExcel` of a report whose
    /// default layout gives the format run the same way and write a placeholder (ADR-040 amendments of 2026-11-08 and 2026-11-11). Any other report
    /// stays refused.
    pub(super) fn request_save_as_render(
        &mut self,
        st: &St,
        args: &[Value],
        format: &'static str,
    ) -> Result<Value, Signal> {
        self.require_open(st)?;
        if !self.is_request_page(st) {
            return unsupported(format!("SaveAs{format} on a page that is not a request page"));
        }
        let name = match args.first() {
            Some(Value::Text(t) | Value::Code(t)) => t.to_string(),
            _ => return unsupported(format!("SaveAs{format} with a file name that is not Text")),
        };
        let object = st.borrow().object as usize;
        let inst = st.borrow().instance.clone().expect("open page");
        let schema = self.report_schema_of(&inst)?;
        // ADR-040 amendments of 2026-11-08 and 2026-11-11: a format the default layout gives writes a placeholder
        // (`report_save`).
        let target = crate::reports::SaveTarget::File(name);
        // `None`: the ADR-040 allow-list's answer, run and write nothing.
        let placeholder = {
            use crate::report_save::{AnswerForm, BeforeRun, Call};
            let Some(f) = crate::report_placeholder::Format::from_name(format) else {
                return unsupported(format!("SaveAs{format} of \"{}\"", schema.name()));
            };
            match self.save_before_run(&schema, f, (&target, Call::Other), AnswerForm::None, false)? {
                BeforeRun::Run(plan) => Some(crate::report_placeholder::SaveOutput::Rendered(Box::new(plan))),
                BeforeRun::Discard => None,
                // No row of the request page's form answers before the run (`report_save` test
                // `report_save_the_request_page_form_answers_only_after_a_run`).
                BeforeRun::Dataset | BeforeRun::False(_) => unreachable!("a request page save answers after its run"),
            }
        };
        // What the handler sees of a layout without a file, or of a processing-only report, is not pinned here.
        let report = schema.report();
        if report.layout_file_missing || report.processing_only {
            return unsupported(format!(
                "SaveAs{format} of \"{}\", which has no layout file or is processing-only (what the handler sees is not pinned)",
                schema.name()
            ));
        }
        if let Some(why) = report.save_as_refusal() {
            return unsupported(format!("SaveAs{format} of \"{}\": {why}", schema.name()));
        }
        if report.transaction_type.is_some() {
            return unsupported(format!(
                "SaveAs{format} of a report that declares a TransactionType (not pinned)"
            ));
        }
        let (written, _) = self.request_page_report_run(st, object, &inst, &schema, (false, placeholder.as_ref()))?;
        // The dataset is built to run the triggers and dropped.
        let rows = written.rows;
        drop(written);
        let output = placeholder.unwrap_or(crate::report_placeholder::SaveOutput::Discard);
        self.write_save_output(target, output, &schema, &[], rows, None)?;
        st.borrow_mut().result = Some(format!("SaveAs{format}"));
        self.mark_closed(st);
        Ok(Value::Null)
    }

    /// Runs the report of the open request page there and then, with the page's values: the part of `SaveAsXml`,
    /// `SaveAsPdf` and `SaveAsExcel` they share. Gives the dataset the run wrote. `xml`: the save is `SaveAsXml`;
    /// `output`: what another save writes.
    fn request_page_report_run(
        &mut self,
        st: &St,
        object: usize,
        inst: &Inst,
        schema: &crate::reports::Schema,
        (xml, output): (bool, Option<&crate::report_placeholder::SaveOutput>),
    ) -> Result<(crate::dataset::Dataset, crate::reports::Run), Signal> {
        self.admit_start(object, crate::reports::dependency_items::Start::Other)?;
        // On the instance `report_prepare` made for each, also one that adds nothing to the request page.
        let on_page: Vec<usize> = st.borrow().ext_instances.iter().map(|(e, _)| *e).collect();
        let ext = self.request_page_extensions(inst, &schema.report().extensions, &on_page);
        let run = self.report_run_for(object, inst, ext, true);
        let layout = self.layout_evaluates_once(output, schema, xml)?;
        let evaluations = crate::reports::format_evaluations(true, xml, layout.once);
        let fresh = crate::dataset::Dataset::for_request_page(evaluations);
        let outer = self.report.dataset.replace(fresh);
        self.keep_render_plan(output);
        let ran = self.report_after_page(&run, schema);
        let written = std::mem::replace(&mut self.report.dataset, outer);
        match ran {
            Ok(true) => {}
            Ok(false) => return unsupported("CurrReport.Quit during a SaveAsXml (not pinned)"),
            Err(Signal::Error(e)) => return Err(self.request_page_save_error(e, schema, xml, (output, layout))),
            Err(other) => return Err(other),
        }
        Ok((written.expect("a request page run has a dataset"), run))
    }

    /// The parameters file of `SaveAsXml`: a byte order mark, then `ArrayOfReportParameter` with the user id
    /// and the execution time. LF line ends, none after the last element; each parameter name is followed by a
    /// fixed 32 digit GUID; the execution time has seven fraction digits and `+00:00`
    /// (al-language-onprem/reports/TestRequestPageSaveAsXmlContracts.al:SaveAsXml_ParametersFile_RawForm).
    fn save_as_xml_parameters(&self) -> Vec<u8> {
        let ms = self.now_millis();
        let day = ms.div_euclid(86_400_000) + i64::from(al_builtins::format::day_from_civil(1970, 1, 1));
        let (y, mo, d) = al_builtins::format::civil_from_day(day as i32);
        let in_day = ms.rem_euclid(86_400_000);
        let time = format!(
            "{y:04}-{mo:02}-{d:02}T{:02}:{:02}:{:02}.{:03}0000+00:00",
            in_day / 3_600_000,
            in_day / 60_000 % 60,
            in_day / 1000 % 60,
            in_day % 1000
        );
        let one = |name: &str, value: &str| {
            format!(
                "  <ReportParameter>\r\n    <Name>{name}</Name>\r\n    <Values>\r\n      <string>{value}</string>\r\n    </Values>\r\n    <Visible>true</Visible>\r\n  </ReportParameter>\r\n"
            )
        };
        let text = format!(
            "<?xml version=\"1.0\" encoding=\"utf-8\"?>\r\n<ArrayOfReportParameter xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xmlns:xsd=\"http://www.w3.org/2001/XMLSchema\">\r\n{}{}</ArrayOfReportParameter>",
            one(
                "NavUserIdAE6AEB42076449B78A3E78A5EE366751",
                &xml_escape(&self.host.identity.user_id())
            ),
            one("ExecutionTime7587CE19257C4965B7E6066BDFF21EE3", &time)
        );
        let mut bytes = vec![0xEF, 0xBB, 0xBF];
        bytes.extend_from_slice(text.as_bytes());
        bytes
    }

    /// A request page with `ShowFilter = false` hides the filters of its data items. What a TestRequestPage or
    /// `RunRequestPage` then does with them is not pinned by the corpus (docs/probes-needed.md).
    fn require_filters_shown(&self, object: usize) -> Result<(), Signal> {
        let hidden = self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("ShowFilter") && v.trim().eq_ignore_ascii_case("false"));
        if hidden {
            return unsupported("a data item of a request page with ShowFilter = false (not pinned)");
        }
        Ok(())
    }

    /// The record of data item control `idx` of the open request page.
    fn request_item_record(&self, st: &St, idx: usize) -> Result<Rec, Signal> {
        let engine = self.engine();
        let ir::Binding::Var(slot) = page_of(&engine, st).controls[idx].binding else {
            return unsupported("a data item control without a record");
        };
        let inst = st.borrow().instance.clone().expect("open page");
        let v = inst.borrow().globals[slot].clone();
        match v {
            Value::Record(r) => Ok(r),
            other => unsupported(format!("a data item control holding {}", other.describe())),
        }
    }

    /// The methods of a data item of the request page (`TestFilter`): they read and write the
    /// filters of the item's record, in the user filter group 0, as the page's `Filter` does
    /// (corpus:"Test Report RunRequestPage": `RequestPage.Rows.SetFilter("Entry No.", '1')` reaches
    /// the parameters). Nothing here moves a row: a request page has none.
    pub(super) fn request_item_op(
        &mut self,
        method: PageOp,
        st: &St,
        idx: usize,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.require_filters_shown(st.borrow().object as usize)?;
        let rec = self.request_item_record(st, idx)?;
        let table = self.table(&rec)?;
        let field_arg = |i: usize| match args.get(i) {
            Some(Value::Integer(p)) => Ok(*p as usize),
            other => unsupported(format!("TestFilter field argument {}", other.describe())),
        };
        match method {
            PageOp::TestFilterSetFilter => {
                let pos = field_arg(0)?;
                let text = match args.get(1) {
                    Some(Value::Text(t) | Value::Code(t)) => t.clone(),
                    other => return unsupported(format!("TestFilter.SetFilter with {}", other.describe())),
                };
                let ty = table.fields[pos].ty.clone();
                // An empty text takes the filter off the field: GetFilter reads empty and the report runs unfiltered
                // (corpus:"LT AO TestPage Probes"/RequestPage_SetFilterEmpty, RequestPage_SetFilterEmpty).
                if text.is_empty() {
                    rec.borrow_mut().filters.retain(|f| !(f.field == pos && f.group == 0));
                    return Ok(Value::Null);
                }
                // A text of spaces leaves GetFilter on the request page at the old filter while the report runs unfiltered
                // (corpus:"LT AO TestPage Probes"/RequestPage_SetFilterSpace, corpus:"LT AO TestPage Probes"/SF_RequestPage_SetFilterTwoSpaces): the page does not
                // keep a filter apart from the one the report gets, so it is refused.
                if text.trim().is_empty() {
                    return unsupported(
                        "TestRequestPage filter SetFilter with a text of spaces (BC keeps GetFilter at the old filter while the \
                         report runs unfiltered; this runtime keeps one filter for both)",
                    );
                }
                let expr = self
                    .parse_filter_text(&text, &ty)
                    .map_err(|e| Signal::unsupported(format!("TestFilter.SetFilter: {e}")))?;
                let mut r = rec.borrow_mut();
                match r.filters.iter().position(|f| f.field == pos && f.group == 0) {
                    Some(i) => r.filters[i].expr = expr,
                    None => r.filters.push(FieldFilter {
                        equal_ends: None,
                        lang: al_builtins::filter::filter_language(),
                        field: pos,
                        expr,
                        group: 0,
                    }),
                }
                Ok(Value::Null)
            }
            PageOp::TestFilterGetFilter => {
                let pos = field_arg(0)?;
                // A field the caller's SetTableView filtered keeps showing that filter on the page, also after the handler's
                // SetFilter on it; the run reads the handler's filter (corpus:"LT RpT Filters"/SetTableView_AndRequestFilter_Combined
                // SetTableView_AndRequestFilter_Combined: `handler after grp=[2] id=[1..3]`, then `pre filters=[Id: >=3, ...]`).
                // Pinned for a group 0 range filter on a field of the item's RequestFilterFields; nothing else is generalized.
                let view_text = self.report.view_filters_of(&rec).and_then(|v| {
                    v.iter()
                        .find(|(f, g, _)| *f == pos && *g == 0)
                        .map(|(_, _, t)| t.clone())
                });
                if let Some(text) = view_text {
                    let current = {
                        let f = rec
                            .borrow()
                            .filters
                            .iter()
                            .find(|f| f.field == pos && f.group == 0)
                            .cloned();
                        match f {
                            Some(f) => Some(self.filter_text(&f.expr)?),
                            None => None,
                        }
                    };
                    if current.as_deref() == Some(text.as_str()) {
                        return Ok(Value::Text(text.into()));
                    }
                    // The handler changed the field. Only a range view on a RequestFilterFields field is pinned.
                    let name = table.fields[pos].name.clone();
                    let engine = self.engine();
                    let in_request_fields = engine.program.objects[st.borrow().object as usize]
                        .report
                        .as_ref()
                        .is_some_and(|r| {
                            r.items.iter().any(|i| {
                                i.table == Some(rec.borrow().table as usize)
                                    && i.request_filter_fields.as_deref().is_some_and(|l| {
                                        l.split(',')
                                            .any(|n| n.trim().trim_matches('"').eq_ignore_ascii_case(&name))
                                    })
                            })
                        });
                    let range = text.contains("..") && text.chars().all(|c| c.is_ascii_digit() || c == '.');
                    if in_request_fields && range {
                        return Ok(Value::Text(text.into()));
                    }
                    return unsupported(format!(
                        "TestFilter.GetFilter of field '{name}' after the handler changed a SetTableView filter (only a numeric range on a RequestFilterFields field is pinned)"
                    ));
                }
                let first = rec.borrow().filters.iter().find(|f| f.field == pos).cloned();
                match first {
                    Some(f) => Ok(Value::Text(self.filter_text(&f.expr)?.into())),
                    None => Ok(Value::Text(String::new().into())),
                }
            }
            other => unsupported(format!("{other} on a data item of a request page (not pinned)")),
        }
    }

    /// `Invoke` of an action of the request page. BC's test client does not find it: the error
    /// names the action by an id the compiler derives from the report id and the action name
    /// (corpus:"Test Report ReqPage Action"/RequestPageAction_Invoke_IsNotFoundOnThePage_AndOnActionDoesNotRun
    /// and the two tests after it), and no trigger runs. `Visible` and `Enabled` raise the same error
    /// (corpus:"W3 Action Probe"/Actions_InvokeVisibleEnabled_AndTheRunAfterwards).
    pub(super) fn request_action_not_found(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let c = &page_of(&engine, st).controls[idx];
        let Some(id) = o.id else {
            return unsupported("an action of a request page of a report without an id");
        };
        let message = format!(
            "The action with ID = {} is not found on the page.",
            action_id(id, &c.name)
        );
        // The code is TestActionNotFound for an action declared `Enabled = false` or `Visible = false` (corpus:"LT AQ Req Page Tests"/Actions_DisabledAndHidden_Invoke, corpus:"LT AQ Req Page Tests"/ActionsHandler,
        // Actions_DisabledAndHidden_Invoke) and for a visible, enabled one (corpus:"LT Y86 Caption Tests"
        // Y86_Caption_OnActionSets `invoke=TestActionNotFound`).
        let code = "TestActionNotFound".to_string();
        Err(Signal::Error(Box::new(al_builtins::native::AlError {
            message,
            code,
            ..Default::default()
        })))
    }

    /// The text of a value in a parameters text: a Boolean as `true`/`false`, an Option or Enum as its ordinal, anything
    /// else formatted (corpus:"W3 Params Probe"/RunRequestPage_Defaults_OptionsAndDataItems, corpus:"W3 Params Probe"/RunRequestPage_Values_OptionsOfEveryType).
    fn request_option_text(&self, v: &Value) -> Result<String, Signal> {
        Ok(match v {
            Value::Boolean(b) => b.to_string(),
            // An option travels as its ordinal.
            Value::Option(n, _) | Value::Enum(_, n) => n.to_string(),
            other => al_builtins::format::try_format(other, 0, 9, self).map_err(Signal::unsupported)?,
        })
    }

    /// The parameters of the request page as BC returns them from `RunRequestPage`: the report's
    /// options (the controls bound to variables) and the view of every data item.
    /// `seeded`: the page opened with a parameters text. The text after `RequestClosed::Vetoed` is
    /// `reports/parameters_after_run.rs`.
    fn request_parameters(
        &mut self,
        inst: &Inst,
        exts: &[(usize, Inst)],
        object: usize,
        seeded: bool,
    ) -> Result<String, Signal> {
        let engine = self.engine();
        let o = &engine.program.objects[object];
        let page = o.page.as_ref().expect("a request page");
        let mut options = String::new();
        let mut items = String::new();
        // The base report's controls come first, then each report extension's, whatever place the extension gave them on the
        // page: an `addfirst(Content)` control is written after the base's (corpus:"LT OR RpExt Own Record"/RunRequestPage_OwnRecordControls_ParametersText
        // `BaseVal` before `Params."Per Zone"`, corpus PR 1202; corpus:"W3 RpExt Probe"/RunRequestPage_ParametersText_ListsExtensionControls `OwnVal` of the first extension before `Own2` of the second).
        let mut ordered: Vec<&ir::Control> = page.controls.iter().collect();
        ordered.sort_by_key(|c| {
            c.owner
                .map(|e| exts.iter().position(|(o, _)| *o == e).map_or(usize::MAX, |p| p + 1))
                .unwrap_or(0)
        });
        let mut base_written = std::collections::HashSet::new();
        for c in ordered {
            match (&c.kind, &c.binding) {
                // A control of a reportextension on a variable of the base report that the base's own control shows too: the
                // variable is in the text once (W3RpExtRequestPage.al Bind_RunRequestPage_ParametersText_AllBindings). With no
                // base control on the variable it carries no mirror mark and is written under the variable's name, after the
                // base's controls (:289 `HiddenText` after `MainVal`).
                // With no base control and no extension control that writes it, what BC writes is not pinned; nor after a
                // parameters text on a pair marked `ir::EXT_MIRROR_SEED_MAIN` (al-sema `ext_mirror`): main's refusal.
                (ir::ControlKind::Field, ir::Binding::BaseVar(_))
                    if unshown_drop(page, c) || (seeded && unmeasured_seed(c)) =>
                {
                    return unsupported(format!(
                        "the parameters text for request page control {} of a report extension on a variable of the base report that no control of the base shows (not pinned)",
                        c.name
                    ));
                }
                (ir::ControlKind::Field, ir::Binding::BaseVar(_)) if mirror_mark(c).is_some() => {}
                // Two controls of one extension on such a variable: the variable is in the text once (assumption
                // `ext-request-control-unshown-base-variable`).
                (ir::ControlKind::Field, ir::Binding::BaseVar(slot)) if !base_written.insert(*slot) => {}
                (ir::ControlKind::Field, b) if b.var_slot(c.owner).is_some() => {
                    let (slot, who) = b.var_slot(c.owner).expect("a variable binding");
                    let owner = owner_inst(inst, exts, who);
                    let global = engine.program.objects[who.unwrap_or(object)].globals.get(slot);
                    let v = owner.borrow().globals[slot].clone();
                    let text = self.request_option_text(&v)?;
                    // The parameter carries the name of the variable, not of the control (corpus:"PA Report Contracts":
                    // RunRequestPage_ParametersText: control OptName shows variable NameValue).
                    let var_name = global.map_or(c.name.as_str(), super::request_binding::parameter_name);
                    options.push_str(&option_field(var_name, &text));
                }
                (ir::ControlKind::DataItem, ir::Binding::Var(slot)) => {
                    // ShowFilter = false still writes the data item with its view (corpus:"PA Report Contracts":
                    // RequestPage_ShowFilterFalse); only the item's filter methods stay refused.
                    let rec = match inst.borrow().globals[*slot].clone() {
                        Value::Record(r) => r,
                        other => {
                            return unsupported(format!(
                                "data item {} holds {other}",
                                c.name,
                                other = other.describe()
                            ));
                        }
                    };
                    let view = self.parameter_view(&rec)?;
                    items.push_str(&data_item_element(&c.name, &view));
                }
                // A field of the request page's SourceTable is not in the text
                // (corpus:"Probe RPS Source Table"/RunRequestPage_RequestPageRecIsUnfiltered).
                (ir::ControlKind::Field, ir::Binding::Field(_)) => {}
                // A field bound to a place written as an expression (`BufArr[1].Name`): named by its source as written
                // (`request_expr_params`).
                (ir::ControlKind::Field, ir::Binding::Expr(_)) => {
                    let (name, read, _, who) = self.request_expr_place(object, c)?;
                    let v = match who {
                        None => self.request_expr_read(object, inst, read)?,
                        Some(e) => self.request_expr_read(e, &owner_inst(inst, exts, Some(e)), read)?,
                    };
                    let text = self.request_option_text(&v)?;
                    options.push_str(&option_field(&name, &text));
                }
                // Any other field (another expression, a label) and a data item that holds no record of its own: what BC
                // writes is not pinned (al-runner issue 6960). Refused rather than left out of the text.
                (ir::ControlKind::Field | ir::ControlKind::DataItem, _) => {
                    return unsupported(format!(
                        "the parameters text for request page control {} with this binding (not pinned)",
                        c.name
                    ));
                }
                _ => {}
            }
        }
        // A page with no option control has no `Options` element
        // (corpus:"Probe RPS Source Table"/RunRequestPage_RequestPageRecIsUnfiltered).
        let options = if options.is_empty() {
            String::new()
        } else {
            format!("<Options>{options}</Options>")
        };
        // A report without data items has no `DataItems` element (reports/Y14ReportSubstitute.al:225, :276, corpus
        // master). Without options as well the text is not pinned by a test.
        let items = if items.is_empty() {
            if options.is_empty() {
                return unsupported("the parameters of a report with no option and no data item (not pinned)");
            }
            String::new()
        } else {
            format!("<DataItems>{items}</DataItems>")
        };
        Ok(parameters_element(o, &format!("{options}{items}")))
    }

    /// Loads a parameters string into the request page before it opens: the report's options and
    /// the view of every data item. Understood: the text this runtime hands out (its own `RunRequestPage` result), a root
    /// without name and id holding Options (`request_options::bare_root_options`), and the error of a string without the XML
    /// declaration (`request_options::no_declaration_error`). A string in another form is refused
    /// (corpus:"Test Report Inst RunReqPage"/TestReport_InstanceRunRequestPage_SeededWithParameters_StillRunsTheHandler
    /// pins only that the handler still runs and its own filter comes back).
    pub(crate) fn apply_request_parameters(
        &mut self,
        inst: &Inst,
        exts: &[(usize, Inst)],
        object: usize,
        xml: &str,
        call: ParamsCall,
    ) -> Result<(), Signal> {
        let written = super::request_options::written_bare_root(xml, call);
        let xml = written.as_deref().unwrap_or(xml);
        let engine = self.engine();
        let o = &engine.program.objects[object];
        let page = o.page.as_ref().expect("a request page");
        let head = format!(
            "{PARAMETERS_DECLARATION}<ReportParameters name=\"{}\" id=\"{}\">",
            xml_escape(&o.name),
            o.id.map_or(String::new(), |i| i.to_string())
        );
        // The parameters of another report (a SubstituteReport subscriber swapped the report the call named): nothing of them
        // reaches this page, its values stay as they are (reports/Y14ReportSubstitute.al:389 Execute_SaveAs_Swap
        // `execute xmlA` -> `B-pre()`, corpus master; corpus:"W3 Params Probe"/RunRequestPage_SeededWithTextOfAnotherReport
        // RunRequestPage_SeededWithTextOfAnotherReport `opt=Alpha`).
        if xml.ends_with("</ReportParameters>") && !xml.starts_with(&head) {
            let other = xml
                .strip_prefix(PARAMETERS_DECLARATION)
                .and_then(|r| r.strip_prefix("<ReportParameters name=\""))
                .and_then(|r| r.split_once("\" id=\""))
                .and_then(|(_, r)| r.split_once('"'))
                .and_then(|(id, _)| id.parse::<u32>().ok());
            if let Some(other) = other {
                if Some(other) != o.id
                    && engine
                        .program
                        .objects
                        .heads()
                        .iter()
                        .any(|x| x.is_kind(ir::ObjKind::Report) && x.id == Some(other))
                {
                    return Ok(());
                }
            }
        }
        // A root element with no content keeps every value (corpus:"LT Y68 SC Tests"/Q1_Execute_SelfClosing_OptionsAndRoot, corpus:"LT Y68 SC Tests"/DataXml `root self-closing`).
        if head.strip_suffix("\">").is_some_and(|h| xml == format!("{h}\" />")) {
            return Ok(());
        }
        let bare = super::request_options::bare_root_options(xml, call);
        let options = match bare {
            Some(Err(why)) => return unsupported(why),
            Some(Ok(options)) => options,
            None if !xml.starts_with(PARAMETERS_DECLARATION) => {
                return Err(super::request_options::no_declaration_error(xml, call).unwrap_or_else(Signal::unsupported));
            }
            None if !xml.starts_with(&head) || !xml.ends_with("</ReportParameters>") => {
                return unsupported(
                    "a parameters string this runtime did not produce for this report (its format is not pinned)",
                );
            }
            None => xml
                .split("<Options>")
                .nth(1)
                .and_then(|r| r.split("</Options>").next())
                .unwrap_or(""),
        };
        for (name, text) in super::request_options::option_fields(options).or_else(unsupported)? {
            // A control bound to a place written as an expression, named by its source (`request_expr_params`).
            let expr = page.controls.iter().find(|c| {
                c.kind == ir::ControlKind::Field
                    && matches!(c.binding, ir::Binding::Expr(_))
                    && c.source_text.as_deref() == Some(name.as_str())
            });
            if let Some(c) = expr {
                let (_, read, write, who) = self.request_expr_place(object, c)?;
                match who {
                    None => self.request_expr_write(object, inst, &name, &text, (read, write))?,
                    // A field of the extension's own record variable (`request_expr_params`); a field of a data item is
                    // not pinned.
                    Some(e) if !super::request_expr_params::names_data_item(page, c) => {
                        self.request_expr_write(e, &owner_inst(inst, exts, Some(e)), &name, &text, (read, write))?
                    }
                    Some(_) => {
                        return unsupported(format!(
                            "a parameters text that sets the control {} of a report extension bound to a field of a data item (not pinned)",
                            c.name
                        ));
                    }
                }
                continue;
            }
            if super::request_expr_params::ignored_extension_name(page, &name) {
                continue;
            }
            let Some(c) = page.controls.iter().find(|c| {
                c.kind == ir::ControlKind::Field
                    && c.binding.var_slot(c.owner).is_some_and(|(slot, who)| {
                        engine.program.objects[who.unwrap_or(object)]
                            .globals
                            .get(slot)
                            .is_some_and(|g| super::request_binding::parameter_name(g) == name)
                    })
            }) else {
                // Looked up after the variables: a control named like its variable is seeded by that name, both controls
                // show it (corpus PR 1937 ReportExtRequestPageMixedMirrorMore.al :1254-:1711; al-sema `ext_mirror`).
                if dead_ext_control_named(page, &name) {
                    continue;
                }
                let skip = match call.unknown_field(bare.is_some()) {
                    UnknownField::Skip => true,
                    UnknownField::SkipUnlessExtension => !names_extension_member(&engine, object, &name),
                    UnknownField::SkipIfNowhere => {
                        !names_own_member(&engine, object, &name) && !names_extension_member(&engine, object, &name)
                    }
                    UnknownField::Refuse => false,
                };
                if skip {
                    continue;
                }
                return unsupported(format!(
                    "a parameter for the variable {name}, which no control of the request page shows"
                ));
            };
            let Some((slot, who)) = c.binding.var_slot(c.owner) else {
                return unsupported(format!("a parameter for the control {name}, which shows no variable"));
            };
            let owner = owner_inst(inst, exts, who);
            let current = owner.borrow().globals[slot].clone();
            let value = self.request_option_value(&name, &text, &current)?;
            owner.borrow_mut().globals[slot] = value;
        }
        let items = xml
            .split("<DataItems>")
            .nth(1)
            .and_then(|r| r.split("</DataItems>").next())
            .unwrap_or("");
        for (name, view) in named_elements(items, "DataItem") {
            let Some(c) = page
                .controls
                .iter()
                .find(|c| c.kind == ir::ControlKind::DataItem && c.name == name)
            else {
                // An Execute skips a data item name the report does not have (corpus master, corpus PR 886:
                // corpus:"LT Y7 Exec Params Twice Views"/Y7_Execute_DataItemView_Forms `unknown data item name`).
                if call.skips_unknown_data_item() {
                    continue;
                }
                return unsupported(format!(
                    "a parameter for the data item {name}, which the request page does not have"
                ));
            };
            if !call.applies_hidden_view() {
                self.require_filters_shown(object)?;
            }
            let ir::Binding::Var(slot) = c.binding else { continue };
            let Value::Record(rec) = inst.borrow().globals[slot].clone() else {
                continue;
            };
            let before = crate::records::View::of(&rec.borrow());
            self.apply_parameter_view(&rec, &view)?;
            self.parameter_view_applied(inst, &rec, before);
        }
        Ok(())
    }

    /// `Report.RunRequestPage(Id, Parameters)` loads the parameters string after the request page's OnInit
    /// (corpus:"LT AQ Req Page Tests"/Seeded_OnInitSetsControl_HandlerReads pins it for a control value only). On a report with an OnInit or OnInitReport
    /// trigger, a data item view in the string that differs from the view the item has at that point is refused: whether
    /// it replaces or adds to a view those triggers set, and what they read of it, is not pinned.
    pub(crate) fn refuse_seeded_view_after_init(
        &mut self,
        inst: &Inst,
        object: usize,
        xml: &str,
    ) -> Result<(), Signal> {
        let engine = self.engine();
        let o = &engine.program.objects[object];
        let page = o.page.as_ref().expect("a request page");
        let on_init = |p: &ir::Page| p.triggers.iter().any(|(n, _)| n == "oninit");
        let has_init = on_init(page)
            || o.report.as_ref().is_some_and(|r| r.on_init.is_some())
            || page
                .extensions
                .iter()
                .any(|&e| engine.program.objects[e].page.as_ref().is_some_and(on_init));
        if !has_init {
            return Ok(());
        }
        let items = xml
            .split("<DataItems>")
            .nth(1)
            .and_then(|r| r.split("</DataItems>").next())
            .unwrap_or("");
        for (name, view) in named_elements(items, "DataItem") {
            let Some(c) = page
                .controls
                .iter()
                .find(|c| c.kind == ir::ControlKind::DataItem && c.name == name)
            else {
                continue;
            };
            let ir::Binding::Var(slot) = c.binding else { continue };
            let Value::Record(rec) = inst.borrow().globals[slot].clone() else {
                continue;
            };
            if self.parameter_view(&rec)?.trim() != view.trim() {
                return unsupported(format!(
                    "a view for the data item {name} in the parameters of RunRequestPage, on a report with OnInit or OnInitReport (whether it replaces the view those triggers set is not pinned)"
                ));
            }
        }
        Ok(())
    }

    /// The inverse of `parameter_view`.
    pub(crate) fn apply_parameter_view(&mut self, rec: &Rec, view: &str) -> Result<(), Signal> {
        let t = self.table(rec)?;
        let by_id = |text: &str| {
            text.trim()
                .strip_prefix("Field")
                .and_then(|n| n.parse::<u32>().ok())
                .and_then(|id| t.fields.iter().position(|f| f.id == id))
        };
        let mut rest = view.trim();
        let mut key = None;
        let mut ascending = true;
        let mut filters = Vec::new();
        while !rest.is_empty() {
            let Some(open) = rest.find('(') else {
                return unsupported(format!("a view this runtime did not write: {view}"));
            };
            let word = rest[..open].trim().to_ascii_uppercase();
            let mut depth = 0usize;
            let mut close = None;
            for (i, c) in rest[open..].char_indices() {
                match c {
                    '(' => depth += 1,
                    ')' => {
                        depth -= 1;
                        if depth == 0 {
                            close = Some(open + i);
                            break;
                        }
                    }
                    _ => {}
                }
            }
            let Some(close) = close else {
                return unsupported(format!("a view this runtime did not write: {view}"));
            };
            let inner = &rest[open + 1..close];
            match word.as_str() {
                "VERSION" => {}
                "SORTING" => {
                    let wanted: Option<Vec<usize>> = inner.split(',').map(by_id).collect();
                    key = wanted.and_then(|w| self.first_key_starting_with(t.object, &t.keys, &w));
                    if key.is_none() {
                        return unsupported(format!("a view with a sorting no key has: {view}"));
                    }
                }
                "ORDER" => ascending = !inner.trim().eq_ignore_ascii_case("descending"),
                "WHERE" => {
                    for cond in split_conditions(inner) {
                        let Some((field, filter)) = cond.split_once("=1(") else {
                            return unsupported(format!("a view condition this runtime did not write: {cond}"));
                        };
                        let (Some(pos), Some(text)) = (by_id(field), filter.strip_suffix(')')) else {
                            return unsupported(format!("a view condition this runtime did not write: {cond}"));
                        };
                        let ty = t.fields[pos].ty.clone();
                        let expr = self
                            .parse_filter_text(text, &ty)
                            .map_err(|e| Signal::unsupported(format!("a parameter filter: {e}")))?;
                        filters.push(FieldFilter {
                            equal_ends: None,
                            lang: al_builtins::filter::filter_language(),
                            field: pos,
                            expr,
                            group: 0,
                        });
                    }
                }
                other => return unsupported(format!("a view part {other} this runtime did not write")),
            }
            rest = rest[close + 1..].trim();
        }
        let mut r = rec.borrow_mut();
        r.filters.retain(|f| f.group != 0);
        r.filters.extend(filters);
        r.key = key.unwrap_or(0);
        r.ascending = ascending;
        Ok(())
    }

    /// A record's view the way the parameters spell it: field numbers, not captions, and each
    /// filter as `<n>(<filter>)` (the corpus pins `WHERE(Field1=1(1))` for `SetFilter("Entry No.",
    /// '1')`: corpus:"Test Report RunRequestPage"/TestReport_RunRequestPage_RunsTheHandlerAndReturnsTheFilterItSet). A descending view is `ORDER(1)` and a Boolean
    /// filter on Yes is `1` (corpus:"W3 Params Probe"/RunRequestPage_Defaults_OptionsAndDataItems, corpus:"W3 Params Probe"/RunRequestPage_FilterForms_DataItems). Only the filters the page holds
    /// in filter group 0 are written: those of the item's DataItemTableView are not
    /// (corpus:"W3 SaveRun Probe"/SaveAs_ParametersFromRequestPage_AgainstTheTableView). The leading `VERSION(1)` and the key clause are docs/probes-needed.md.
    /// Not pinned, and refused: a filter in another group, a Boolean filter on No, a direction per key field.
    pub(crate) fn parameter_view(&mut self, rec: &Rec) -> Result<String, Signal> {
        let t = self.table(rec)?;
        let (key, ascending, field_descending, mut filters) = {
            let r = rec.borrow();
            (r.key, r.ascending, r.field_descending, r.filters.clone())
        };
        if field_descending != 0 {
            return unsupported(
                "a data item view with a direction per key field in the request page parameters (not pinned)",
            );
        }
        filters.retain(|f| f.group != crate::reports::ITEM_VIEW_GROUP);
        if filters.iter().any(|f| f.group != 0) {
            return unsupported(
                "a data item filter in a filter group other than 0 in the request page parameters (not pinned)",
            );
        }
        filters.sort_by_key(|f| f.field);
        let field = |pos: usize| format!("Field{}", t.fields[pos].id);
        let mut out = format!(
            "VERSION(1) SORTING({})",
            t.keys[key].iter().map(|&p| field(p)).collect::<Vec<_>>().join(",")
        );
        if !ascending {
            out.push_str(" ORDER(1)");
        }
        if !filters.is_empty() {
            let mut parts = Vec::new();
            for f in &filters {
                let expr = boolean_as_number(&f.expr)?;
                parts.push(format!("{}=1({})", field(f.field), self.filter_text(&expr)?));
            }
            out.push_str(&format!(" WHERE({})", parts.join(",")));
        }
        Ok(out)
    }
}

/// `e` with a Boolean Yes written as `1` (corpus:"W3 Params Probe"/RunRequestPage_FilterForms_DataItems `Field4=1(1)` for `SetFilter(Flag, 'Yes')`).
/// No is not pinned and refused.
fn boolean_as_number(e: &FilterExpr) -> Result<FilterExpr, Signal> {
    let map = |v: &Value| -> Result<Value, Signal> {
        match v {
            Value::Boolean(true) => Ok(Value::Integer(1)),
            Value::Boolean(false) => unsupported("a Boolean filter on No in the request page parameters (not pinned)"),
            other => Ok(other.clone()),
        }
    };
    let opt = |v: &Option<Value>| -> Result<Option<Value>, Signal> { v.as_ref().map(map).transpose() };
    Ok(match e {
        FilterExpr::Range(a, b) => FilterExpr::Range(opt(a)?, opt(b)?),
        FilterExpr::Eq(v) => FilterExpr::Eq(map(v)?),
        FilterExpr::RangeSame(v) => FilterExpr::RangeSame(map(v)?),
        FilterExpr::Ne(v) => FilterExpr::Ne(map(v)?),
        FilterExpr::Lt(v) => FilterExpr::Lt(map(v)?),
        FilterExpr::Le(v) => FilterExpr::Le(map(v)?),
        FilterExpr::Gt(v) => FilterExpr::Gt(map(v)?),
        FilterExpr::Ge(v) => FilterExpr::Ge(map(v)?),
        FilterExpr::Or(xs) => FilterExpr::Or(xs.iter().map(boolean_as_number).collect::<Result<_, _>>()?),
        FilterExpr::And(xs) => FilterExpr::And(xs.iter().map(boolean_as_number).collect::<Result<_, _>>()?),
        other => other.clone(),
    })
}

/// The instance that holds the variables of a control: the report's, or its extension's.
fn owner_inst(report: &Inst, exts: &[(usize, Inst)], owner: Option<usize>) -> Inst {
    match owner {
        None => report.clone(),
        Some(e) => exts
            .iter()
            .find(|(o, _)| *o == e)
            .map(|(_, i)| i.clone())
            .expect("an extension of the request page has an instance"),
    }
}

/// The data item views of a request parameters text: (data item name, view text) of each `DataItem` element.
pub(crate) fn parameter_item_views(xml: &str) -> Vec<(String, String)> {
    let items = xml
        .split("<DataItems>")
        .nth(1)
        .and_then(|r| r.split("</DataItems>").next())
        .unwrap_or("");
    named_elements(items, "DataItem")
}

/// The text between `<tag ...>` and `</tag>` pairs of `xml`, as (attribute `name`, unescaped text).
fn named_elements(xml: &str, tag: &str) -> Vec<(String, String)> {
    let open = format!("<{tag} name=\"");
    let close = format!("</{tag}>");
    let mut out = Vec::new();
    let mut rest = xml;
    while let Some(at) = rest.find(&open) {
        let after = &rest[at + open.len()..];
        let Some(q) = after.find("\">") else { break };
        let name = xml_unescape(&after[..q]);
        let body = &after[q + 2..];
        let Some(end) = body.find(&close) else { break };
        out.push((name, xml_unescape(&body[..end])));
        rest = &body[end + close.len()..];
    }
    out
}

pub(crate) fn xml_unescape(s: &str) -> String {
    s.replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&quot;", "\"")
        .replace("&amp;", "&")
}

/// Splits `Field1=1(a),Field2=1(b)` at the commas outside parentheses.
/// Whether `name` matches, in any letter case, a control of the report's request page or a global of the report or of an
/// extension of its request page.
/// Whether `name` is, in any letter case, a control of the request page that the report itself declares or a global of the
/// report.
fn names_own_member(engine: &crate::Engine, object: usize, name: &str) -> bool {
    let o = &engine.program.objects[object];
    let control = o.page.as_ref().is_some_and(|p| {
        p.controls
            .iter()
            .any(|c| c.owner.is_none() && c.name.eq_ignore_ascii_case(name))
    });
    let named = |g: &ir::Slot| super::request_binding::parameter_name(g).eq_ignore_ascii_case(name);
    control || o.globals.iter().any(named)
}

/// Whether `name` is, in any letter case, a control or a global of a report extension of the request page.
fn names_extension_member(engine: &crate::Engine, object: usize, name: &str) -> bool {
    let objects = &engine.program.objects;
    let Some(page) = objects[object].page.as_ref() else {
        return false;
    };
    let control = page
        .controls
        .iter()
        .any(|c| c.owner.is_some() && c.name.eq_ignore_ascii_case(name));
    control
        || page
            .extensions
            .iter()
            .any(|&i| objects[i].globals.iter().any(|g| g.name.eq_ignore_ascii_case(name)))
}

fn split_conditions(s: &str) -> Vec<&str> {
    let (mut out, mut depth, mut start) = (Vec::new(), 0i32, 0usize);
    for (i, c) in s.char_indices() {
        match c {
            '(' => depth += 1,
            ')' => depth -= 1,
            ',' if depth == 0 => {
                out.push(&s[start..i]);
                start = i + 1;
            }
            _ => {}
        }
    }
    out.push(&s[start..]);
    out
}

/// The id BC's test client names an action of a request page by: FNV-1a over the UTF-16 text of
/// the report id followed by the action name, read as a signed 32-bit number and made positive.
/// Derived from the three ids the corpus pins, for report 60398
/// (corpus:"Test Report ReqPage Action": StampText 727081671, AppendText 622821794,
/// RefuseAction 1188892507, which is the negation of the signed hash).
pub(crate) fn action_id(report_id: u32, name: &str) -> i64 {
    let mut h: u32 = 0x811c_9dc5;
    for unit in format!("{report_id}{name}").encode_utf16() {
        for b in unit.to_le_bytes() {
            h ^= u32::from(b);
            h = h.wrapping_mul(0x0100_0193);
        }
    }
    i64::from(h as i32).abs()
}

/// Element text as BC writes it: `&`, `<` and `>` escaped, a double quote kept (corpus:"W3 Params Probe"/RunRequestPage_Values_OptionsOfEveryType
/// `a&lt;b&amp;"c"`, corpus:"W3 Params Probe"/RunRequestPage_FilterForms_DataItems `Field3=1(&gt;10)`).
fn xml_text(s: &str) -> String {
    s.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;")
}

fn xml_escape(s: &str) -> String {
    s.replace('&', "&amp;")
        .replace('<', "&lt;")
        .replace('>', "&gt;")
        .replace('"', "&quot;")
}

/// One `DataItem` element of a parameters text: the data item `name` with its `view`.
pub(crate) fn data_item_element(name: &str, view: &str) -> String {
    format!("<DataItem name=\"{}\">{}</DataItem>", xml_escape(name), xml_text(view))
}

/// The parameters text of report `object` around `content`, the `Options` and `DataItems` elements; without either the root is
/// an empty element (corpus-pr3194:"QCL Ext Tests"/ParamsNoItems_Leave).
pub(crate) fn parameters_element(object: &ir::Object, content: &str) -> String {
    let id = object.id.map_or(String::new(), |i| i.to_string());
    let root = format!(
        "{PARAMETERS_DECLARATION}<ReportParameters name=\"{}\" id=\"{id}\"",
        xml_escape(&object.name)
    );
    if content.is_empty() {
        format!("{root} />")
    } else {
        format!("{root}>{content}</ReportParameters>")
    }
}

/// One `Field` element of `<Options>`. An empty value is an empty element, `<Field name="TxtVal" />`, for Text, Code, Date, Time
/// and DateTime alike (corpus:"W3 Params Probe"/RunRequestPage_Defaults_OptionsAndDataItems).
fn option_field(name: &str, text: &str) -> String {
    if text.is_empty() {
        format!("<Field name=\"{}\" />", xml_escape(name))
    } else {
        format!("<Field name=\"{}\">{}</Field>", xml_escape(name), xml_text(text))
    }
}

/// A control of a reportextension on a variable of the base report that no control of the base shows, marked
/// `ir::EXT_MIRROR_DROP` by al-sema `ext_mirror` (a type or apps not measured): main's drop.
fn unshown_drop(page: &ir::Page, c: &ir::Control) -> bool {
    let ir::Binding::BaseVar(slot) = c.binding else {
        return false;
    };
    let shown = page
        .controls
        .iter()
        .any(|b| b.owner.is_none() && matches!(b.binding, ir::Binding::Var(s) if s == slot));
    !shown && mirror_mark(c) == Some(ir::EXT_MIRROR_DROP)
}

/// The `ir::EXT_MIRROR_PROPERTY` al-sema `ext_mirror` set on `c`.
fn mirror_mark(c: &ir::Control) -> Option<&str> {
    match c.prop(ir::EXT_MIRROR_PROPERTY) {
        Some(ir::PropVal::Lit(v)) => Some(v.as_str()),
        _ => None,
    }
}

/// A control al-sema `ext_mirror` marked `ir::EXT_MIRROR_SEED_MAIN`: a parameters text on its pair keeps main's answer.
fn unmeasured_seed(c: &ir::Control) -> bool {
    matches!(c.prop(ir::EXT_MIRROR_SEED_PROPERTY), Some(ir::PropVal::Lit(v)) if v == ir::EXT_MIRROR_SEED_MAIN)
}

/// A field control named `name` on a variable of the base that `ext_mirror` shares between extensions (a control on it is
/// dead), not marked `ir::EXT_MIRROR_SEED_MAIN`: a parameters text that names it sets nothing, the writing control as well as a
/// dead one (corpus PR 1937 ReportExtRequestPageMixedMirror.al, `SeededByLoCtlName`, `SeededByHiCtlName`).
fn dead_ext_control_named(page: &ir::Page, name: &str) -> bool {
    let dead_on = |slot: usize| {
        page.controls.iter().any(|d| {
            matches!(d.binding, ir::Binding::BaseVar(s) if s == slot)
                && mirror_mark(d) == Some(ir::EXT_MIRROR_DEAD)
                && !unmeasured_seed(d)
        })
    };
    page.controls.iter().any(|c| {
        c.kind == ir::ControlKind::Field
            && c.name == name
            && matches!(c.binding, ir::Binding::BaseVar(slot) if dead_on(slot))
    })
}

#[cfg(test)]
mod tests {
    use super::action_id;

    // corpus:"Test Report ReqPage Action"
    #[test]
    fn action_ids_are_the_ones_the_corpus_pins() {
        assert_eq!(action_id(60398, "StampText"), 727_081_671);
        assert_eq!(action_id(60398, "AppendText"), 622_821_794);
        assert_eq!(action_id(60398, "RefuseAction"), 1_188_892_507);
    }

    // corpus:"Test TestPart"/TestPart_Visible_AnswersTrueForAReachablePart and corpus:"PAA Precompiled Area Tests"/PrecompiledExtControl_OwnAreaNotEnabled_IsNotFound, corpus:"PAA Precompiled Area Tests"/PrecompiledPageControl_PageAreaNotEnabled_IsNotFound, corpus:"PAA Precompiled Area Tests"/PrecompiledPageControl_NoAreaAnywhere_IsNotFoundWhenAreasAreSet
    #[test]
    fn control_ids_are_the_ones_the_corpus_pins() {
        assert_eq!(action_id(60344, "Hidden"), 1_318_487_454);
        assert_eq!(action_id(329, "Name"), 301_776_846);
        assert_eq!(action_id(5361, "User Defined"), 104_384_132);
        assert_eq!(action_id(6478, "Ignore Status on Service Docs."), 1_790_009_997);
    }
}
