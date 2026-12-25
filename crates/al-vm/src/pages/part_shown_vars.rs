//! What a part without a source table shows after its host moved: the values its page variables had before the move. BC's
//! client shows a part's text as of its last refresh. A host move is none, so a global a host row trigger sets without the
//! part's `CurrPage.Update` is not shown (al-runner issue 11165; corpus PR 2524, testpage/parts/NoSrcPartStaleText.al,
//! codeunit 64180 "TP NSS Tests", the NST cells of NoSrcPartOwnUpdate.al, PR 2427, and the other variable types and table-extension
//! saves of NoSrcPartStaleVars.al, PR 2667). Served under assumption
//! `sourceless-part-text-kept-at-host-move`.
//!
//! The values are noted at each refresh: the end of the test's open and of a host action (`shown_vars_refreshed`, from
//! `test_call_ended`). A part's own `CurrPage.Update` drops them (`drop_shown_vars`, from `ask_update_refresh`). A page
//! another route opened, or a part that updated, notes them when a measured move starts (`note_shown_vars`, from `note_test_call`). A call of the test
//! client that no cell measures, a call that fails, a `CurrPage.SaveRecord` and a host's own Update outside OnAfterGetCurrRecord and actions drop them and stop
//! the noting, so those reads show the variables as they are. Reads: `shown_var` (from `control_value_read`).

use super::code_close_veto::TriggerKind;
use super::no_source_part_pins::parts_of;
use super::pinned_body::page_table;
use super::pinned_shape::TestCall;
use super::*;
use crate::globaltriggers::GlobalOp;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};
use al_builtins::value::TextConstFrom;

/// Page triggers that make a part's refresh its own matter: no cell has one.
const PART_ROW_TRIGGERS: [&str; 4] = [
    "onaftergetrecord",
    "onaftergetcurrrecord",
    "onfindrecord",
    "onnextrecord",
];

/// A background task's answer may set a variable at any time: no cell has one.
const BACKGROUND_ANSWERS: [&str; 2] = ["onpagebackgroundtaskcompleted", "onpagebackgroundtaskerror"];

#[derive(Debug, Clone, Default)]
pub struct ShownVars {
    /// On a part: the control index and the value it shows.
    kept: Vec<(usize, Value)>,
    /// On a part: it was found hidden, so nothing is noted before the next refresh.
    was_hidden: bool,
    /// On a part: the running call is its `AsBoolean` or `AsDecimal`.
    typed_read: bool,
    /// On the host: a call no cell measures was made, so nothing is noted any more.
    unmeasured: bool,
    /// On the host: a plain SetValue was made, whose save asks the table's global triggers.
    written: bool,
    /// On the host: a move measured for Text and Integer alone was made; no other type is noted until the next open.
    narrowed: bool,
}

/// The controls around `c`, innermost first.
fn ancestors<'p>(page: &'p ir::Page, c: &ir::Control) -> impl Iterator<Item = &'p ir::Control> {
    std::iter::successors(c.parent.map(|p| &page.controls[p]), |g| {
        g.parent.map(|p| &page.controls[p])
    })
}

impl ShownVars {
    pub fn is_new(&self) -> bool {
        self.kept.is_empty() && !self.unmeasured
    }
}

impl Session {
    /// The test client is about to make `call` on `st`.
    pub(super) fn note_shown_vars(&self, st: &St, method: PageOp, call: TestCall, control: Option<&ControlTarget>) {
        let (root, part) = Self::tree_root(st);
        // A call on a part of a part is measured by no cell.
        let nested = root.borrow().host.is_some();
        let host = Self::top_host(st);
        let m = method.method();
        st.borrow_mut().shown_vars.typed_read = matches!(m, PageMethod::AsBoolean | PageMethod::AsDecimal);
        match call {
            _ if nested => Self::forget_shown_vars(&host, true),
            TestCall::Read => {}
            TestCall::Other(PageMethod::Visible | PageMethod::Enabled) if part.is_some() => {}
            TestCall::Other(m) if part.is_some() && self.read_as_measured(st, m, control) => {}
            TestCall::Page(PageMethod::OpenEdit | PageMethod::OpenView | PageMethod::Trap) => {
                Self::forget_shown_vars(&host, false)
            }
            TestCall::Page(_) if part.is_none() && self.measured_move(&host, m) => {
                self.keep_shown_vars(&host, false);
                self.narrow_for_move(&host, m);
            }
            // A host action is a refresh: the parts show their variables as they are again.
            TestCall::Other(PageMethod::Invoke)
                if part.is_none()
                    && method.recv() == PageRecv::TestAction
                    && matches!(control, Some(ControlTarget::Control(_))) =>
            {
                let unmeasured = host.borrow().shown_vars.unmeasured;
                Self::forget_shown_vars(&host, unmeasured)
            }
            TestCall::Write(i) if part.is_none() && self.plain_document_write(&host, i) => {
                host.borrow_mut().shown_vars.written = true
            }
            _ => Self::forget_shown_vars(&host, true),
        }
    }

    /// Whether `m` reads the variable of the control on part `st` as the cells read it: `AsInteger`, `AsBoolean` and
    /// `AsDecimal` on their own type and `AssertEquals` on a Text. The other types are measured through `Value` alone.
    fn read_as_measured(&self, st: &St, m: PageMethod, control: Option<&ControlTarget>) -> bool {
        let Some(&ControlTarget::Control(i)) = control else {
            return false;
        };
        let engine = self.engine();
        let Some((slot, owner, element)) = Self::control_var(page_of(&engine, st), i) else {
            return false;
        };
        let inst = self.owner_instance(st, owner);
        let v = Self::var_or_element(&inst.borrow().globals[slot], element);
        matches!(
            (m, v),
            (PageMethod::AsInteger, Value::Integer(_))
                | (PageMethod::AsBoolean, Value::Boolean(_))
                | (PageMethod::AsDecimal, Value::Decimal(_))
                | (
                    PageMethod::AssertEquals,
                    Value::Text(_) | Value::TextConst(_, TextConstFrom::Label)
                )
        )
    }

    fn global_modify_on(&self, host: &St) -> bool {
        let object = host.borrow().object as usize;
        let table = page_table(&self.engine().program, object);
        table.is_some_and(|t| {
            (self.engine.tables[t].as_ref()).is_some_and(|d| self.global_known_on(d, GlobalOp::Modify))
        })
    }

    fn forget_shown_vars(host: &St, unmeasured: bool) {
        let parts = parts_of(host);
        for p in parts {
            p.borrow_mut().shown_vars.kept.clear();
        }
        let mut h = host.borrow_mut();
        h.shown_vars.unmeasured = unmeasured;
    }

    /// The test's `method` ended with no error: an open and a host action are refreshes, so the parts show what their
    /// variables hold now.
    pub(super) fn shown_vars_refreshed(&self, st: &St, method: PageOp) {
        // A save that turned out to raise the global modify trigger is no plain write.
        let top = Self::top_host(st);
        if top.borrow().shown_vars.written && self.global_modify_on(&top) {
            Self::forget_shown_vars(&top, true);
        }
        let opened = matches!(method.method(), PageMethod::OpenEdit | PageMethod::OpenView);
        let acted = method.method() == PageMethod::Invoke && method.recv() == PageRecv::TestAction;
        if (opened || acted) && st.borrow().host.is_none() {
            self.keep_shown_vars(st, true);
        }
    }

    /// Page `st` asked for `CurrPage.Update`. A part reads its variables as they are (the refresh runs after the
    /// trigger returns, and the next measured move notes them again); an `Update(false)` asked from a host's
    /// OnAfterGetRecord refreshes nothing (`NST_List_AGR_UpdFalse_View_PartLagsRow`,
    /// `NST_Doc_AGR_UpdFalse_GoTo_PartLagsRow`). A host's own Update is measured from OnAfterGetCurrRecord alone.
    pub(super) fn drop_shown_vars(&self, st: &St, save: bool) {
        let (host, part) = Self::tree_root(st);
        let kind = self.pages.trigger_kinds.last().map(|t| t.kind);
        if part.is_none() {
            // `Update(false)` from OnAfterGetCurrRecord is measured on a Document opened with OpenEdit and moved by
            // GoToRecord (`Doc_GoToRecord_HostUpdates_PartKeepsOpenText`); an action refreshes anyway.
            let exempt = !save
                && kind == Some(TriggerKind::AfterGetCurrRecord)
                && self.on_document_open_edit(&host)
                && { !host.borrow().shown_vars.narrowed };
            if kind != Some(TriggerKind::Action) && !exempt {
                Self::forget_shown_vars(&host, true);
            }
        } else if !self.in_after_get_record() {
            st.borrow_mut().shown_vars.kept.clear();
        } else if save {
            // A saving Update from OnAfterGetRecord is measured by no cell.
            self.shown_vars_unmeasured(st);
        }
    }

    /// The test client's call ended with an error, or page `st` ran `CurrPage.SaveRecord`: no cell shows what a part held
    /// at its last refresh after either.
    pub(super) fn shown_vars_unmeasured(&self, st: &St) {
        Self::forget_shown_vars(&Self::top_host(st), true);
    }

    /// The page the test client holds, above the parts `st` sits in.
    fn top_host(st: &St) -> St {
        let mut host = Self::tree_root(st).0;
        while host.borrow().host.is_some() {
            host = Self::tree_root(&host).0;
        }
        host
    }

    fn on_document_open_edit(&self, host: &St) -> bool {
        let object = host.borrow().object as usize;
        self.engine().object_facts[object].page_type_lower() == "document" && host.borrow().test_open_edit()
    }

    /// A move the cells make on a host of this page type in this mode.
    fn measured_move(&self, host: &St, m: PageMethod) -> bool {
        use PageMethod::{First, GoToKey, GoToRecord, Last, Next, Previous};
        // Every measured move starts on a row the host shows.
        if !self.measured_host(host) || host.borrow().cursor != Cursor::Row {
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

    /// A top-level page over a stored table, editable, with no subscriber of its own.
    fn measured_host(&self, host: &St) -> bool {
        if !self.has_source(host) || host.borrow().host.is_some() {
            return false;
        }
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let set = |name: &str, value: &str| {
            (engine.program.objects[object].properties.iter())
                .any(|(k, v)| k.eq_ignore_ascii_case(name) && v.to_string().eq_ignore_ascii_case(value))
        };
        !set("editable", "false")
            && !set("sourcetabletemporary", "true")
            && !engine.events.any_subscriber_of(object)
            && !self.declares_or_ext_declares(host, "onfindrecord")
            && !self.declares_or_ext_declares(host, "onnextrecord")
            && !BACKGROUND_ANSWERS
                .iter()
                .any(|t| self.declares_or_ext_declares(host, t))
    }

    /// A SetValue of a non-key field of a stored row on a Document (`Doc_SetValue_OnHostBetweenMoves_PartKeepsOpenText`). Its save may run the
    /// table extension triggers corpus PR 2667 measures, and no other code.
    fn plain_document_write(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let page = page_of(&engine, host);
        let Some(c) = page.controls.get(control) else {
            return false;
        };
        let ir::Binding::Field(pos) = c.binding else {
            return false;
        };
        // The write modifies a stored row: an insert or a rename is another step.
        let modifies = {
            let h = host.borrow();
            h.open && !h.draft && h.cursor == Cursor::Row
        } && self.control_outside_key(host, control);
        let plain_table = page_table(&engine.program, object).is_some_and(|t| {
            let table = &engine.program.objects[t];
            !table.routines.iter().any(|r| r.is_trigger)
                && !engine.events.any_subscriber_of(t)
                && (self.engine.tables[t].as_ref()).is_some_and(|d| !self.global_known_on(d, GlobalOp::Modify))
                && (table.table.as_ref())
                    .and_then(|d| d.fields.get(pos))
                    .is_some_and(|f| f.on_validate.is_none() && f.ext_before_validate.is_empty())
        });
        engine.object_facts[object].page_type_lower() == "document"
            && c.trigger("onvalidate").is_none()
            && c.ext_triggers.is_empty()
            && !self.declares_or_ext_declares(host, "onmodifyrecord")
            && modifies
            && plain_table
    }

    /// The noted values every measured move keeps: Text and Integer variables, no array element.
    fn only_every_move(&self, part: &St, mut kept: Vec<(usize, Value)>) -> Vec<(usize, Value)> {
        let engine = self.engine();
        let page = page_of(&engine, part);
        kept.retain(|(i, v)| {
            matches!(v, Value::Text(_) | Value::Integer(_))
                && Self::control_var(page, *i).is_some_and(|(_, _, element)| element.is_none())
        });
        kept
    }

    /// The other variable types, array elements and a save before the move are measured on one move alone: GoToRecord on
    /// a Document the test opened with OpenEdit (`VarTypes_GoToRecord_ThenAction_PartLagsRowUntilAction`, the
    /// `SetValue_GoToRecord_*` cells; `Boolean` and `Decimal` through `AsBoolean` and `AsDecimal` in
    /// NoSrcPartStaleText.al). Text and Integer are measured on every move of `measured_move`.
    fn narrow_for_move(&self, host: &St, m: PageMethod) {
        let engine = self.engine();
        let document = engine.object_facts[host.borrow().object as usize].page_type_lower() == "document";
        if m == PageMethod::GoToRecord && document && host.borrow().test_open_edit() {
            return;
        }
        if host.borrow().shown_vars.written {
            Self::forget_shown_vars(host, true);
            return;
        }
        host.borrow_mut().shown_vars.narrowed = true;
        for part in parts_of(host) {
            let kept = self.only_every_move(&part, part.borrow().shown_vars.kept.clone());
            part.borrow_mut().shown_vars.kept = kept;
        }
    }

    /// Notes what each measured part of `host` shows; `refresh` overwrites what was noted before.
    fn keep_shown_vars(&self, host: &St, refresh: bool) {
        if !self.measured_host(host) {
            return;
        }
        if host.borrow().shown_vars.unmeasured {
            return;
        }
        // A filter on the host's Rec is measured by no cell, nor is what a move after it shows.
        if !self.page_rec(host).borrow().filters.is_empty() {
            Self::forget_shown_vars(host, false);
            return;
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
            // A part hidden now shows nothing, and no cell moves the host again after a move showed it.
            if !self.part_placed_as_measured(host, &part, document) {
                let shown = &mut part.borrow_mut().shown_vars;
                shown.kept.clear();
                shown.was_hidden = true;
                continue;
            }
            if refresh {
                part.borrow_mut().shown_vars.was_hidden = false;
            }
            let note = {
                let s = part.borrow();
                refresh || (s.shown_vars.kept.is_empty() && !s.shown_vars.was_hidden)
            };
            if note && self.keeps_shown_vars(&part, document) {
                let mut kept = self.values_shown(&part);
                if host.borrow().shown_vars.narrowed {
                    kept = self.only_every_move(&part, kept);
                }
                part.borrow_mut().shown_vars.kept = kept;
            }
        }
    }

    /// Every measured part is a FactBox, and one with a `Visible` property is measured on a Document the test opened with
    /// OpenEdit alone, where it names a variable that is true now (`NST_ExtDoc_AGCR_Quiet_GoTo_PartLagsRow`).
    fn part_placed_as_measured(&self, host: &St, part: &St, document: bool) -> bool {
        let control = {
            let h = host.borrow();
            (h.parts.iter().chain(h.hidden_parts.iter()))
                .find(|(_, p)| Rc::ptr_eq(p, part))
                .map(|(i, _)| *i)
        };
        let engine = self.engine();
        control
            .and_then(|i| page_of(&engine, host).controls.get(i))
            .is_some_and(|c| {
                c.factbox
                    // A group with a `Visible` around the part is measured by no cell.
                    && !ancestors(page_of(&engine, host), c).any(|g| g.prop("visible").is_some())
                    && match c.prop("visible") {
                        None => true,
                        Some(v) => document && host.borrow().test_open_edit() && self.variable_is_true(host, c, v),
                    }
            })
    }

    /// Whether a part with a `Visible` variable is still shown: one a move hid is measured by no cell. A field inside the
    /// part keeps its old value when its own variable turns false on a move; its control reads `Visible` = No from the open
    /// on (`VarTypes_GoToRecord_ThenAction_PartLagsRowUntilAction`).
    fn part_still_shown(&self, part: &St) -> bool {
        let Some((host, control)) = part.borrow().host.clone() else {
            return false;
        };
        let Some(host) = host.upgrade() else {
            return false;
        };
        let engine = self.engine();
        let c = &page_of(&engine, &host).controls[control];
        c.prop("visible").is_none_or(|v| self.variable_is_true(&host, c, v))
    }

    /// Whether property `v` of control `c` reads one global that holds true.
    fn variable_is_true(&self, st: &St, c: &ir::Control, v: &ir::PropVal) -> bool {
        matches!(self.variable_value(st, c, v), Some(Value::Boolean(true)))
    }

    /// The value of the one global property `v` of control `c` reads; `None` for any other expression. Read without running
    /// the routine.
    fn variable_value(&self, st: &St, c: &ir::Control, v: &ir::PropVal) -> Option<Value> {
        let (owner, routine) = match v {
            ir::PropVal::Lit(_) => return None,
            ir::PropVal::Routine(r) => (c.owner, *r),
            ir::PropVal::Ext(e, r) => (Some(*e), *r),
        };
        let engine = self.engine();
        let object = owner.unwrap_or(st.borrow().object as usize);
        let body = &engine.program.objects[object].routines[routine].body;
        let [ir::Stmt::Exit(Some(ir::Expr::Load(ir::Place::Global(slot))))] = body.as_slice() else {
            return None;
        };
        let inst = self.owner_instance(st, owner);
        inst.borrow().globals.get(*slot).cloned()
    }

    /// The page variables of measured types `part`'s controls show, outside a repeater, by control.
    fn values_shown(&self, part: &St) -> Vec<(usize, Value)> {
        let engine = self.engine();
        let page = page_of(&engine, part);
        (0..page.controls.len())
            // A cuegroup shows its value by its own rule (`cue_value_shown`); a group with a `Visible` around the
            // control, and a `Visible` that is no variable, are measured by no cell.
            .filter(|&i| {
                let c = &page.controls[i];
                !self.in_repeater(part, i)
                    && !ancestors(page, c).any(|g| g.kind == ir::ControlKind::CueGroup || g.prop("visible").is_some())
                    && c.prop("visible")
                        .is_none_or(|v| self.variable_value(part, c, v).is_some())
            })
            .filter_map(|i| {
                let (slot, owner, element) = Self::control_var(page, i)?;
                // A variable of a page extension, and a Variant, are measured by no cell.
                let declared = &engine.program.objects[part.borrow().object as usize]
                    .globals
                    .get(slot)?
                    .ty;
                let variant = match declared {
                    RtType::Array(_, of) => **of == RtType::Variant,
                    ty => *ty == RtType::Variant,
                };
                if owner.is_some() || variant {
                    return None;
                }
                let inst = self.owner_instance(part, owner);
                let v = Self::var_or_element(&inst.borrow().globals[slot], element);
                let measured = match element {
                    Some(_) => matches!(v, Value::Text(_)),
                    None => matches!(
                        v,
                        Value::Text(_)
                            | Value::Code(_)
                            | Value::Integer(_)
                            | Value::BigInteger(_)
                            | Value::Decimal(_)
                            | Value::Boolean(_)
                            | Value::Date(..)
                            | Value::Time(_)
                            | Value::DateTime(_)
                            | Value::Option(..)
                            | Value::Enum(..)
                    ),
                };
                measured.then_some((i, v))
            })
            .collect()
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
        // Every measured part is `Editable = false`.
        let read_only = (engine.program.objects[object].properties.iter())
            .any(|(k, v)| k.eq_ignore_ascii_case("editable") && v.to_string().eq_ignore_ascii_case("false"));
        measured_type
            && read_only
            && !self.has_source(part)
            && !self.part_linked(part)
            && page.controls.iter().all(|c| c.part_page.is_none())
            && !engine.events.any_subscriber_of(object)
            && !PART_ROW_TRIGGERS.iter().any(|t| self.declares_or_ext_declares(part, t))
            && !BACKGROUND_ANSWERS
                .iter()
                .any(|t| self.declares_or_ext_declares(part, t))
    }

    /// What control `idx` of `st` shows, when the values noted at a host move still stand; `live` is what its variable holds.
    pub(super) fn shown_var(&self, st: &St, idx: usize, live: Value) -> Value {
        let kept = {
            let s = st.borrow();
            let typed = s.shown_vars.typed_read;
            (s.shown_vars.kept.iter())
                // A Boolean and a Decimal are measured through their typed accessors alone.
                .find(|(i, v)| *i == idx && (typed || !matches!(v, Value::Boolean(_) | Value::Decimal(_))))
                .map(|(_, v)| v.clone())
        };
        match kept {
            Some(v) if !ops::compare(&v, &live).is_ok_and(|o| o.is_eq()) && self.part_still_shown(st) => {
                assume(Assumption::SourcelessPartTextKeptAtHostMove);
                v
            }
            _ => live,
        }
    }
}
