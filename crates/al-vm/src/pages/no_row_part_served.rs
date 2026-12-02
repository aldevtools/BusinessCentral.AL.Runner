//! Rec of a ListPart that shows no row on a top-level Card host, outside the key-field-only shape `empty_part_rec.rs` pins:
//! the cells of corpus PR 1850 (pages/parts/NoRowPart*.al, merged into corpus master, not pinned) and the reporter's repro
//! of al-runner issue 10025, served under Assumption::NoRowPartViewOrNonKeyLink. Rec gets the single values of the part's
//! filters on primary key fields (`filter_stamps`, the rule the pinned shape uses), only when that puts a value on Rec.
//!
//! The two forms of part the evidence holds, each with its own facts (`PartForm`):
//! - the probe's: a part that declares OnOpenPage, OnAfterGetRecord, OnAfterGetCurrRecord and OnNewRecord, each only
//!   logging what Rec holds (NoRowPartListTemp.al:87-113), on a host the test opened with OpenView or OpenEdit
//!   (NoRowPartListTemp.al:4552 `Host.OpenView()`), or after `Host.GoToKey('H2')` (:4575) as the first step on a host opened for
//!   view (`goto` cells); any link and view form of the cells (L1 to L12, V0 to V6);
//! - the reporter's: a part with no trigger, on a host a Page variable ran with SetTableView, SetRecord and Run under a
//!   TestPage Trap, landing at the open; a key Code link `field()` from a Code field of the host, and at most a Boolean
//!   `const(true)` on a field outside the key, in the link, in a SourceTableView of WHERE only, or both.
//!
//! The facts both forms share: the part's own properties and those of its part control are among the ones the cells set
//! (no AutoSplitKey, DelayedInsert, PopulateAllFields, Visible, ...); no page extension trigger and no subscriber of the
//! part's open and record events; every part of the host shows the part's source table; a SourceTableView of WHERE only
//! whose filters are the part's filter group 2, or a SubPageView of WHERE only off the key, never both; every other
//! filter a `field()` or `const()`/`filter()` term of the link; key fields Code or Integer, other fields Code, Integer or
//! Boolean, all stored.
//!
//! The flag goes with the read, not with the landing: the part's instance carries the entry's mark
//! (`Instance::unmeasured`, `single_unmeasured.rs`), so a read of Rec (any global of the part) by name in code, and a
//! test call on the part, marks the entry; a test that never reads the part stays a clean pass. The mark goes when the
//! part reads its view again (`clear_served_part`). Entry points: `Session::served_no_row_part` (by `empty_part_rec`),
//! `Session::mark_served_part`, `Session::clear_served_part`, `Session::served_part_read` (by `dirty_step.rs`).

use super::page_run_close::PageRunCall;
use super::parts::LINK_GROUP;
use super::*;
use al_builtins::assumptions::Assumption;
use al_builtins::filter::FieldFilter;
use al_builtins::page_op::PageMethod;
use al_builtins::value::{RtType, SingleMark};
use al_data::TableDef;

const ENTRY: Assumption = Assumption::NoRowPartViewOrNonKeyLink;

/// The forms of part the evidence holds.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum PartForm {
    /// Corpus PR 1850: the four logging triggers (`PROBE_TRIGGERS`).
    Probe,
    /// al-runner issue 10025, the reporter's repro: no trigger.
    Reporter,
}

/// The page properties the parts of the cells set (NoRowPart*.al, the reporter's pages 51022 and 51025).
const PART_PROPERTIES: [&str; 8] = [
    "PageType",
    "SourceTable",
    "SourceTableTemporary",
    "SourceTableView",
    "InsertAllowed",
    "DeleteAllowed",
    "ApplicationArea",
    "UsageCategory",
];
/// The properties the part controls of the cells set (lower case, as the IR keeps them).
const PART_CONTROL_PROPERTIES: [&str; 3] = ["applicationarea", "subpagelink", "subpageview"];
/// The page events of the part's open and record triggers: no cell subscribes to one.
const PART_EVENTS: [&str; 4] = [
    "onopenpageevent",
    "onaftergetrecordevent",
    "onaftergetcurrrecordevent",
    "onnewrecordevent",
];
/// The triggers of every ListPart of corpus PR 1850 and the tag each logs (NoRowPartListTemp.al:87-113).
const PROBE_TRIGGERS: [(&str, &str); 4] = [
    ("onopenpage", "OOP"),
    ("onaftergetrecord", "AGR"),
    ("onaftergetcurrrecord", "AGCR"),
    ("onnewrecord", "NEW"),
];
/// The procedures the probe's triggers call: the log codeunit's Add and the part's Snap (NoRowPartListTemp.al:38-43, :115-118).
const PROBE_CALLEES: [&str; 2] = [
    r#""«L»".Add: begin if (Buf <> '') then begin Buf := (Buf + ';'); end; Buf := (Buf + Entry); end"#,
    r#""«P»".Snap: begin exit(((((((((Rec."Item No." + '/') + Format(Rec."Line")) + '/') + Format(Rec."Show Line")) + '/') + Rec."Cat") + '/') + Format(Rec."Kind"))); end"#,
];

impl Session {
    /// Whether part `st` of `host`, outside the key-field-only shape, is in a cell of the entry and its filters put a value
    /// on Rec (see the module).
    pub(super) fn served_no_row_part(&mut self, st: &St, host: &St, table: &TableDef) -> Result<bool, Signal> {
        let Some(form) = self.part_form(st, host) else {
            return Ok(false);
        };
        if !(self.host_as_measured(st, host) && self.landing_as_measured(st, host, form)) {
            return Ok(false);
        }
        if !self.filters_as_measured(st, table)? {
            return Ok(false);
        }
        if form == PartForm::Reporter && !self.reporter_link(st, host, table)? {
            return Ok(false);
        }
        Ok(!self.filter_stamps(st)?.1.is_empty())
    }

    /// The form of part `st` (`PartForm`), with the facts both forms share on the part and its control; `None` outside.
    fn part_form(&self, st: &St, host: &St) -> Option<PartForm> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let idx = st.borrow().host.as_ref()?.1;
        let props = (engine.program.objects[object].properties.iter())
            .all(|(k, _)| PART_PROPERTIES.iter().any(|p| k.eq_ignore_ascii_case(p)));
        let control = (page_of(&engine, host).controls[idx].props.iter())
            .all(|(k, _)| PART_CONTROL_PROPERTIES.contains(&k.as_str()));
        let subscribed = PART_EVENTS.iter().any(|e| engine.events.is_subscribed(object, e));
        let page = page_of(&engine, st);
        if !(props && control && !subscribed && page.ext_triggers.is_empty()) {
            return None;
        }
        if page.triggers.is_empty() {
            return Some(PartForm::Reporter);
        }
        self.probe_triggers(object, &page.triggers).then_some(PartForm::Probe)
    }

    /// Whether `triggers` of page `object` are the probe's four, each with its logging body, compared line for line with
    /// the Add and Snap it calls.
    fn probe_triggers(&self, object: usize, triggers: &[(String, usize)]) -> bool {
        use super::pinned_body::{Names, callees_are, routine_text};
        let engine = self.engine();
        let mut names = Names::default();
        triggers.len() == PROBE_TRIGGERS.len()
            && PROBE_TRIGGERS.iter().all(|(name, tag)| {
                let Some(&(_, r)) = triggers.iter().find(|(n, _)| n == name) else {
                    return false;
                };
                let want = format!(r#"var Log: Codeunit "«L»"; begin Log.Add(('{tag}=' + Snap())); end"#);
                let mut callees = Vec::new();
                routine_text(&engine.program, object, r, &mut callees).is_some_and(|text| {
                    names.line_is(&text, &want) && callees_are(&engine, &callees, &PROBE_CALLEES, &mut names)
                })
            })
    }

    /// The host as the cells hold it: a top-level Card on a stored row, every part of which shows the source table of `st`
    /// (the probe's hosts have one part, the reporter's four over one table).
    fn host_as_measured(&self, st: &St, host: &St) -> bool {
        let engine = self.engine();
        let source = |object: usize| {
            let o = &engine.program.objects[object];
            o.rec_slot.and_then(|s| match o.globals.get(s).map(|g| &g.ty) {
                Some(RtType::Record(t, _)) => Some(*t),
                _ => None,
            })
        };
        let own = source(st.borrow().object as usize);
        let h = host.borrow();
        let parts_on_own = (page_of(&engine, host).controls.iter().filter_map(|c| c.part_page))
            .all(|p| own.is_some() && source(p) == own);
        h.host.is_none()
            && h.cursor == Cursor::Row
            && !h.draft
            && engine.object_facts[h.object as usize].page_type == Some(al_ir::PageType::Card)
            && parts_on_own
    }

    /// The landing as the form's evidence holds it (see the module).
    fn landing_as_measured(&self, st: &St, host: &St, form: PartForm) -> bool {
        let (view, edit, trapped) = {
            let h = host.borrow();
            let trapped = h.caught_by_trap
                && !h.modal
                && h.trapped_run == Some(PageRunCall::VariableAfterSetTableViewAndSetRecord);
            (h.test_open_view(), h.test_open_edit(), trapped)
        };
        match form {
            PartForm::Probe if self.part_open_running => view || edit,
            PartForm::Probe => {
                self.goto_key_of_view_host(host) && view && self.first_host_step(st, host, PageMethod::GoToKey)
            }
            PartForm::Reporter => self.part_open_running && trapped,
        }
    }

    /// The part's views and filters as the cells hold them (see the module).
    fn filters_as_measured(&mut self, st: &St, table: &TableDef) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let rec = self.page_rec(st);
        let sub_view = self.sub_page_view(st).map(|v| crate::views::sub_page_view_text(&v));
        let own_view = self.object_property(object, "SourceTableView");
        if sub_view.is_some() && own_view.is_some() {
            return Ok(false);
        }
        let view_filters = match own_view {
            None => Vec::new(),
            Some(raw) => {
                let view = crate::views::page_source_view(table, &crate::views::property_view(&raw))?.view;
                if !where_only(&view) {
                    return Ok(false);
                }
                self.filters_of_view(&rec, table, &view, 2, (false, false))?
            }
        };
        let group2: Vec<FieldFilter> = rec.borrow().filters.iter().filter(|f| f.group == 2).cloned().collect();
        if !crate::records::same_filters(&group2, &view_filters) {
            return Ok(false);
        }
        if let Some(view) = sub_view {
            if !where_only(&view) {
                return Ok(false);
            }
            let filters = self.filters_of_view(&rec, table, &view, LINK_GROUP, (false, true))?;
            if filters.iter().any(|f| table.keys[0].contains(&f.field)) {
                return Ok(false);
            }
        }
        let measured_type = |pos: usize| {
            let f = &table.fields[pos];
            let key = table.keys[0].contains(&pos);
            f.stored
                && match f.ty {
                    RtType::Code(_) | RtType::Integer => true,
                    RtType::Boolean => !key,
                    _ => false,
                }
        };
        let terms = self.part_link(st).is_some_and(|l| {
            l.entries
                .iter()
                .all(|e| matches!(e, ir::LinkEntry::Field(..) | ir::LinkEntry::Filter(..)))
        });
        let r = rec.borrow();
        Ok(terms
            && r.filters
                .iter()
                .all(|f| (f.group == LINK_GROUP || f.group == 2) && measured_type(f.field)))
    }

    /// The reporter's link and view (ReproLinkCard.Page.al, ReproLinkLines.Page.al): one key Code link `field()` from a
    /// Code field of the host, at most one Boolean `const(true)` link term off the key, and either no SourceTableView or
    /// `where(<Boolean field off the key> = const(true))`; no SubPageView.
    fn reporter_link(&mut self, st: &St, host: &St, table: &TableDef) -> Result<bool, Signal> {
        let Some(link) = self.part_link(st) else {
            return Ok(false);
        };
        let host_table = self.table(&self.page_rec(host))?;
        let is_code = |t: &TableDef, pos: usize| matches!(t.fields.get(pos).map(|f| &f.ty), Some(RtType::Code(_)));
        let off_key_bool =
            |pos: usize| !table.keys[0].contains(&pos) && matches!(table.fields[pos].ty, RtType::Boolean);
        let mut key_terms = 0;
        let mut const_terms = 0;
        for (i, e) in link.entries.iter().enumerate() {
            match e {
                ir::LinkEntry::Field(pf, hf)
                    if table.keys[0].contains(pf) && is_code(table, *pf) && is_code(&host_table, *hf) =>
                {
                    key_terms += 1
                }
                ir::LinkEntry::Filter(pf, text)
                    if link.consts.contains(&i) && off_key_bool(*pf) && text.trim().eq_ignore_ascii_case("true") =>
                {
                    const_terms += 1
                }
                _ => return Ok(false),
            }
        }
        let object = st.borrow().object as usize;
        let view = match self.object_property(object, "SourceTableView") {
            None => true,
            Some(raw) => (0..table.fields.len())
                .filter(|&pos| off_key_bool(pos))
                .any(|pos| squeezed(&raw) == format!("where({}=const(true))", squeezed(&table.fields[pos].name))),
        };
        Ok(key_terms == 1 && const_terms <= 1 && view && link.view.is_none())
    }

    /// The part control's link of part `st`.
    fn part_link(&self, st: &St) -> Option<ir::PartLink> {
        let (host, idx) = st.borrow().host.clone()?;
        let host = host.upgrade()?;
        let engine = self.engine();
        page_of(&engine, &host).controls[idx].part_link.clone()
    }

    /// The filters `view` sets in filter group `group` on a copy of `rec` without filters and without its page view mark, applied
    /// as the part's open applies it (`set_view_in` with `keep_unnamed` and `order_needs_key`).
    fn filters_of_view(
        &mut self,
        rec: &Rec,
        table: &TableDef,
        view: &str,
        group: i32,
        (keep_unnamed, order_needs_key): (bool, bool),
    ) -> Result<Vec<FieldFilter>, Signal> {
        let copy = Rc::new(RefCell::new(rec.borrow().clone()));
        {
            let mut c = copy.borrow_mut();
            c.filters.clear();
            c.page_view = Default::default();
        }
        self.set_view_in(&copy, table, view, Some(group), keep_unnamed, order_needs_key, false)?;
        let filters = copy
            .borrow()
            .filters
            .iter()
            .filter(|f| f.group == group)
            .cloned()
            .collect();
        Ok(filters)
    }

    /// Part `st` was served (`served_no_row_part`): its instance carries the entry's mark, so a read of Rec marks the entry.
    pub(super) fn mark_served_part(&self, st: &St) {
        if let Some(inst) = &st.borrow().instance {
            inst.borrow_mut().unmeasured = Some(SingleMark::Assumed(ENTRY));
        }
    }

    /// Part `st` reads its view again: the values `mark_served_part` marked are gone from Rec.
    pub(super) fn clear_served_part(&self, st: &St) {
        if let Some(inst) = &st.borrow().instance {
            let mut i = inst.borrow_mut();
            if matches!(i.unmeasured, Some(SingleMark::Assumed(ENTRY))) {
                i.unmeasured = None;
            }
        }
    }

    /// A test call on page `st` (a read of a control, an action, a page method): when `st` is a served part, a read of what
    /// it holds, which marks the entry.
    pub(super) fn served_part_read(&self, st: &St) {
        let marked = (st.borrow().instance.as_ref())
            .is_some_and(|i| matches!(i.borrow().unmeasured, Some(SingleMark::Assumed(ENTRY))));
        if marked {
            al_builtins::assumptions::assume(ENTRY);
        }
    }
}

/// A view of WHERE only, no SORTING or ORDER.
fn where_only(v: &str) -> bool {
    crate::views::view_clauses(v)
        == crate::views::ViewClauses {
            sorting: false,
            order: false,
            filters: true,
        }
}

/// `s` lower case, without white space and double quotes.
fn squeezed(s: &str) -> String {
    s.chars()
        .filter(|c| !c.is_whitespace() && *c != '"')
        .flat_map(char::to_lowercase)
        .collect()
}
