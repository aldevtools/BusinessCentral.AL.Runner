//! A sourceless part's own `CurrPage.Update` beside row triggers, with a part a page extension adds (al-runner issue 10372).
//! `no_source_part_pins.rs` refuses every row trigger outside its measured cells and asks here; assumption
//! `sourceless-part-own-update`.
//!
//! The cells are the `Sib_HostAGR_*`, `Sib_Sub_*`, `Sib_Box_*`, `Sib_All_*` and `Sib_Card_*` ones of corpus PR 2658
//! (testpage/parts/NoSrcPartOwnUpdate.al:4229 to :5702, pages 69190 to 69200 in NoSrcPartOwnUpdateSiblingsPages.al) and the
//! `Cnt_*` ones of corpus PR 2765. They agree that the Update adds nothing to any trigger's log, whatever parts stand beside
//! the asking one; `Cnt_*` with two and three of each sibling, hidden part and extension, so no count of those is a limit.
//! The gate checks the ask and the part, and admits the siblings and hosts those cells have. Not admitted: an empty or
//! two-row sibling, `const()`, UpdatePropagation (`Sib_P130_*`), a trapped `Page.Run`, and a SubPageLink of three entries
//! (`Cnt_2L3_*`; this runner logs other triggers than BC there, al-runner issue 11649). Its third entry is over a Boolean
//! field, so a Boolean link is not admitted either, and two entries only over the measured Integer and Text.
//! A sibling that read at a host move keeping its link is not admitted: BC reads none in the measured GoToRecord
//! shape (`goto_record_same_link.rs`, the `Lnk_*` cells), and other unchanged links are not measured.
//!
//! A host or sibling Update, or a SaveRecord of any of these pages, before the ask is refused here; one after it by
//! [`Session::refuse_update_after_row_trigger_ask`]: no cell has either. A hidden part's later Update never gets there
//! (`hidden_part_update.rs`).

use al_builtins::value::RtType;
use al_ir::{self as ir, LinkEntry, PartLink};

use super::code_close_veto::TriggerKind;
use super::no_source_part_pins::{ROW_TRIGGERS, Route, parts_of};
use super::parts::LINK_GROUP;
use super::*;

impl Session {
    /// Whether the ask of `part` on `host`, opened on `route`, is one the cells measure:
    /// - the ask from an action's OnAction, or from the OnAfterGetCurrRecord a page extension has (`save`: only the latter,
    ///   on a Document after OpenEdit);
    /// - a Document opened with OpenEdit or OpenView, or a Card with OpenEdit, over a
    ///   table, without OnAfterGetCurrRecord of its own, with page extensions', without find triggers, an extension's
    ///   OnAfterGetRecord or subscribers, on a stored row without an unsaved edit, the ask not from its OnAfterGetRecord,
    ///   and from an OnAfterGetCurrRecord only from the first extension's;
    /// - the part a CardPart in the FactBoxes without parts, row triggers or subscriber, added by a page extension, without
    ///   UpdatePropagation, hidden when the host opened, shown from the open on (at the open, at each action start and now);
    /// - the other hidden parts like it, not visible at the open, at any action start or now;
    /// - beside it parts of the measured kinds, all visible now (`measured_sibling`);
    /// - the host and the siblings asked for no Update, none of the pages for a SaveRecord, and the host declares none of `HOST_PROPERTIES`.
    pub(in crate::pages) fn row_trigger_shape(&mut self, part: &St, host: &St, route: Route, save: bool) -> bool {
        let engine = self.engine();
        let object = |st: &St| st.borrow().object as usize;
        let page_type = |st: &St| engine.object_facts[object(st)].page_type_lower();
        let host_page = page_of(&engine, host);
        let ext_of = |name: &str| {
            let found = host_page.ext_triggers.iter().find(|(n, _, _)| n == name);
            found.map(|(_, ext, _)| *ext)
        };
        let running = |kind: TriggerKind| {
            self.pages
                .trigger_kinds
                .iter()
                .any(|t| t.kind == kind && std::ptr::eq(t.page, Rc::as_ptr(host)))
        };
        let asked_from = self
            .pages
            .trigger_kinds
            .last()
            .map(|t| (t.kind, self.frames.get(t.frame).copied()));
        let document = page_type(host) == "document";
        // A trapped `Page.Run` has a cell (Sib_All_AGCR_UpdFalse_Trap, :5571) but stays refused: this runner runs the
        // host's OnAfterGetRecord less often than BC after the action there (al-runner issue 11649).
        let route_measured = match route {
            Route::Edit => document || page_type(host) == "card",
            Route::View => document,
            _ => false,
        };
        let from_measured = match asked_from {
            Some((TriggerKind::AfterGetCurrRecord, running)) => {
                running == ext_of("onaftergetcurrrecord") && (!save || (document && route == Route::Edit))
            }
            Some((TriggerKind::Action, _)) => !save,
            _ => false,
        };
        if !route_measured
            || !from_measured
            || running(TriggerKind::AfterGetRecord)
            || !self.has_source(host)
            || self.declares(host, "onaftergetcurrrecord")
            || ext_of("onaftergetcurrrecord").is_none()
            || !one_app(&engine, host_page, "onaftergetcurrrecord")
            || ext_of("onaftergetrecord").is_some()
            || engine.events.any_subscriber_of(object(host))
            || ["onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(host, t))
            || declares_property(&engine, object(host), &HOST_PROPERTIES)
        {
            return false;
        }
        let (shown, hidden) = {
            let h = host.borrow();
            if h.cursor != Cursor::Row || h.draft || h.dirty || h.updates_asked != 0 || h.saves_asked != 0 {
                return false;
            }
            (h.parts.clone(), h.hidden_parts.clone())
        };
        let Some((asking, _)) = hidden.iter().find(|(_, st)| Rc::ptr_eq(st, part)) else {
            return false;
        };
        for (idx, st) in &hidden {
            let asking = Rc::ptr_eq(st, part);
            let control = &host_page.controls[*idx];
            if !self.measured_hidden(control, st, asking)
                || (!asking && !matches!(self.visible_keeping_view(host, *idx), Ok(false)))
            {
                return false;
            }
        }
        for (idx, sibling) in &shown {
            if !self.measured_sibling(host, *idx, &host_page.controls[*idx], sibling) {
                return false;
            }
        }
        drop(engine);
        let visible = shown
            .iter()
            .map(|(i, _)| *i)
            .chain([*asking])
            .all(|i| matches!(self.visible_keeping_view(host, i), Ok(true)));
        if visible {
            part.borrow_mut().row_trigger_ask = true;
        }
        visible
    }

    /// Whether the hidden part at `control` is as the cells have it: a CardPart in the FactBoxes a page extension adds,
    /// without a source table, UpdatePropagation, parts, row triggers or subscriber; the `asking` one shown since the open, any other not at
    /// the open or at an action start.
    fn measured_hidden(&self, control: &ir::Control, st: &St, asking: bool) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        control.owner.is_some()
            && !self.has_source(st)
            && st.borrow().saves_asked == 0
            && control.factbox
            && control.prop("updatepropagation").is_none()
            && engine.object_facts[object].page_type_lower() == "cardpart"
            && parts_of(st).is_empty()
            && !ROW_TRIGGERS.iter().any(|t| self.declares_or_ext_declares(st, t))
            && !engine.events.any_subscriber_of(object)
            && match asking {
                true => st.borrow().seen_visible,
                false => !st.borrow().seen_visible && !st.borrow().shown_since_open,
            }
    }

    /// Whether a cell has the part `sibling`, at `control` of the host, beside the asking one:
    /// - a CardPart in the FactBoxes without a source table, link, parts, row triggers or subscriber;
    /// - a ListPart, `Editable = false`, one row loaded and one in its source, a link as `measured_link` has it, without
    ///   parts, subscriber or `SIBLING_PROPERTIES`: outside the FactBoxes with only OnAfterGetRecord, or in them with only
    ///   OnAfterGetCurrRecord.
    fn measured_sibling(&mut self, host: &St, index: usize, control: &ir::Control, sibling: &St) -> bool {
        let engine = self.engine();
        let object = sibling.borrow().object as usize;
        let page_type = engine.object_facts[object].page_type_lower();
        let triggers: Vec<&str> = ROW_TRIGGERS
            .into_iter()
            .filter(|t| self.declares_or_ext_declares(sibling, t))
            .collect();
        if control.owner.is_some()
            || control.prop("updatepropagation").is_some()
            || !parts_of(sibling).is_empty()
            || engine.events.any_subscriber_of(object)
            || sibling.borrow().updates_asked != 0
            || sibling.borrow().saves_asked != 0
            // Read at a host move that kept its link: the runner may have run triggers BC does not.
            || sibling.borrow().read_at_unchanged_link
        {
            return false;
        }
        if !self.has_source(sibling) {
            return page_type == "cardpart"
                && control.factbox
                && control.part_link.as_ref().is_none_or(unlinked)
                && triggers.is_empty();
        }
        let read_only = engine.program.objects[object]
            .properties
            .iter()
            .any(|(n, v)| n.eq_ignore_ascii_case("editable") && v.trim().eq_ignore_ascii_case("false"));
        if page_type != "listpart"
            || !read_only
            || !control
                .part_link
                .as_ref()
                .is_some_and(|l| self.measured_link(sibling, l))
            || declares_property(&engine, object, &SIBLING_PROPERTIES)
            || self.will_reread_unchanged_link(host, index, sibling).unwrap_or(true)
            || sibling.borrow().window.len() != 1
            || self.source_rows(host, index, control, sibling) != Some(1)
        {
            return false;
        }
        match triggers[..] {
            ["onaftergetrecord"] => !control.factbox && self.declares(sibling, triggers[0]),
            ["onaftergetcurrrecord"] => control.factbox && self.declares(sibling, triggers[0]),
            _ => false,
        }
    }

    /// A SubPageLink of one `field()` entry over an Integer, Code, Text or Option field (the types a cell changes between
    /// host rows), or of two over an Integer and a Text field,
    /// without SubPageView or Provider.
    fn measured_link(&mut self, sibling: &St, link: &PartLink) -> bool {
        let rec = self.page_rec(sibling);
        let Ok(table) = self.table(&rec) else { return false };
        let types: Vec<Option<&RtType>> = link
            .entries
            .iter()
            .map(|e| match e {
                LinkEntry::Field(part, _) => Some(&table.fields[*part].ty),
                _ => None,
            })
            .collect();
        let measured = match types[..] {
            [Some(one)] => matches!(
                one,
                RtType::Integer | RtType::Code(_) | RtType::Text(_) | RtType::Option(_)
            ),
            [Some(RtType::Integer), Some(RtType::Text(_))] | [Some(RtType::Text(_)), Some(RtType::Integer)] => true,
            _ => false,
        };
        measured && link.view.is_none() && link.provider.is_none()
    }

    /// The rows the source of part `st` holds now for the host's current row (the window holds those loaded earlier, and
    /// the part's filters may still name an earlier row), counted as no read of the session. `None` when the runner cannot
    /// tell.
    fn source_rows(&mut self, host: &St, index: usize, control: &ir::Control, st: &St) -> Option<usize> {
        let (link, fields) = self.link_filters(host, index, st, control.part_link.as_ref()?).ok()?;
        let rec = self.page_rec(st);
        let (table, mut filters) = {
            let r = rec.borrow();
            (r.table, r.filters.clone())
        };
        filters.retain(|f| !(f.group == LINK_GROUP && fields.contains(&f.field)));
        filters.extend(link);
        let t = self.engine.tables[table as usize].clone()?;
        let cx = self.cx_for(&rec, &t).ok()?;
        let store = self.store_for(&rec).ok()?;
        store.read_silently(|s| s.count(&cx, &t, &filters).ok())
    }

    /// Refuses a `CurrPage.Update` or `SaveRecord` (`save_record`) of the host of a part served above or of its parts: no cell
    /// has one after the part's ask, but for the asking part's own `Update`. A hidden part's `CurrPage.Update` never gets here
    /// (`hidden_part_update.rs`).
    pub(in crate::pages) fn refuse_update_after_row_trigger_ask(
        &self,
        st: &St,
        save_record: bool,
    ) -> Result<(), Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let host = host.as_ref().unwrap_or(st);
        if parts_of(host)
            .iter()
            .any(|p| (save_record || !Rc::ptr_eq(p, st)) && p.borrow().row_trigger_ask)
        {
            return unsupported(
                "CurrPage.Update of a page after a part without a source table asked for its own beside row triggers (not \
                 measured, al-runner issue 10372)",
            );
        }
        Ok(())
    }
}

/// Whether the page or a page extension of it declares one of `names`.
fn declares_property(engine: &crate::Engine, object: usize, names: &[&str]) -> bool {
    let extensions = engine.program.objects[object].page.as_ref();
    std::iter::once(object)
        .chain(extensions.into_iter().flat_map(|p| p.extensions.iter().copied()))
        .flat_map(|o| engine.program.objects[o].properties.iter())
        .any(|(n, _)| names.iter().any(|name| n.eq_ignore_ascii_case(name)))
}

/// Whether the page extensions that declare trigger `name` are of one app; no cell has the order of two apps.
fn one_app(engine: &crate::Engine, page: &ir::Page, name: &str) -> bool {
    let mut apps = page
        .ext_triggers
        .iter()
        .filter(|(n, _, _)| n == name)
        .map(|(_, ext, _)| engine.program.objects[*ext].app);
    let first = apps.next();
    apps.all(|app| Some(app) == first)
}

/// Page properties of the host that no cell varies from their default.
const HOST_PROPERTIES: [&str; 11] = [
    "sourcetabletemporary",
    "sourcetableview",
    "refreshonactivate",
    "insertallowed",
    "delayedinsert",
    "modifyallowed",
    "deleteallowed",
    "editable",
    "autosplitkey",
    "multiplenewlines",
    "linksallowed",
];

/// The same for the two parts beside the asking one, whose `Editable = false` every cell has.
const SIBLING_PROPERTIES: [&str; 9] = [
    "sourcetabletemporary",
    "sourcetableview",
    "refreshonactivate",
    "insertallowed",
    "delayedinsert",
    "modifyallowed",
    "deleteallowed",
    "autosplitkey",
    "multiplenewlines",
];

/// No SubPageLink, SubPageView or Provider.
fn unlinked(link: &PartLink) -> bool {
    link.entries.is_empty() && link.view.is_none() && link.provider.is_none()
}
