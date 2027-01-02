//! The close of a request page whose OnQueryClosePage answers false, in the shapes corpus PR 2319 and its neighbor cells
//! measured (assumption `request-page-query-close-false-handler`, runner issue 8194): a handler that raises, and a handler
//! that returns (after an OK or Cancel it invoked, or with the page left open). Both run only on the page
//! `request_veto_measured` names and only for the handler calls `handler_calls_measured` lists (a kind of call, never a
//! count or an order: the platform's veto does not read them); every other page and call keeps the refusals of `request.rs`
//! (`close_after_handler_error`, `close_left_open_request_page`). Entry points: `handler_error_veto`, `left_open_veto`,
//! `ext_query_close_served`.

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The facts the measured cells have (corpus PR 2319 `handler-error-query-close/LTQCPReports.Report.al` and the neighbor
    /// cells of `8194-reqpage-queryclose` of runner PR 10885, each read by equality): a processing-only report, whose request page has controls that are fields (one or two, bound to a Date or a Text) and
    /// data items (a dataset of one Integer data item), at least one field, no extension of it but the ones
    /// `request_ext_triggers` marks or `ext_query_close_only` names, and no SaveValues, on a report no event subscriber listens to;
    /// the session language is 1033 (the veto text is measured in 1033 and 1031 only); and
    /// the handler wrote nothing to the store (its own table write raises `DB:BWTMissing`, `reports/request_handler.rs`).
    /// How the report was started is no fact: Run and RunModal, static and on a variable, with the window flag or a record,
    /// and RunRequestPage close the page alike (corpus-pr3194:"QCL Ext Tests"/VariableRun_OK, corpus-pr3194:"QCL Ext Tests"/RecordRun_Leave,
    /// corpus-pr3194:"QCL Ext Tests"/Params_Leave, corpus-pr3194:"QCL Ext Tests"/Error_Variable, corpus-pr3194:"QCL Ext Tests"/Error_Params).
    fn request_veto_measured(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let program_object = &engine.program.objects[object];
        let (Some(report), Some(page)) = (program_object.report.as_ref(), program_object.page.as_ref()) else {
            return false;
        };
        report.processing_only
            && !self.save_values(st)
            && (page.extensions.is_empty() || self.request_ext_triggers(object) || self.ext_query_close_only(st))
            && page.controls.iter().any(|c| c.kind == ir::ControlKind::Field)
            && (0..page.controls.len()).all(|i| self.control_value_measured(st, i))
            && self.veto_surroundings_measured(st)
    }

    /// No event subscriber listens to the report, the session language is 1033, and no row was written since the page's
    /// write mark (`open_writes`) was taken.
    pub(super) fn veto_surroundings_measured(&self, st: &St) -> bool {
        !self.engine().events.any_subscriber_of(st.borrow().object as usize)
            && self.global_language() == 1033
            && st.borrow().open_writes == Some(self.write_mark())
    }

    /// The triggers the reportextensions declare on the request page are OnQueryClosePage alone, one or more, on a page
    /// `request_ext_triggers` does not mark. Every trigger answers as the report's own does, and the page closes as one
    /// without extensions (corpus-pr3194:"QCL Ext Tests"/Two_OK, corpus-pr3194:"QCL Ext Tests"/Base_Leave,
    /// corpus-pr3194:"QCL Ext Tests"/Field_OK).
    fn ext_query_close_only(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let triggers = &page_of(&engine, st).ext_triggers;
        !self.request_ext_triggers(object)
            && !triggers.is_empty()
            && triggers.iter().all(|(name, _, _)| name == "onqueryclosepage")
    }

    /// Whether the platform's close of a page the handler left open, closed with an OK or Cancel that was vetoed, or left by an
    /// error (corpus-pr3194:"QCL Ext Tests"/ErrorExt_Run), may run the triggers `ext_query_close_only` names: every other fact
    /// as on a page without extensions. Also where all of them answer Yes: the page left open closes and the report does not
    /// run (corpus-pr3194:"QCL Ext Tests"/YesModal_Leave, corpus-pr3194:"QCL Ext Tests"/Plain_Leave). An earlier close of the
    /// page at which a trigger raised is not measured on these pages.
    pub(super) fn ext_query_close_served(&self, st: &St) -> bool {
        let close = st.borrow().close.clone();
        let served = !close.query_message_delivered()
            && close.failed_query_code().is_none()
            && self.ext_query_close_only(st)
            && self.handler_calls_measured(st)
            && self.request_veto_measured(st);
        if served {
            assume(Assumption::RequestPageQueryCloseFalseHandler);
        }
        served
    }

    /// A field control is measured when it is bound to a variable of a Date, Text, Code, Decimal, Integer, DateTime, Boolean or Option type
    /// (the report reads the value the page holds after a vetoed OK or Cancel: neighbor cells `Vals_*`, `ValsOpen_*`); a
    /// data item control has no value of its own (`Filter_*`: no filter reaches the report). Another type (a source
    /// field, an expression, a type with no cell) is not measured and keeps the refusal.
    fn control_value_measured(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        match control.kind {
            ir::ControlKind::DataItem => true,
            // A group and an action hold no value (corpus PR 2391 N1_Query_Ext1False_Cancel_HandlerCancel, N1_Query_BaseFalse_Cancel).
            ir::ControlKind::Group | ir::ControlKind::Action => self.request_ext_triggers(st.borrow().object as usize),
            ir::ControlKind::Field => {
                matches!(control.binding, ir::Binding::Var(_))
                    && matches!(
                        self.control_type(st, idx, &Value::Null),
                        Some(
                            RtType::Date
                                | RtType::Text(_)
                                | RtType::Code(_)
                                | RtType::Decimal
                                | RtType::Integer
                                | RtType::DateTime
                                | RtType::Boolean
                                | RtType::Option(_)
                        )
                    )
            }
            _ => false,
        }
    }

    /// Whether every call the handler made on the page is one the cells measured: a read or a SetValue of a field (a
    /// SetValue may have raised and been caught), the accessor of the built-in OK or Cancel and its `Invoke`, none on a part,
    /// none that answered No, and the journal kept them all (a store write between two calls, or an overflow, makes it
    /// unknown).
    pub(super) fn handler_calls_measured(&self, st: &St) -> bool {
        self.handler_calls_measured_or(st, TestCall::Read)
    }

    /// [`Session::handler_calls_measured`], where the calls may also be `read`, a read that answered, on a control of the page.
    pub(super) fn handler_calls_measured_or(&self, st: &St, read: TestCall) -> bool {
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let s = st.borrow();
        let (ok, cancel) = (PageMethod::OK, PageMethod::Cancel);
        !s.tree_calls_unknown
            && s.tree_calls.iter().all(|c| {
                c.part.is_none()
                    && !c.no
                    && match c.call {
                        call if call == read => !c.failed,
                        TestCall::Write(i) => controls[i].kind == ir::ControlKind::Field,
                        TestCall::Read => !c.failed,
                        TestCall::Page(m) => !c.failed && (m == ok || m == cancel),
                        TestCall::Other(m) => !c.failed && m == PageMethod::Invoke,
                    }
            })
    }

    /// A handler error with OnQueryClosePage(Cancel) answering false: the page closes without OnClosePage and the
    /// handler's error is the one raised (neighbor cells `Served_Error_*`, `ErrorWithoutCall`, `ReadThenError`,
    /// `TwoSetValuesThenError`, `OkThenError`, `Base_TextUncaught`, `Base_ErrorInProc`: OnQueryClosePage(Cancel) once, no
    /// OnClosePage, no OnPreReport). The error code is the measured `TestValidation` (a SetValue whose OnValidate raised, or
    /// whose text did not convert), `Dialog` (an `Error` of the handler or of a procedure it called) or `DB:BWTMissing` (a table
    /// write of the handler: corpus PR 2494, ReportRequestHandlerWrites.al, Handler_Insert_None_VetoOnce_*). `false`: not measured.
    pub(super) fn handler_error_veto(&self, st: &St, err: &AlError) -> bool {
        if !(matches!(err.code.as_str(), "TestValidation" | "Dialog" | "DB:BWTMissing")
            && self.handler_calls_measured(st)
            && self.request_veto_measured(st))
        {
            return false;
        }
        assume(Assumption::RequestPageQueryCloseFalseHandler);
        true
    }

    /// A handler that returned (the page left open, or after an OK or Cancel it invoked that OnQueryClosePage vetoed) and
    /// the platform's own close with Cancel is vetoed again: the page closes without OnClosePage, the report runs as after
    /// OK, and the last error is the veto's (neighbor cells `Served_Ok`, `Served_Cancel`, `Served_CaughtThenOk`,
    /// `OkWithoutSetValue`, `OkTwice`, `OkThenSetValue`, `LeaveOpen`: `... > OnQueryClosePage:Cancel > OnPreReport >
    /// OnPostReport`, code FormCloseNotAllowed). Under RunRequestPage that close is `RequestClosed::Vetoed`. `false`: not measured.
    pub(super) fn left_open_veto(&mut self, st: &St) -> bool {
        let vetoed_again = {
            let s = st.borrow();
            s.open && s.close.vetoed() && !s.close.error()
        };
        if !vetoed_again {
            return false;
        }
        if self.has_source(st) {
            if !self.source_page_veto_measured(st) {
                return false;
            }
            assume(Assumption::RequestPageSourceTable);
        } else {
            if !(self.handler_calls_measured(st) && self.request_veto_measured(st)) {
                return false;
            }
            assume(Assumption::RequestPageQueryCloseFalseHandler);
        }
        self.replace_last_error(state::veto_error());
        self.mark_closed_as(st, ClosedBy::Platform);
        st.borrow_mut().result = Some("OK".into());
        true
    }
}
