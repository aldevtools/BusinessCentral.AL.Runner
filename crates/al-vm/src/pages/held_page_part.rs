//! What the code of a page that ran and is closed reaches through `CurrPage.<part>.Page`: the page's own part instances,
//! which its state keeps after the close (`PageState::closed_parts` for the shown parts, `hidden_parts` for the ones a
//! Visible expression hid). What closed the page (`PageState::closed_by`, `ClosedBy`, set where the close happens) decides
//! whether the part answers or the call is refused:
//! - a modal run closed by an action (OK, Cancel) or by the platform after its handler: corpus:"LT WD Part After RunModal",
//!   corpus:"LT Y37 PC Tests", corpus:"LT NeverRan ReadRec";
//! - the page's own `CurrPage.Close`: corpus:"LT Y37 PC Tests";
//! - `TestPage.Close()` of a page the test opened: pages/parts/HeldSenderPartAccess.al (al-runner issue 6924);
//! - the close at the end of the test of a held host (`held_host_shape`, `ClosedBy::TestEnd`, assumption
//!   `held-host-closed-at-test-end`, cells corpus-pr2432:"HR Held Host" and corpus-pr2432:"PGA HD Held Document Host").
//!
//! The rule the cells measure (the three majors of the corpus CI, identical): at the end of the test BC closes every host of that shape
//! the test left open, whatever holds it (a SingleInstance codeunit, a Page variable of a test codeunit, a manual
//! subscriber), whatever test codeunit reads it later, and whatever its row is. The order is the host's
//! OnQueryClosePage, the extension's, OnQueryClosePageEvent, the parts' OnClosePage, the host's, the extension's,
//! OnClosePageEvent. A veto (false, a Confirm answered No, AllowClose false) runs the event and nothing after it. An error
//! or an unhandled Confirm in OnQueryClosePage or in an OnQueryClosePageEvent subscriber is swallowed: the test passes and
//! nothing after that point runs. Whatever happened, the page counts as closed, and a part called later answers: a page
//! method of it (Update, SetRecord, SaveRecord, Close) runs no trigger, no event and changes no row
//! (`held_part_page_method`), and its Rec keeps the last record.
//!
//! Every other close is refused: the close at the end of the test of any other page, a refused or failed `TestPage.Close()`, the
//! built-in OK action on a TestPage the test opened, a modal page closed after its handler raised an error. Inside a
//! part reached after a held close only what the cells measured runs: the part's procedures, its globals, the fields of its Rec
//! and `Rec.Count()`; any other page method on the part, any other method of its Rec and its xRec refuse. A field write on its
//! Rec runs and marks the assumption `held-page-part-after-testpage-close`, as does a reopen of the same TestPage variable
//! while a SingleInstance codeunit holds the page (`fresh_page_for_held_reopen`). Entry points: `closed_page_part` (by
//! `part_page`), `mark_closed_as`, `mark_closed_by_test` (by `page_close`), `mark_closed_at_test_end`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

/// The kinds of held host the cells measure (`Session::held_host_shape`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum HeldHost {
    Card,
    Document,
    List,
}

const REFUSED: &str =
    "a part of a page that is not open, reached by the code of that page (what it does then is not pinned)";

impl Session {
    /// Closes `st` as `mark_closed` does, with `by` as the cause.
    pub(super) fn mark_closed_as(&mut self, st: &St, by: ClosedBy) {
        self.mark_closed(st);
        st.borrow_mut().closed_by = Some(by);
    }

    /// `CurrPage.Close()` or `Close()` of a Page variable: closes as `close_with` does, the cause `ClosedBy::PageCode`.
    pub(super) fn close_by_page_code(&mut self, st: &St, action: &str) -> Result<Value, Signal> {
        let r = self.close_with(st, action, false, false)?;
        if !st.borrow().open {
            st.borrow_mut().closed_by = Some(ClosedBy::PageCode);
        }
        Ok(r)
    }

    /// `TestPage.Close()` ended and the page is closed: `ClosedBy::TestClose` when it ran to its end on a page the test opened
    /// (no veto, no error in OnQueryClosePage, not a modal page in its handler), else `ClosedBy::Other`.
    pub(super) fn mark_closed_by_test(&mut self, st: &St) {
        let clean = {
            let s = st.borrow();
            s.opened_by_test && !s.modal && !s.close.refused_or_handled()
        };
        let by = if clean { ClosedBy::TestClose } else { ClosedBy::Other };
        self.mark_closed_as(st, by);
    }

    /// The kind of held host `st` is, when it is one the cells measure, each fact by equality: a top-level page with a source
    /// table (not temporary) that the test opened, not run modally, in a run that is not under Disabled isolation, and
    /// - a Card opened with OpenView, OpenEdit or OpenNew, with or without close triggers of its own or of an extension
    ///   (corpus-pr2432:"HR Held Host" S1 to S7: HR Card, HR Bare0 to HR Bare3, HR CardX);
    /// - a Document opened with OpenView, OpenEdit or OpenNew whose extensions declare neither OnQueryClosePage nor
    ///   OnClosePage and that declares either of them or has no part of its own (S1 to S7: HR Doc Host;
    ///   corpus-pr2432:"PGA HD Held Document Host" P01 to P04, P08, P09: the Purchase and Sales Invoice pages declare no OnClosePage);
    /// - a List opened with OpenView that declares OnQueryClosePage and OnClosePage and whose extensions declare neither (P07).
    pub(super) fn held_host_shape(&self, st: &St) -> Option<HeldHost> {
        let s = st.borrow();
        // A run under Disabled isolation is not measured (the route's isolation cannot be varied): main's answer stays.
        if s.host.is_some() || !s.opened_by_test || s.modal || self.hub_disabled || !self.has_source(st) {
            return None;
        }
        // A source table that is temporary is not measured (the cells' pages read stored tables): main's answer stays.
        if self.page_rec(st).borrow().temporary {
            return None;
        }
        let (ext_declares_close, own_part) = {
            let engine = self.engine();
            let page = page_of(&engine, st);
            (
                page.ext_triggers
                    .iter()
                    .any(|(n, _, _)| matches!(n.as_str(), "onqueryclosepage" | "onclosepage")),
                page.controls
                    .iter()
                    .any(|c| matches!(c.kind, al_ir::ControlKind::Part) && c.owner.is_none()),
            )
        };
        match self.engine.object_facts[s.object as usize].page_type_lower() {
            "card" => Some(HeldHost::Card),
            "document"
                if !ext_declares_close
                    && (!own_part || self.declares(st, "onqueryclosepage") || self.declares(st, "onclosepage")) =>
            {
                Some(HeldHost::Document)
            }
            "list"
                if s.mode == PageMode::View
                    && !ext_declares_close
                    && self.declares(st, "onqueryclosepage")
                    && self.declares(st, "onclosepage") =>
            {
                Some(HeldHost::List)
            }
            _ => None,
        }
    }

    /// Whether the shown part page `part` of control `control` of the host `st`, closed at the end of the test, is one the cells
    /// measure: the CardPart a Card holds itself (S1 to S9 host "HR Card"; corpus PR 1983 F06, F10); the CardPart or ListPart
    /// of a Document, a page extension's one too (P01, P05, P08, P09); the CardPart that a page extension adds to a List (P07).
    fn held_part_measured(&self, st: &St, control: usize, part: &St) -> bool {
        let part_type = self.engine.object_facts[part.borrow().object as usize].page_type_lower();
        let from_extension = page_of(&self.engine(), st).controls[control].owner.is_some();
        match self.held_host_shape(st) {
            Some(HeldHost::Card) => part_type == "cardpart" && !from_extension,
            Some(HeldHost::Document) => part_type == "cardpart" || (from_extension && part_type == "listpart"),
            Some(HeldHost::List) => from_extension && part_type == "cardpart",
            None => false,
        }
    }

    /// The page `st`, a TestPage left open at the end of the test, is closed (or refused its close). A held host
    /// (`held_host_shape`) is `ClosedBy::TestEnd` whatever its close did, a veto and an error of OnQueryClosePage or of an
    /// OnQueryClosePageEvent subscriber included: BC lets the page's code reach its shown part afterwards. Any other page is
    /// `ClosedBy::Other` once it is closed, as before.
    pub(super) fn mark_closed_at_test_end(&mut self, st: &St) {
        if self.held_host_shape(st).is_some() {
            // The mark alone is no assumed behavior: what it lets a part answer marks the assumption where it is asked
            // (`closed_page_part`, `held_part_page_method`).
            self.mark_closed_as(st, ClosedBy::TestEnd);
        } else if !st.borrow().open {
            self.mark_closed_as(st, ClosedBy::Other);
        }
    }

    /// `Clear` of a variable of a held host (`held_host_shape`) that another variable still holds: the page closes now, as at the end
    /// of the test, and counts as `ClosedBy::TestEnd`. Only a close without veto and error is measured (S2 `var_open`, `var_close`);
    /// a veto or an error there refuses.
    pub(super) fn close_held_host_in_clear(&mut self, st: &St) -> Result<(), Signal> {
        assume(Assumption::HeldHostClosedAtTestEnd);
        // `close_with` leaves a page open that OnQueryClosePage vetoed or that raised an error; the refusal then leaves the held
        // page as it was, which is what main answers for a `Clear` of a held host (it refuses, or keeps the page open).
        self.pages.test_close = true; // `close_with` takes the flag itself
        let closed = self.close_with(st, "OK", false, false);
        if let Err(e @ Signal::Unsupported(_)) = closed {
            return Err(e);
        }
        let refused = {
            let s = st.borrow();
            s.open || s.close.vetoed() || s.close.error()
        };
        if refused || closed.is_err() {
            return unsupported("Clear of a held page whose close is vetoed or raises an error (not measured)");
        }
        self.mark_closed_as(st, ClosedBy::TestEnd);
        Ok(())
    }

    /// OnQueryClosePage of a held host answered false at the close at the end of the test: its OnQueryClosePageEvent subscribers
    /// still run, and nothing after them (S3 `a.end` = `c.qc(OK);qc=false;sub.qclose(allow=Yes);`: the event sees AllowClose
    /// Yes). A `TestPage.Close()` that is vetoed keeps main's answer (no event): not measured.
    pub(super) fn query_close_event_after_test_end_veto(&mut self, st: &St) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        if st.borrow().close.is_at_test_end()
            && self.held_host_shape(st).is_some()
            && self.engine().events.is_subscribed(object, "onqueryclosepageevent")
        {
            assume(Assumption::HeldHostClosedAtTestEnd);
            let r = self.page_event(st, "onqueryclosepageevent", Some(true), None);
            self.swallow_at_test_end(st, &r);
            r?;
        }
        Ok(())
    }

    /// An error of an OnQueryClosePageEvent subscriber of a held host at the end of the test (a raised error, a Confirm no
    /// handler took) refuses the close as an error of OnQueryClosePage does: the test passes (S4 `Ev*Err*`, `Ev*ConfirmNone*`).
    pub(super) fn swallow_at_test_end<T>(&self, st: &St, r: &Result<T, Signal>) {
        if matches!(r, Err(Signal::Error(_)))
            && st.borrow().close.is_at_test_end()
            && self.held_host_shape(st).is_some()
        {
            assume(Assumption::HeldHostClosedAtTestEnd);
            st.borrow_mut().close.refused_by_error();
        }
    }

    /// The part page of control `control` of `st`, a page that is not open, as the page's own code reaches it.
    pub(super) fn closed_page_part(&mut self, st: &St, control: usize) -> Result<St, Signal> {
        let (ran, modal_run, by) = {
            let s = st.borrow();
            (s.ran, s.last_run_modal == Some(true), s.closed_by)
        };
        if !ran {
            return unsupported(REFUSED);
        }
        let shown = own_part(&st.borrow().closed_parts, control);
        let hidden = || {
            own_part(&st.borrow().hidden_parts, control)
                .filter(|_| !(self.part_eliminated(st, control) || self.off_page(st, control)))
        };
        let found = match by {
            // A page the test opened and closed with TestPage.Close(), held in a variable (the sender of its own event a
            // subscriber kept): BC raises no error and the call reaches the page's own part instance, its row and its globals
            // as they were, in the same test and in a later test of the codeunit, also from a factbox event while another
            // TestPage of the same page opens; a part a Visible expression hid answers the same (pages/parts/
            // corpus:"LT HS Tests"/HS01_HeldSender_WhileOpenAndAfterClose HS01 `closed.touch` 2, `closed.read`, `closed.mark`; corpus:"LT HS Tests"/HS02_HeldSender_NextTest_BeforeAnyOpen HS02; corpus:"LT HS Tests"/HS03_HeldFirstInstance_SecondOpen_FactboxEventReaches
            // HS03; corpus:"LT HS Shape Hidden Try"/HS08_ShapeHiddenTry_OpenEditThenClose HS08 and corpus:"LT HS Shape Visible Try"/HS12_ShapeVisibleTry_OpenEditThenClose HS12, hidden and shown part).
            // The same after the close at the end of the test (`ClosedBy::TestEnd`), for a shown CardPart
            // (corpus-pr1983:"PGA HA Held Across Tests"/F06 `f2.refresh(H1,n=2);ret=2`, F10; for a Document or a List the part a page
            // extension adds, corpus-pr2432:"PGA HD Held Document Host" P01d `ret=2`, P05d, P07d, P08d; a hidden part and a part page of
            // another type are not measured).
            Some(by @ (ClosedBy::TestClose | ClosedBy::TestEnd)) => {
                let found = if by == ClosedBy::TestEnd {
                    shown.filter(|c| self.held_part_measured(st, control, c))
                } else {
                    shown.or_else(hidden)
                };
                if let Some(c) = &found {
                    if by == ClosedBy::TestEnd {
                        assume(Assumption::HeldHostClosedAtTestEnd);
                    }
                    self.mark_held_part_rec(c);
                }
                found
            }
            // After its RunModal returned (closed with the OK or Cancel action), the page's code reaches a part that was
            // shown: a procedure of the part reads the rows the part's record holds (pages/parts/WdPartAfterRunModal.al:75-100
            // WD_Part_ReadAfterRunModalOK `count` 1 `value` A, WD_Part_ReadAfterRunModalCancel `count` 1 `value` B;
            // corpus branch al-runtime-rs-staging-1030c, al-runner issue 6321). Posted Purchase Document Lines.CopyLineToDoc
            // reads `CurrPage.PostedRcpts.PAGE` after its RunModal returned.
            // A part a Visible expression hid while the page was open (it opened with the page) hands out its row at close
            // too (corpus:"LT Y37 PC Tests"/LT_C314_AfterRunModalOK_OtherPartShown: part A, hidden when an
            // option switched to part B, gives its row 10000). A handler that does nothing leaves the close to the platform,
            // and the part answers the same (corpus:"LT NeverRan ReadRec"/P182b_HostRanAndClosed_PartReadRec
            // `id=1 name=one`).
            Some(ClosedBy::Action | ClosedBy::PageCode | ClosedBy::Platform) if modal_run => shown.or_else(hidden),
            // A page that closed itself with CurrPage.Close in a trigger or an action, opened by a TestPage, and whose code goes
            // on to call a procedure of a part it showed: the part answers, its globals as its OnClosePage left them
            // (corpus:"LT Y37 PC Tests"/CLP_AGCR_CloseAllowed_PartAccess_Observe, corpus:"LT Y37 PC Tests"/CLP_Action_CloseAllowed_PartAccess_Observe
            // CLP_Action_CloseAllowed_PartAccess_Observe: `PART.CLOSE;PARENT.CLOSE;AFTER.CLOSE;BEFORE.PART;PART.TOUCH:1042:1`,
            // corpus PR 1205).
            Some(ClosedBy::PageCode) => shown,
            _ => None,
        };
        found.map_or_else(|| unsupported(REFUSED), Ok)
    }

    /// The part's Rec answers its fields and `Count()` only (`records::HELD_PART_REC`); its xRec answers nothing
    /// (`records::HELD_PART_XREC`).
    fn mark_held_part_rec(&mut self, part: &St) {
        let Some(inst) = part.borrow().instance.clone() else {
            return;
        };
        if !self.has_source(part) {
            return;
        }
        let o = &self.engine.program.objects[part.borrow().object as usize];
        for (slot, why) in [
            (o.rec_slot, crate::records::HELD_PART_REC),
            (o.xrec_slot, crate::records::HELD_PART_XREC),
        ] {
            let Some(slot) = slot else { continue };
            if let Value::Record(r) = &inst.borrow().globals[slot] {
                let mut r = r.borrow_mut();
                if r.unpinned_buffer.is_none() {
                    r.unpinned_buffer = Some(why);
                }
            }
        }
    }

    /// A page method of a part (CurrPage.Update, SetRecord, SaveRecord, Close) whose host a TestPage.Close() or the end of the
    /// test closed answers and does nothing: no trigger, no event, no row changes (S1 `Upd0`, `Upd1`, `SetRec`, `Save`, `Close`
    /// with the host left open or closed by `TestPage.Close()`). `None`: not such a call. Another method is refused: the cells
    /// call only these.
    pub(super) fn held_part_page_method(&self, st: &St, method: PageOp) -> Result<Option<Value>, Signal> {
        let held = {
            let s = st.borrow();
            !s.open
                && s.host.as_ref().and_then(|(h, _)| h.upgrade()).is_some_and(|h| {
                    let h = h.borrow();
                    !h.open && matches!(h.closed_by, Some(ClosedBy::TestClose | ClosedBy::TestEnd))
                })
        };
        if !held {
            return Ok(None);
        }
        if matches!(
            method.method(),
            PageMethod::Update | PageMethod::SetRecord | PageMethod::SaveRecord | PageMethod::Close
        ) {
            assume(Assumption::HeldHostClosedAtTestEnd);
            return Ok(Some(Value::Null));
        }
        unsupported(format!(
            "{method} on a part of a page the test client closed (only the part's procedures and Update, SetRecord, SaveRecord and Close are measured there)"
        ))
    }

    /// TestPage.OpenEdit, OpenView or OpenNew on a variable whose page a Page variable of a SingleInstance codeunit still
    /// holds (a subscriber kept the page's sender) after TestPage.Close(): BC opens a new page instance for the variable and
    /// the holder keeps the old one with its parts (corpus:"LT HS Shape Hidden Raw"/HS07_ShapeHiddenRaw_OpenNewSetKeyInvokeAction HS07 and corpus:"LT HS Shape Hidden Try"/HS09_ShapeHiddenTry_OpenNewSetKeyInvokeAction HS09 measure it with
    /// another TestPage variable: `h1.upd;f2.refresh(id=1,n=2)` while `h3` is open; corpus:"LT HS Tests"/HS03_HeldFirstInstance_SecondOpen_FactboxEventReaches HS03 reopens the same variable
    /// but does not tell the two pages apart). For the same variable this is the assumption
    /// `held-page-part-after-testpage-close`. The variable gets a fresh page, as `Clear` gives it.
    /// Only such a holder counts: a copy of the TestPage value (a by-value parameter of a helper that opens it, as
    /// Microsoft's SalesStockout OpenSalesOrderPageByNo does) shares the page with the caller's variable. With a holder, a
    /// reopen through such a copy gives only the copy the new page (not measured; listed in the assumption).
    pub(super) fn fresh_page_for_held_reopen(
        &mut self,
        method: PageOp,
        page: &mut al_builtins::page_handle::PageHandle,
    ) {
        if !matches!(
            method.method(),
            PageMethod::OpenEdit | PageMethod::OpenView | PageMethod::OpenNew
        ) {
            return;
        }
        let st = st_of(page).clone();
        let object = {
            let s = st.borrow();
            if s.open || !s.ran || s.trapping || s.host.is_some() || s.closed_by != Some(ClosedBy::TestClose) {
                return;
            }
            s.object
        };
        if !self.held_by_single_instance_page_var(&st) {
            return;
        }
        assume(Assumption::HeldPagePartAfterTestPageClose);
        *page = state::closed_page(object);
    }

    /// Whether a Page-typed global of one of the session's SingleInstance codeunits holds the page `st`.
    fn held_by_single_instance_page_var(&self, st: &St) -> bool {
        let program = &self.engine.program;
        self.singletons.iter().any(|(object, inst)| {
            let inst = inst.borrow();
            program.objects[*object]
                .globals
                .iter()
                .zip(inst.globals.iter())
                .any(|(slot, g)| {
                    matches!(slot.ty, al_builtins::value::RtType::Page(_))
                        && matches!(g, Value::TestPage(h) if Rc::ptr_eq(st_of(h), st))
                })
        })
    }
}

/// The page of part control `control` in `parts`.
fn own_part(parts: &[(usize, St)], control: usize) -> Option<St> {
    parts.iter().find(|(i, _)| *i == control).map(|(_, c)| c.clone())
}
