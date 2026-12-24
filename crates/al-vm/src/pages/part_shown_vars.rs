//! What a part without a source table shows after its host moved: the values its page variables had before the move. BC's
//! client shows a part's text as of its last refresh. A host move is none, so a global a host row trigger sets without the
//! part's `CurrPage.Update` is not shown (al-runner issue 11165; corpus PR 2524, testpage/parts/NoSrcPartStaleText.al,
//! codeunit 64180 "TP NSS Tests", and the NST cells of NoSrcPartOwnUpdate.al, PR 2427). Served under assumption
//! `sourceless-part-text-kept-at-host-move`.
//!
//! The values are noted when a measured host move starts (`note_shown_vars`, from `note_test_call`), and dropped by the
//! part's own `CurrPage.Update` (`drop_shown_vars`, from `keep_part_view`) and by a host action. Any other call of the
//! test client on the page or its parts, which no cell measures, drops them too and stops the noting, so those reads show
//! the variables as they are. Reads: `shown_var` (from `control_value_read`).

use super::no_source_part_pins::parts_of;
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

/// Page triggers that make a part's refresh its own matter: no cell has one.
const PART_ROW_TRIGGERS: [&str; 4] = [
    "onaftergetrecord",
    "onaftergetcurrrecord",
    "onfindrecord",
    "onnextrecord",
];

#[derive(Debug, Clone, Default)]
pub struct ShownVars {
    /// On a part: the control index and the value it shows.
    kept: Vec<(usize, Value)>,
    /// On the host: a call no cell measures was made, so nothing is noted any more.
    unmeasured: bool,
}

impl ShownVars {
    pub fn is_new(&self) -> bool {
        self.kept.is_empty() && !self.unmeasured
    }
}

impl Session {
    /// The test client is about to make `call` on `st`.
    pub(super) fn note_shown_vars(&self, st: &St, method: PageOp, call: TestCall, control: Option<&ControlTarget>) {
        let (mut host, part) = Self::tree_root(st);
        // A call on a part of a part is measured by no cell.
        let nested = host.borrow().host.is_some();
        while host.borrow().host.is_some() {
            host = Self::tree_root(&host).0;
        }
        let m = method.method();
        match call {
            _ if nested => Self::forget_shown_vars(&host, true),
            TestCall::Read => {}
            TestCall::Other(
                PageMethod::Visible
                | PageMethod::Enabled
                | PageMethod::AsInteger
                | PageMethod::AsBoolean
                | PageMethod::AsDecimal
                | PageMethod::AssertEquals,
            ) => {}
            TestCall::Page(PageMethod::Close) => {}
            TestCall::Page(PageMethod::OpenEdit | PageMethod::OpenView | PageMethod::Trap) => {
                Self::forget_shown_vars(&host, false)
            }
            TestCall::Page(_) if part.is_none() && self.measured_move(&host, m) => self.keep_shown_vars(&host),
            // A host action is a refresh: the parts show their variables as they are again.
            TestCall::Other(PageMethod::Invoke)
                if part.is_none()
                    && method.recv() == PageRecv::TestAction
                    && matches!(control, Some(ControlTarget::Control(_))) =>
            {
                let unmeasured = host.borrow().shown_vars.unmeasured;
                Self::forget_shown_vars(&host, unmeasured)
            }
            TestCall::Write(i) if part.is_none() && self.plain_document_write(&host, i) => {}
            _ => Self::forget_shown_vars(&host, true),
        }
    }

    fn forget_shown_vars(host: &St, unmeasured: bool) {
        let parts = parts_of(host);
        for p in parts {
            p.borrow_mut().shown_vars.kept.clear();
        }
        let mut h = host.borrow_mut();
        h.shown_vars.unmeasured = unmeasured;
    }

    /// Part `st` asked for `CurrPage.Update`: it shows its variables as they are. An `Update(false)` asked from a host's
    /// OnAfterGetRecord refreshes nothing (`NST_List_AGR_UpdFalse_View_PartLagsRow`, `NST_Doc_AGR_UpdFalse_GoTo_PartLagsRow`).
    pub(super) fn drop_shown_vars(&self, st: &St, save: bool) {
        if save || !self.in_after_get_record() {
            st.borrow_mut().shown_vars.kept.clear();
        }
    }

    /// A move the cells make on a host of this page type in this mode.
    fn measured_move(&self, host: &St, m: PageMethod) -> bool {
        use PageMethod::{First, GoToKey, GoToRecord, Last, Next, Previous};
        if !self.has_source(host) || host.borrow().host.is_some() {
            return false;
        }
        let view = match host.borrow().mode {
            PageMode::View => true,
            PageMode::Edit => false,
            PageMode::New => return false,
        };
        let engine = self.engine();
        let page_type = engine.object_facts[host.borrow().object as usize].page_type_lower();
        // A trapped or modal open is measured for a GoToRecord on a Document only.
        let by_test = host.borrow().test_open_edit() || host.borrow().test_open_view();
        if !by_test && !(page_type == "document" && m == GoToRecord) {
            return false;
        }
        match page_type {
            "document" if view => matches!(m, Next | Previous | First | Last),
            "document" => matches!(m, GoToRecord | GoToKey),
            "card" if view => matches!(m, Next | Previous | First | Last),
            "list" if view => m == Next,
            "card" | "list" | "listplus" | "worksheet" => !view && m == GoToRecord,
            _ => false,
        }
    }

    /// A SetValue of a field of the record with no OnValidate on a Document (`Doc_GoTo_HostSetValue_GoTo`).
    fn plain_document_write(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let page = page_of(&engine, host);
        engine.object_facts[object].page_type_lower() == "document"
            && page.controls.get(control).is_some_and(|c| {
                matches!(c.binding, ir::Binding::Field(_))
                    && c.trigger("onvalidate").is_none()
                    && c.ext_triggers.is_empty()
            })
    }

    fn keep_shown_vars(&self, host: &St) {
        {
            let h = host.borrow();
            if h.shown_vars.unmeasured || !self.page_rec(host).borrow().filters.is_empty() {
                return;
            }
        }
        let engine = self.engine();
        let document = engine.object_facts[host.borrow().object as usize].page_type_lower() == "document";
        // A part the page shows only after its open is measured on a Document after OpenEdit
        // (`NST_ExtDoc_AGCR_Quiet_GoTo_PartLagsRow`).
        let parts: Vec<St> = if document && host.borrow().test_open_edit() {
            parts_of(host)
        } else {
            host.borrow().parts.iter().map(|(_, p)| p.clone()).collect()
        };
        for part in parts {
            if !part.borrow().shown_vars.kept.is_empty() || !self.keeps_shown_vars(&part, document) {
                continue;
            }
            let page = page_of(&engine, &part);
            let kept = (0..page.controls.len())
                .filter(|&i| !self.in_repeater(&part, i))
                .filter_map(|i| {
                    let (slot, owner, element) = Self::control_var(page, i)?;
                    let inst = self.owner_instance(&part, owner);
                    let v = Self::var_or_element(&inst.borrow().globals[slot], element);
                    let scalar = matches!(
                        v,
                        Value::Text(_) | Value::Integer(_) | Value::Decimal(_) | Value::Boolean(_)
                    );
                    (element.is_none() && scalar).then_some((i, v))
                })
                .collect();
            part.borrow_mut().shown_vars.kept = kept;
        }
    }

    /// Whether `part` is a part the cells measure: a CardPart, or on a Document a ListPart without a repeater, over no
    /// table, not linked, with no parts, row triggers or subscribers of its own.
    fn keeps_shown_vars(&self, part: &St, document: bool) -> bool {
        let engine = self.engine();
        let object = part.borrow().object as usize;
        let page = page_of(&engine, part);
        let listpart = engine.object_facts[object].page_type_lower();
        let measured_type = listpart == "cardpart"
            || (document && listpart == "listpart" && (0..page.controls.len()).all(|i| !self.in_repeater(part, i)));
        measured_type
            && !self.has_source(part)
            && !self.part_linked(part)
            && page.controls.iter().all(|c| c.part_page.is_none())
            && !engine.events.any_subscriber_of(object)
            && !PART_ROW_TRIGGERS.iter().any(|t| self.declares_or_ext_declares(part, t))
    }

    /// What control `idx` of `st` shows, when the values noted at a host move still stand; `live` is what its variable holds.
    pub(super) fn shown_var(st: &St, idx: usize, live: Value) -> Value {
        let kept = st
            .borrow()
            .shown_vars
            .kept
            .iter()
            .find(|(i, _)| *i == idx)
            .map(|(_, v)| v.clone());
        match kept {
            Some(v) if !ops::compare(&v, &live).is_ok_and(|o| o.is_eq()) => {
                assume(Assumption::SourcelessPartTextKeptAtHostMove);
                v
            }
            _ => live,
        }
    }
}
