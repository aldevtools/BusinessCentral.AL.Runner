//! A `CurrPage.Close()` that the page's own OnQueryClosePage refused: once the page's code returns to the client, BC asks
//! OnQueryClosePage a second time, with the same action, and the page stays open when it refuses again.
//!
//! Pinned on a Card not run modally, for a close from OnAfterGetCurrRecord while the TestPage opens with OpenView
//! (corpus:"LT Y37 PC Tests"/CLP_AGCR_CloseVeto_PartAccess_Observe, corpus:"LT Y37 PC Tests"/ClpExpect `operation.trace`
//! `PARENT.AGCR;BEFORE.CLOSE;PARENT.QUERY:OK;AFTER.CLOSE;BEFORE.PART;...;PARENT.QUERY:OK;`) and for a close from an action
//! (corpus:"LT Y37 PC Tests"/CLP_Action_CloseVeto_PartAccess_Observe, corpus:"LT Y37 PC Tests"/ClpExpect the same trace after `PARENT.ACTION`; pages/deleted-rows-navigation/
//! Y89GoneSingleMove.al:3321 Y89_CA_False_OpenEdit_1Row_closeact `action log` `/Q:OK:10;Q:OK:10`, OpenEdit and OpenView). On a
//! Card run modally through a static RunModal with a record, the action's close is asked again too, with the same LookupCancel
//! (Y89GoneSingleMove.al:4079 Y89_CA_Modal_False_CloseAct `Q:LookupCancel:10` three times: the close, the return of the
//! action, the platform's close after the handler).
//!
//! In every pinned case the second query refuses again. A second query that allows the close a refusal stopped, a vetoed close
//! from any other trigger or outside a TestPage call, on another page type or a part, with an extension's OnQueryClosePage,
//! a subscriber to OnQueryClosePageEvent or a part that declares OnQueryClosePage are not pinned and are refused.
//!
//! A `CurrPage.Close()` the page's OnQueryClosePage refused is asked again when the TestPage call returns (a Card, from an
//! action or from OnAfterGetCurrRecord at OpenView; corpus:"LT Y37 PC Tests"); other shapes are refused.
//!
//! An error instead of a refusal, for a close in an action of a list on a measured route (`close_error_measured`), is asked
//! again too, under assumption `close-in-action-restores-row` (`note_close_error_in_action`, corpus PRs 2643, 2679 and 2746):
//! `true` of the second query closes the page and `false` leaves it open. The other routes keep the single query.
//!
//! Entry points: `in_page_trigger` (by
//! `page_trigger` and an action's OnAction), `code_close_client_call` (by `page_op_inner`),
//! `note_code_close_veto` (by `CurrPage.Close`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

/// The kind of page trigger that runs now (only the ones the corpus pins are told apart).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum TriggerKind {
    AfterGetCurrRecord,
    /// OnAfterGetRecord: a part's `CurrPage.Update` asked in its host's is counted for the host's Next
    /// (`part_refill_from_host.rs` `note_part_update_after_refill`), and one asked at the host's open read is pinned
    /// (`part_refill_at_open.rs`).
    AfterGetRecord,
    Action,
    /// OnOpenPage: a report's `UseRequestPage()` read there is pinned (`reports/running.rs`, `use_request_page_getter`).
    OpenPage,
    Other,
}

/// A page trigger running now: its page, its kind, for the OnOpenPage of a page the test opened with `TestPage.OpenView`
/// its page object, the page's open id (`PageState::open_id`) and the trigger's frame (its index in `Session::frames`).
pub(crate) struct PageTrigger {
    pub(crate) page: *const RefCell<PageState>,
    pub(crate) kind: TriggerKind,
    pub(crate) view: Option<usize>,
    pub(crate) open_id: u64,
    pub(crate) frame: usize,
}

/// A vetoed `CurrPage.Close()` waiting for the end of the TestPage call it ran in.
pub(crate) struct CodeCloseVeto {
    page: St,
    action: String,
    kind: TriggerKind,
    depth: u32,
    /// OnQueryClosePage raised an error rather than answering false.
    error: bool,
}

impl CodeCloseVeto {
    /// The queued second query of an error raised by `st`'s close.
    pub(super) fn of_error(&self, st: &St) -> bool {
        self.error && Rc::ptr_eq(&self.page, st)
    }
}

impl Session {
    /// Whether an OnAfterGetRecord of a page runs.
    pub(super) fn in_after_get_record(&self) -> bool {
        self.pages
            .trigger_kinds
            .iter()
            .any(|t| t.kind == TriggerKind::AfterGetRecord)
    }

    /// Runs page trigger `name` of `st` with the trigger kind noted, for `note_code_close_veto`.
    pub(super) fn in_page_trigger<T>(
        &mut self,
        st: &St,
        name: &str,
        f: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let kind = match name {
            "onaftergetcurrrecord" => TriggerKind::AfterGetCurrRecord,
            "onaftergetrecord" => TriggerKind::AfterGetRecord,
            "onaction" => TriggerKind::Action,
            "onopenpage" => TriggerKind::OpenPage,
            _ => TriggerKind::Other,
        };
        let view = (kind == TriggerKind::OpenPage && st.borrow().test_open_view()).then(|| st.borrow().object as usize);
        let (page, open_id, frame) = (Rc::as_ptr(st), st.borrow().open_id, self.frames.len());
        self.pages.trigger_kinds.push(PageTrigger {
            page,
            kind,
            view,
            open_id,
            frame,
        });
        let r = f(self);
        self.pages.trigger_kinds.pop();
        r
    }

    /// Whether the innermost page trigger running now is the OnAfterGetCurrRecord of `st`.
    pub(super) fn in_current_record_trigger(&self, st: &St) -> bool {
        self.innermost_trigger_is(st, TriggerKind::AfterGetCurrRecord)
    }

    /// Whether the innermost page trigger running now is a `kind` trigger of `st`.
    pub(super) fn innermost_trigger_is(&self, st: &St, kind: TriggerKind) -> bool {
        self.pages
            .trigger_kinds
            .last()
            .is_some_and(|t| t.kind == kind && t.page == Rc::as_ptr(st))
    }

    /// The frame of the innermost page trigger running now when it is an OnAction of the page open `open_id`.
    pub(crate) fn page_action_frame(&self, open_id: u64) -> Option<usize> {
        let t = self.pages.trigger_kinds.last()?;
        (t.kind == TriggerKind::Action && t.open_id == open_id).then_some(t.frame)
    }

    /// Whether the innermost page trigger running now is the OnOpenPage of page object `page`, on a page the test opened with
    /// `TestPage.OpenView`.
    pub(crate) fn page_open_by_test_open_view(&self, page: usize) -> bool {
        matches!(self.pages.trigger_kinds.last(), Some(t) if t.kind == TriggerKind::OpenPage && t.view == Some(page))
    }

    /// Runs one TestPage call on page `st`; a `CurrPage.Close()` its code vetoed is asked again when it returns.
    pub(super) fn code_close_client_call(
        &mut self,
        method: PageOp,
        st: &St,
        f: impl FnOnce(&mut Self) -> Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        // A call of the page's own code (CurrPage, a Page variable) is no TestPage call.
        if method.recv() == PageRecv::Page {
            return f(self);
        }
        if self.blank_after_open_veto(st) {
            return self.call_after_open_veto(method, st, f);
        }
        self.pages.client_depth += 1;
        let depth = self.pages.client_depth;
        let r = f(self);
        self.pages.client_depth -= 1;
        if !self.pages.code_close_vetoes.iter().any(|v| v.depth == depth) {
            return r;
        }
        let (mine, rest): (Vec<_>, Vec<_>) = std::mem::take(&mut self.pages.code_close_vetoes)
            .into_iter()
            .partition(|v| v.depth == depth);
        self.pages.code_close_vetoes = rest;
        let r = r?;
        for veto in mine {
            self.ask_vetoed_close_again(method, st, &veto)?;
        }
        Ok(r)
    }

    /// Whether `st` is a page whose close, requested by OnAfterGetCurrRecord while it opened, was refused twice.
    fn blank_after_open_veto(&mut self, st: &St) -> bool {
        self.pages
            .open_vetoed
            .retain(|w| w.upgrade().is_some_and(|p| p.borrow().open));
        self.pages
            .open_vetoed
            .iter()
            .any(|w| std::ptr::eq(w.as_ptr(), Rc::as_ptr(st)))
    }

    /// A TestPage call on a page whose close OnAfterGetCurrRecord requested at OpenView was refused twice. The page's own
    /// Integer control then reads 0, though Rec holds 1 (corpus:"LT Y37 PC Tests"/ClpExpect `follow.parent.id` 0; after a close vetoed
    /// in an action it reads 1, corpus:"LT Y37 PC Tests"/ClpExpect), its part reads its own row (corpus:"LT Y37 PC Tests"/ClpExpect `follow.part.id` 1), and Close asks OnQueryClosePage
    /// once more and leaves the TestPage closed (corpus:"LT Y37 PC Tests"/ClpExpect `follow.close.ok` T, `follow.queries` 3). Everything else, and
    /// another read of a control, is not pinned.
    fn call_after_open_veto(
        &mut self,
        method: PageOp,
        st: &St,
        f: impl FnOnce(&mut Self) -> Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        match method.method() {
            PageMethod::Close if method.recv() == PageRecv::TestPage => {
                self.pages
                    .open_vetoed
                    .retain(|w| !std::ptr::eq(w.as_ptr(), Rc::as_ptr(st)));
                f(self)
            }
            PageMethod::AsInteger => match f(self)? {
                Value::Integer(_) => Ok(Value::Integer(0)),
                _ => unsupported(
                    "AsInteger of a control that is not an Integer, on a page whose close OnQueryClosePage refused twice at OpenView (not pinned)",
                ),
            },
            m => unsupported(format!(
                "TestPage {} on a page whose close OnQueryClosePage refused twice at OpenView (not pinned)",
                m.name()
            )),
        }
    }

    fn ask_vetoed_close_again(&mut self, method: PageOp, st: &St, veto: &CodeCloseVeto) -> Result<(), Signal> {
        let page = &veto.page;
        let pinned = Rc::ptr_eq(page, st)
            && page.borrow().open
            && match veto.kind {
                TriggerKind::Action => method.method() == PageMethod::Invoke,
                TriggerKind::AfterGetCurrRecord => method.method() == PageMethod::OpenView && !page.borrow().modal,
                TriggerKind::AfterGetRecord | TriggerKind::OpenPage | TriggerKind::Other => false,
            };
        if !pinned {
            return unsupported(format!(
                "a CurrPage.Close() that OnQueryClosePage refused, at the end of TestPage.{} (not pinned)",
                method.method().name()
            ));
        }
        match self.query_close_answer(page, vec![crate::pages::platform_close::action_value(&veto.action)]) {
            // The Invoke leaves PageCloseRequest with no text as the last error, whatever the second query answers
            // (corpus-pr2643:"TPG CAM More Tests"/Page_CloseInAction_MoreErr_CloseOnly_PageStaysOpen `invoke|code`). An error
            // of it is shown and keeps the page open, as does `false`; `true` closes the page
            // (corpus-pr2746:"TPG CAM Q Tests"/Page_CloseInAction_EdYes_CloseOnly_Edit_ClosedBySecondQuery, MdYes_Walk_Modal_ClosedBySecondQuery,
            // TpNo_Walk_PageStaysOpen).
            answer if veto.error => {
                match answer {
                    Err(Signal::Error(e)) => {
                        al_builtins::native::refuse_unpinned_text(
                            &e,
                            "The message shown for an error of OnQueryClosePage",
                        )?;
                        self.ui_message(e.message)?;
                    }
                    Ok(Some(false)) => {}
                    Ok(_) => {
                        self.run_close_page_code(page, &veto.action, true, false, None, &[])?;
                        page.borrow_mut().closed_by = Some(ClosedBy::PageCode);
                    }
                    Err(e) => return Err(e),
                }
                self.hold_error(al_builtins::native::AlError {
                    message: String::new(),
                    code: "PageCloseRequest".into(),
                    ..Default::default()
                })?;
                Ok(())
            }
            Ok(Some(false)) => {
                if veto.kind == TriggerKind::AfterGetCurrRecord {
                    self.pages.open_vetoed.push(Rc::downgrade(page));
                }
                Ok(())
            }
            Err(Signal::Error(_)) => {
                unsupported("an error in the second OnQueryClosePage after a refused CurrPage.Close() (not pinned)")
            }
            Err(e) => Err(e),
            Ok(_) => unsupported(
                "a second OnQueryClosePage that allows the close a CurrPage.Close() was refused (not pinned)",
            ),
        }
    }

    /// An error in OnQueryClosePage for a `CurrPage.Close()` in an action of a list: the page stays open and the client asks
    /// again when the Invoke returns, as after a refusal
    /// (corpus-pr2643:"TPG CAM More Tests"/Page_CloseInAction_MoreErr_CloseOnly_PageStaysOpen `M(query close)` twice).
    fn note_close_error_in_action(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        let depth = self.pages.client_depth;
        let in_action = matches!(
            self.pages.trigger_kinds.last(),
            Some(t) if t.page == Rc::as_ptr(st) && t.kind == TriggerKind::Action
        );
        if depth == 0 || !in_action || !Self::close_error_measured(st) {
            // A moved Rec was refused before the restore was served; its error stays refused on the other routes.
            if st.borrow().close_main_did == MainClose::Refused {
                return super::close_in_action::refuse_moved_close();
            }
            return Ok(());
        }
        assume(Assumption::CloseInActionRestoresRow);
        self.pages.code_close_vetoes.push(CodeCloseVeto {
            page: st.clone(),
            action: action.to_string(),
            kind: TriggerKind::Action,
            depth,
            error: true,
        });
        Ok(())
    }

    /// After `CurrPage.Close()` on `st` with the close action `action`: a close the page's OnQueryClosePage refused is
    /// noted, to be asked again when the TestPage call returns (`code_close_client_call`); the shapes the corpus does not
    /// pin are refused here.
    pub(super) fn note_code_close_veto(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        // Another close in the same action is not measured: the error of the first one is not asked again.
        self.pages.code_close_vetoes.retain(|v| !v.of_error(st));
        {
            let s = st.borrow();
            if !(s.open && s.close.vetoed() && !s.close.error()) {
                if s.open && s.close.error() {
                    drop(s);
                    self.note_close_error_in_action(st, action)?;
                }
                return Ok(());
            }
        }
        let depth = self.pages.client_depth;
        if depth == 0 {
            return unsupported(
                "a CurrPage.Close() that OnQueryClosePage refused, outside a TestPage call (not pinned)",
            );
        }
        let kind = match self.pages.trigger_kinds.last() {
            Some(t) if t.page == Rc::as_ptr(st) => t.kind,
            _ => TriggerKind::Other,
        };
        if matches!(
            kind,
            TriggerKind::Other | TriggerKind::OpenPage | TriggerKind::AfterGetRecord
        ) || (kind == TriggerKind::AfterGetCurrRecord && st.borrow().modal)
        {
            return unsupported(
                "a CurrPage.Close() that OnQueryClosePage refused, from a trigger other than an action or OnAfterGetCurrRecord at OpenView (not pinned)",
            );
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let ext_query = page_of(&engine, st)
            .ext_triggers
            .iter()
            .any(|(n, _, _)| n == "onqueryclosepage");
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
        let part_query = parts.iter().any(|p| self.declares(p, "onqueryclosepage"));
        if st.borrow().host.is_some()
            || engine.object_facts[object].page_type_lower() != "card"
            || ext_query
            || part_query
            || engine.events.is_subscribed(object, "onqueryclosepageevent")
        {
            return unsupported(
                "a CurrPage.Close() that OnQueryClosePage refused, on a part, a page other than a Card, or with an extension's or a part's OnQueryClosePage or a subscriber to its close event (not pinned)",
            );
        }
        self.pages.code_close_vetoes.push(CodeCloseVeto {
            page: st.clone(),
            action: action.to_string(),
            kind,
            depth,
            error: false,
        });
        Ok(())
    }
}
