//! A Document page with hidden parts run by the static `Page.RunModal` with a record, whose ModalPageHandler raised an error
//! or whose close by OK, Cancel or the platform failed (al-runner issue 7473; corpus:"CEM Document Tests",
//! codeunit 99523, page CEM Doc of CemFixtures.al). Pinned only for the exact shape of that page and of the handler's calls
//! (`document_close_pinned`); every other page keeps the closes it had (`modal_handler_error.rs` refuses a page with an unsaved
//! row or a hidden part).
//!
//! The pinned Document with hidden parts run by the static `Page.RunModal` (al-runner issue 7473,
//! corpus:"CEM Document Tests"): the close after its handler raised an error, an
//! OnClosePage error at a close by an action or the platform, and a ListPart line the table refused
//! at the platform's close or at OK in the handler. A handler that caught an error first closes the page as one that caught
//! none (assumption `page-handler-caught-error-close`). Entry points: `document_close_pinned`,
//! `close_document_after_handler_error` (by `close_modal_after_handler_error`),
//! `document_close_page_error`, `document_part_save_error` (by `close_with`), `end_after_refused_line` (by `answer_page`).

use super::held_page_part::own_part;
use super::page_run_close::error_with_text;
use super::pinned_shape::{PinnedEnd, TestCall, TreeCall};
use super::relation_lookup_close::closing_error;
use super::*;
use crate::state::UnpinnedLock;
use crate::transactions::TxPhase;
use al_builtins::native::AlError;
use al_builtins::page_op::PageMethod;

/// What a handler does after `close_at_ok_with_refused_line`.
const AFTER_REFUSED_LINE: &str = "what a ModalPageHandler does after OK closed a Document whose ListPart line the table refused to save (not pinned)";

/// What the write transaction OK left holds (`close_at_ok_with_refused_line`), as the refusals of its readers name it.
const REFUSED_LINE_SAVE: UnpinnedLock =
    UnpinnedLock::Other("the save of a line its table refused at OK of a modal Document");

/// The write mark and the count of commits: equal at two points when nothing was written or committed between them.
type StoreMoment = ((i64, u64), u64);

/// The session where OK closed the pinned page over a refused line (`PageState::refused_line_at_ok`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RefusedLineAtOk {
    store: StoreMoment,
    caught: u64,
}

/// The kinds of a part of CEM Doc (corpus:page:"CEM Doc"/OnModifyRecord), in its order: the content ListPart linked to the row, the
/// CardPart factbox linked to it, the same hidden by `Visible = false`, the same unlinked and shown by a page variable.
#[derive(PartialEq)]
enum CemPart {
    Lines,
    Info,
    Hidden,
    Extra,
}

impl Session {
    /// Whether `st` is page CEM Doc of the pins, run as they run it, every fact required (corpus:page:"CEM Doc",
    /// corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerError_NoError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesReturns_NoError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesOk_NoError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesReturns_NoError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesOk_NoError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerReturns_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerOk_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerCancel_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerEditReturns_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerEditOk_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerError_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesReturns_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesOk_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesReturns_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesOk_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerReturns_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerOk_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerCancel_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerEditReturns_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerEditOk_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerError_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesReturns_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesOk_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesReturns_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesOk_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerEditReturns_PageModifyRecordError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerEditOk_PageModifyRecordError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesReturns_PageModifyRecordError, corpus:"CEM Document Tests"/CemDocModal, al-runner PR 7816 review, round 3):
    /// - a top-level Document of a stored table, run modally in lookup mode by the static `Page.RunModal`
    ///   (corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerError_NoError); no page property but PageType, SourceTable, ApplicationArea, UsageCategory and Caption;
    /// - its own triggers exactly OnModifyRecord (a procedure of a codeunit variable, then `exit(true)`), OnQueryClosePage
    ///   (`exit` of a procedure of a codeunit variable) and OnClosePage (a procedure of a codeunit variable); what those
    ///   procedures do is checked where it shows: an error code the pins do not show, a veto or an unhandled dialog of OnClosePage is
    ///   refused when the close runs;
    /// - its controls groups, fields of Rec with ApplicationArea only, exactly one control trigger, an OnValidate whose body is
    ///   `CurrPage.Update()`, and the four parts of `CemPart`;
    /// - the part pages declare no trigger and no property but the plain ones; their controls are a repeater and fields of
    ///   Rec without a trigger;
    /// - no page, part page or table has an extension or a subscriber; the source table has no trigger but OnInsert and
    ///   OnModify, the ListPart's table none but OnModify, neither a field trigger or a procedure;
    /// - the handler's calls are those of `CemDocModal` (`document_handler_calls_pinned`).
    pub(super) fn document_close_pinned(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let shape = {
            let s = st.borrow();
            s.host.is_none() && s.modal && s.lookup && s.modal_run == ModalRun::Static && !s.tree_calls_unknown
        };
        if !shape || engine.object_facts[object].page_type != Some(ir::PageType::Document) {
            return Ok(false);
        }
        let Some((name, lines)) = self.cem_doc_controls(&engine, object) else {
            return Ok(false);
        };
        if !Self::cem_doc_triggers(&engine, object)
            || !Self::document_handler_calls_pinned(&st.borrow().tree_calls, name, lines)
        {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if rec.borrow().temporary {
            return Ok(false);
        }
        let table = self.table(&rec)?.object as usize;
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, p)| p.clone()).collect();
        let mut part_tables = Vec::new();
        for p in &parts {
            part_tables.push(self.table(&self.page_rec(p))?.object as usize);
        }
        let code_within = |object: usize, triggers: &[&str]| {
            pinned_shape::table_code(&engine, object)
                .is_some_and(|(have, more)| !more && have.iter().all(|t| triggers.contains(&t.as_str())))
        };
        let line_table = parts
            .iter()
            .zip(&part_tables)
            .find(|(p, _)| p.borrow().object as usize == lines.1)
            .map(|(_, t)| *t);
        Ok(code_within(table, &["oninsert", "onmodify"])
            && line_table.is_some_and(|t| code_within(t, &["onmodify"]))
            && part_tables.iter().all(|&t| t == table || Some(t) == line_table))
    }

    /// The page code of CEM Doc (corpus:page:"CEM Doc"/OnModifyRecord, corpus:page:"CEM Doc"/OnQueryClosePage, corpus:page:"CEM Doc"/OnClosePage): its own triggers, their bodies, no extension and no subscriber.
    fn cem_doc_triggers(engine: &Engine, object: usize) -> bool {
        let program = &engine.program;
        let page = program.objects[object].page.as_ref().expect("a page");
        let mut names: Vec<&str> = page.triggers.iter().map(|(n, _)| n.as_str()).collect();
        names.sort_unstable();
        names == ["onclosepage", "onmodifyrecord", "onqueryclosepage"]
            && page
                .triggers
                .iter()
                .all(|(n, r)| pinned_shape::cem_trigger_body(program, object, n, *r))
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && program.objects[object]
                .properties
                .iter()
                .all(|(k, _)| pinned_shape::PLAIN_PROPERTIES.contains(&k.to_ascii_lowercase().as_str()))
    }

    /// The controls of CEM Doc (corpus:page:"CEM Doc"/OnModifyRecord, see `document_close_pinned`): the control index of the field with
    /// the OnValidate, and the control index and page object of the ListPart. `None` for any other page.
    fn cem_doc_controls(&self, engine: &Engine, object: usize) -> Option<(usize, (usize, usize))> {
        let program = &engine.program;
        let page = program.objects[object].page.as_ref()?;
        let lit = |c: &ir::Control, allowed: &[&str]| {
            c.props
                .iter()
                .all(|(k, v)| allowed.contains(&k.as_str()) && matches!(v, ir::PropVal::Lit(_)))
        };
        let mut validate = None;
        let mut parts = Vec::new();
        for (i, c) in page.controls.iter().enumerate() {
            if c.owner.is_some() || !c.ext_triggers.is_empty() {
                return None;
            }
            match c.kind {
                ir::ControlKind::Group if c.binding == ir::Binding::None && c.triggers.is_empty() => {}
                ir::ControlKind::Field
                    if matches!(c.binding, ir::Binding::Field(_)) && lit(c, &["applicationarea"]) =>
                {
                    match c.triggers.as_slice() {
                        [] => {}
                        [(n, r)] if n == "onvalidate" && validate.is_none() => {
                            let body = pinned_shape::code_stmts(program, object, *r);
                            if !matches!(body.as_slice(), [s] if pinned_shape::is_curr_page_update(s, page.curr_page_slot))
                            {
                                return None;
                            }
                            validate = Some(i);
                        }
                        _ => return None,
                    }
                }
                ir::ControlKind::Part if c.triggers.is_empty() => parts.push((i, self.cem_part(engine, c)?)),
                _ => return None,
            }
        }
        let kinds: Vec<&CemPart> = parts.iter().map(|(_, (k, _))| k).collect();
        if kinds != [&CemPart::Lines, &CemPart::Info, &CemPart::Hidden, &CemPart::Extra] {
            return None;
        }
        let (lines, (_, lines_page)) = parts[0];
        Some((validate?, (lines, lines_page)))
    }

    /// Which part of CEM Doc the part control `c` is (`CemPart`), with its page object; `None` for any other part.
    fn cem_part(&self, engine: &Engine, c: &ir::Control) -> Option<(CemPart, usize)> {
        let program = &engine.program;
        let part = c.part_page?;
        let page = program.objects[part].page.as_ref()?;
        let plain = page.triggers.is_empty()
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(part)
            && program.objects[part]
                .properties
                .iter()
                .all(|(k, _)| pinned_shape::PLAIN_PROPERTIES.contains(&k.to_ascii_lowercase().as_str()))
            && page.controls.iter().all(|pc| {
                pc.owner.is_none()
                    && pc.triggers.is_empty()
                    && pc.ext_triggers.is_empty()
                    && pc.props.iter().all(|(_, v)| matches!(v, ir::PropVal::Lit(_)))
                    && match pc.kind {
                        ir::ControlKind::Repeater => pc.binding == ir::Binding::None,
                        ir::ControlKind::Field => matches!(pc.binding, ir::Binding::Field(_)),
                        _ => false,
                    }
            });
        if !plain {
            return None;
        }
        // An unlinked part has a link without entries or none.
        let linked = c.part_link.as_ref().filter(|l| !l.entries.is_empty()).map(|l| {
            l.provider.is_none() && l.view.is_none() && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
        });
        if c.part_link
            .as_ref()
            .is_some_and(|l| l.entries.is_empty() && (l.provider.is_some() || l.view.is_some()))
        {
            return None;
        }
        let visible = c.props.iter().find(|(k, _)| k == "visible").map(|(_, v)| v);
        let others_plain = c.props.iter().all(|(k, v)| {
            k == "visible"
                || (matches!(k.as_str(), "applicationarea" | "subpagelink") && matches!(v, ir::PropVal::Lit(_)))
        });
        let page_type = engine.object_facts[part].page_type.clone();
        let list_part = page_type == Some(ir::PageType::Other("listpart".into()));
        let card_part = page_type == Some(ir::PageType::Other("cardpart".into()));
        let kind = match (list_part, card_part, linked, visible) {
            (true, _, Some(true), None) => CemPart::Lines,
            (_, true, Some(true), None) => CemPart::Info,
            (_, true, Some(true), Some(ir::PropVal::Lit(v))) if v.eq_ignore_ascii_case("false") => CemPart::Hidden,
            (_, true, None, Some(ir::PropVal::Routine(_))) => CemPart::Extra,
            _ => return None,
        };
        others_plain.then_some((kind, part))
    }

    /// The handler modes of `CemDocModal` (CemDocumentTests.al:886-923) as the calls they make on the page: nothing, or a
    /// value typed into Name (the field `name` with the OnValidate), or `First` and a value typed into a field of the ListPart
    /// (part control `lines`, modes 11 and 12); then nothing, OK or Cancel. A typed value that raised ends the calls (modes 8
    /// and 9 stop there). A handler that raises its own error makes no call (mode 7, see `close_document_after_handler_error`).
    fn document_handler_calls_pinned(calls: &[TreeCall], name: usize, lines: (usize, usize)) -> bool {
        use PageMethod::{Cancel, First, Invoke, OK};
        use TestCall::{Other, Page, Write};
        let ok = |c: &TreeCall| !c.failed && !c.no;
        let rest = match calls {
            [w] if w.part.is_none() && w.call == Write(name) => return true,
            [w, rest @ ..] if w.part.is_none() && w.call == Write(name) && ok(w) => rest,
            [f, w, rest @ ..]
                if f.part == Some(lines.0)
                    && w.part == Some(lines.0)
                    && f.call == Page(First)
                    && matches!(w.call, Write(_))
                    && ok(f)
                    && ok(w) =>
            {
                rest
            }
            all => all,
        };
        // Only the last call may have raised: the close OK or Cancel asked failed (:349 HandlerOk_QueryCloseError).
        if !rest.iter().all(|c| c.part.is_none()) || rest.iter().rev().skip(1).any(|c| c.failed) {
            return false;
        }
        let rest: Vec<TestCall> = rest.iter().map(|c| c.call).collect();
        matches!(
            rest.as_slice(),
            [] | [Page(OK)] | [Page(OK), Other(Invoke)] | [Page(Cancel)] | [Page(Cancel), Other(Invoke)]
        )
    }

    /// The handler of the pinned page raised `e` and left the page open: what the platform does then.
    /// - The error came out of the close OK or Cancel asked in the handler, an OnQueryClosePage message nobody handled: the
    ///   close is not asked again, and the error comes out wrapped (corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerOk_QueryCloseError HandlerOk_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerCancel_QueryCloseError
    ///   HandlerCancel_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerEditOk_QueryCloseError HandlerEditOk_QueryCloseError `TestWrapped:MissingUIHandler`, `log` `Q-doc LookupOK;`).
    /// - The SetValue the handler made last raised: the save of the typed value, which the table's OnModify or the page's
    ///   OnModifyRecord refused, failed and left the row unsaved (the control's OnValidate calls `CurrPage.Update()`): the page
    ///   closes without OnQueryClosePage or OnClosePage, and the handler's error comes out as it is (corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesReturns_NoError
    ///   HandlerTableRefusesReturns_NoError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesOk_NoError _TableRefusesOk_, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesReturns_QueryCloseError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerTableRefusesOk_QueryCloseError, the `close` cases, and the PageModifyRecordError
    ///   cases, `log` `M-doc FAILMOD; T-mod R1 FAILMOD;` `TestValidation`).
    /// - Any other error with nothing unsaved: the platform asks the close with LookupCancel, OnQueryClosePage and OnClosePage
    ///   run with the hidden parts, and the handler's error comes out (:185 HandlerError_NoError `Q-doc LookupCancel; C-doc;`
    ///   `Dialog`); an error of that close comes out instead, an OnQueryClosePage message as it is (:457
    ///   HandlerError_QueryCloseError `MissingUIHandler`), an OnClosePage error wrapped (HandlerError_ClosePageError
    ///   `One or more errors occurred while closing the page.\\CEM close page error` `TestWrapped`).
    ///
    /// Every case above runs a handler of `CemDocModal` (corpus:"CEM Document Tests"/CemDocModal), which catches no error. A handler that caught one first
    /// closes the page in the same way: every test of corpus:"CEM Document Tests" gives its answer again with a handler that first
    /// catches an error (corpus PR 1531, CemDocumentCaughtTests.al), and so do six ways of catching before a handler error
    /// (corpus PR 1524, CemHandlerCaughtErrors.al:398-:433). Such a close runs through the assumption
    /// `page-handler-caught-error-close`. The flag does not tell who caught the error: any error the session caught since
    /// the handler started counts (the count of caught_errors.rs moved from `caught_before`), the handler's, a page
    /// trigger's or the code they call; only the handler's catches are measured.
    pub(super) fn close_document_after_handler_error(
        &mut self,
        st: &St,
        e: &Signal,
        caught_before: u64,
    ) -> Result<(), Signal> {
        let Signal::Error(err) = e else {
            return Ok(());
        };
        let caught = self.caught_errors() != caught_before;
        let note_caught = || {
            if caught {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageHandlerCaughtErrorClose);
            }
        };
        if st.borrow().close.error() {
            self.mark_closed(st);
            if err.code != "MissingUIHandler" {
                return Err(Signal::Error(Box::new(al_builtins::native::unpinned_error())));
            }
            let mut wrapped = (**err).clone();
            wrapped.code = "TestWrapped:MissingUIHandler".into();
            note_caught();
            return Err(Signal::Error(Box::new(wrapped)));
        }
        let calls = st.borrow().tree_calls.clone();
        let typed_failed = matches!(
            calls.as_slice(),
            [TreeCall {
                part: None,
                call: TestCall::Write(_),
                failed: true,
                ..
            }]
        );
        if typed_failed && err.code == "TestValidation" {
            self.mark_closed(st);
            note_caught();
            return Ok(());
        }
        // The handler's own error is pinned only for a handler that made no call (mode 7); a value typed before it keeps
        // main's refusal (al-runner PR 7816 review, round 3).
        if !calls.is_empty() || st.borrow().dirty || st.borrow().draft {
            return unsupported(
                "a page left open by a ModalPageHandler that raised an error, with an unsaved row or a hidden part (not pinned)",
            );
        }
        let a = self.unattended_action(st);
        match self.close_with(st, a, false, false) {
            Ok(_) if !st.borrow().open => {
                note_caught();
                Ok(())
            }
            Err(Signal::Error(q)) if q.code == "MissingUIHandler" || q.code == "TestWrapped" => {
                self.mark_closed(st);
                note_caught();
                Err(Signal::Error(q))
            }
            Ok(_) | Err(Signal::Error(_)) => unsupported(
                "a page left open by a ModalPageHandler that raised an error, whose close then failed or was refused (not pinned)",
            ),
            Err(other) => Err(other),
        }
    }

    /// An error of OnClosePage `r` when an action or the platform closes the pinned page: the page closes and the error comes
    /// out wrapped as at `TestPage.Close()` (corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerReturns_ClosePageError HandlerReturns_ClosePageError, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerOk_ClosePageError HandlerOk_, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerCancel_ClosePageError
    /// HandlerCancel_, corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerEditReturns_ClosePageError HandlerEditReturns_, HandlerEditOk_ClosePageError `One or more errors occurred while closing the
    /// page.\\CEM close page error` `TestWrapped`). `None` for every other page and error (an AL error only).
    pub(super) fn document_close_page_error(
        &mut self,
        st: &St,
        r: &Result<Option<Value>, Signal>,
    ) -> Result<Option<Signal>, Signal> {
        let Err(Signal::Error(e)) = r else {
            return Ok(None);
        };
        if e.code != "Dialog" || !self.document_close_pinned(st)? {
            return Ok(None);
        }
        self.mark_closed(st);
        Ok(Some(closing_error(&e.message)))
    }

    /// The save of the ListPart's line `saved` failed when the platform or an action closes the pinned page: how that close
    /// ends. After the handler returned, the page closes without OnQueryClosePage and OnClosePage and the error comes out with
    /// the code TestWrapped (corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesReturns_NoError
    /// `CEM line modify refused` `TestWrapped`, `log` `L-mod R1 1 -1;`, and the `QueryCloseError` and `ClosePageError` cases of
    /// the same handler). OK in the handler: `line_refused_at_ok_pinned`. `None` for every other page and error.
    pub(super) fn document_part_save_error(
        &mut self,
        st: &St,
        saved: &Result<(), Signal>,
        via_action: bool,
        before_save: StoreMoment,
    ) -> Result<Option<Result<Value, Signal>>, Signal> {
        let Err(Signal::Error(e)) = saved else {
            return Ok(None);
        };
        if e.code != "Dialog" || !self.document_close_pinned(st)? {
            return Ok(None);
        }
        if via_action && self.store_moment() == before_save && self.line_refused_at_ok_pinned(st, e)? {
            self.close_at_ok_with_refused_line(st);
            return Ok(Some(Ok(Value::Null)));
        }
        if via_action || self.ui_state.page_handler_depth > 0 {
            return unsupported(
                "OK of a Document run modally whose ListPart line the table refused to save, inside the handler (not pinned)",
            );
        }
        self.mark_closed(st);
        Ok(Some(Err(error_code(e.message.clone(), "TestWrapped"))))
    }

    /// Whether the save error `e` of the pinned page's line came up as in the cells of OK in the handler
    /// (corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesOk_NoError,
    /// corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesOk_QueryCloseError,
    /// corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesOk_ClosePageError), next to `document_close_pinned`:
    /// - `Page.RunModal(Id, Rec)`, a record and no field, compiled in the body of an `asserterror` of the test method itself,
    ///   and OK invoked by the handler's own statement (not under an `asserterror`, not in a procedure or TryFunction it calls);
    /// - the handler's calls are mode 12 of corpus:"CEM Document Tests"/CemDocModal: `First` on the part, a value typed into a
    ///   Decimal field of it, OK;
    /// - the error is an `Error` with a literal text (no ErrorInfo), and nothing is written and not committed: whether BC keeps
    ///   such a write is not measured. The caller checks that the table's OnModify wrote and committed nothing.
    fn line_refused_at_ok_pinned(&self, st: &St, e: &AlError) -> Result<bool, Signal> {
        let run = {
            let s = st.borrow();
            s.static_run_record_only && !s.lookup_page_from_table
        };
        // The innermost `asserterror` runs in the frame that called the handler, a test method's.
        let asserted = self.tx.assert_frames.last().copied().unwrap_or(0);
        let own_statement = asserted + 1 == self.call_stack.len()
            && asserted
                .checked_sub(1)
                .is_some_and(|i| self.is_test_method(self.frames[i], self.call_stack[i].routine));
        if !run || !own_statement || !error_with_text(e) || self.store.has_uncommitted() {
            return Ok(false);
        }
        let typed = match st.borrow().tree_calls.as_slice() {
            [
                TreeCall {
                    part: Some(_),
                    call: TestCall::Page(PageMethod::First),
                    ..
                },
                TreeCall {
                    part: Some(part),
                    call: TestCall::Write(control),
                    ..
                },
                TreeCall {
                    part: None,
                    call: TestCall::Page(PageMethod::OK),
                    ..
                },
                TreeCall {
                    part: None,
                    call: TestCall::Other(PageMethod::Invoke),
                    ..
                },
            ] => (*part, *control),
            _ => return Ok(false),
        };
        let part = own_part(&st.borrow().parts, typed.0);
        let Some(part) = part else { return Ok(false) };
        let binding = page_of(&self.engine(), &part).controls[typed.1].binding.clone();
        let ir::Binding::Field(field) = binding else {
            return Ok(false);
        };
        let rec = self.page_rec(&part);
        let decimal = matches!(rec.borrow().fields[field], Value::Decimal(_));
        Ok(decimal)
    }

    /// OK in the handler closes the page although the line was not saved: no error, OnQueryClosePage and OnClosePage do not
    /// run, the line is not saved again, and RunModal answers None (the cells of `line_refused_at_ok_pinned`: `returned`
    /// `None | L-mod R1 1 -1; | R1=start/ (1 rows) L1=1 L2=2`). The last error it leaves is not measured, nor is anything the
    /// handler does after it (`end_after_refused_line`), nor whether a write transaction is open.
    fn close_at_ok_with_refused_line(&mut self, st: &St) {
        self.mark_closed(st);
        self.last_error = al_builtins::native::unpinned_error();
        // The refused Modify started a write transaction and changed nothing: whether BC leaves it open is not measured, so
        // whatever asks refuses (`in_write_transaction`) until a write or the end of the transaction settles it.
        self.tx.phase = TxPhase::Read;
        self.tx.open.locks.note_unpinned(REFUSED_LINE_SAVE);
        let at_ok = RefusedLineAtOk {
            store: self.store_moment(),
            caught: self.caught_errors(),
        };
        let mut s = st.borrow_mut();
        s.result = Some("None".into());
        s.refused_line_at_ok = Some(at_ok);
        s.pinned_end = Some(PinnedEnd {
            one_action: false,
            ..PinnedEnd::after_ok(AFTER_REFUSED_LINE)
        });
    }

    /// The store as it is now (`StoreMoment`).
    pub(super) fn store_moment(&self) -> StoreMoment {
        (self.write_mark(), self.commits)
    }

    /// A page run modally fails in a write transaction on BC, and whether the save `close_at_ok_with_refused_line` ended left
    /// one open is not measured: such a run is refused until a write or the end of the transaction settles it.
    pub(super) fn refuse_modal_run_after_refused_line(&self, modal: bool) -> Result<(), Signal> {
        if modal && self.tx.phase != TxPhase::Write && self.tx.open.locks.lock_unpinned == Some(REFUSED_LINE_SAVE) {
            return unsupported(
                "a page run modally after OK closed a Document over a line its table refused (whether a write transaction is open is not pinned)",
            );
        }
        Ok(())
    }

    /// The handler of `st` ended with `handled`. After an OK that closed the page over a refused line the cells' handler does
    /// nothing more: an error it raised, a write, a commit or a caught error since is refused. A handler that caught an error before it
    /// handled the page closes it the same way (corpus:"CEM Caught Document Tests"/DocumentStaticRunModal_HandlerCaughtLineRefusesOk_NoError,
    /// corpus:"CEM Caught Document Tests"/DocumentStaticRunModal_HandlerCaughtLineRefusesOk_QueryCloseError,
    /// corpus:"CEM Caught Document Tests"/DocumentStaticRunModal_HandlerCaughtLineRefusesOk_ClosePageError, with `asserterror`);
    /// the count does not tell how it caught it, so the close runs through `page-handler-caught-error-close`.
    pub(super) fn end_after_refused_line(
        &mut self,
        st: &St,
        handled: Result<(Value, Vec<Value>), Signal>,
        caught_before: u64,
    ) -> Result<(Value, Vec<Value>), Signal> {
        let Some(at_ok) = st.borrow_mut().refused_line_at_ok.take() else {
            return handled;
        };
        if matches!(handled, Err(Signal::Unsupported(_))) {
            return handled;
        }
        if handled.is_err() || self.store_moment() != at_ok.store || self.caught_errors() != at_ok.caught {
            return unsupported(AFTER_REFUSED_LINE);
        }
        if at_ok.caught != caught_before {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageHandlerCaughtErrorClose);
        }
        handled
    }
}
