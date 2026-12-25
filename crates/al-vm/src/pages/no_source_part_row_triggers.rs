//! A sourceless part's own `CurrPage.Update` beside row triggers, with a part a page extension adds (al-runner issue 10372).
//! `no_source_part_pins.rs` refuses every row trigger outside its measured cells and asks here; assumption
//! `sourceless-part-own-update`.
//!
//! The cells are the `Sib_HostAGR_*`, `Sib_Sub_*`, `Sib_Box_*`, `Sib_All_*` and `Sib_Card_*` ones of corpus PR 2658
//! (testpage/parts/NoSrcPartOwnUpdate.al:4229 to :5702, pages 69190 to 69200 in NoSrcPartOwnUpdateSiblingsPages.al). They
//! agree that the Update adds nothing to any trigger's log, whatever parts stand beside the asking one. The gate checks
//! the ask and the part, and admits the siblings and hosts those cells have. Not admitted: an empty or two-row sibling,
//! `const()`, UpdatePropagation (`Sib_P130_*`) and a trapped `Page.Run` (where this runner logs other triggers than BC: al-runner issue 11649), and
//! counts no cell has (two siblings of one kind, two extension triggers, two link fields).
//!
//! A host or sibling Update before the ask is refused here; one after it by
//! [`Session::refuse_update_after_row_trigger_ask`]: no cell has either.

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
    ///   table, without OnAfterGetCurrRecord of its own, with one page extension's, without find triggers, an extension's
    ///   OnAfterGetRecord or subscribers, on a stored row without an unsaved edit, the ask not from its OnAfterGetRecord;
    /// - the part a CardPart in the FactBoxes without parts, row triggers or subscriber, added by a page extension, without
    ///   UpdatePropagation, hidden when the host opened, shown from the open on (at the open, at each action start and now);
    /// - beside it at most one part of each measured kind, all visible now (`measured_sibling`);
    /// - no page of them asked for an Update, and the host declares none of `HOST_PROPERTIES`.
    pub(in crate::pages) fn row_trigger_shape(&mut self, part: &St, host: &St, route: Route, save: bool) -> bool {
        let engine = self.engine();
        let object = |st: &St| st.borrow().object as usize;
        let page_type = |st: &St| engine.object_facts[object(st)].page_type_lower();
        let host_page = page_of(&engine, host);
        let ext_count = |name: &str| host_page.ext_triggers.iter().filter(|(n, _, _)| n == name).count();
        let running = |kind: TriggerKind| {
            self.pages
                .trigger_kinds
                .iter()
                .any(|t| t.kind == kind && std::ptr::eq(t.page, Rc::as_ptr(host)))
        };
        let asked_from = self.pages.trigger_kinds.last().map(|t| t.kind);
        let document = page_type(host) == "document";
        // A trapped `Page.Run` has a cell (Sib_All_AGCR_UpdFalse_Trap, :5571) but stays refused: this runner runs the
        // host's OnAfterGetRecord less often than BC after the action there (al-runner issue 11649).
        let route_measured = match route {
            Route::Edit => document || page_type(host) == "card",
            Route::View => document,
            _ => false,
        };
        let from_measured = match asked_from {
            Some(TriggerKind::AfterGetCurrRecord) => !save || (document && route == Route::Edit),
            Some(TriggerKind::Action) => !save,
            _ => false,
        };
        if !route_measured
            || !from_measured
            || running(TriggerKind::AfterGetRecord)
            || !self.has_source(host)
            || self.declares(host, "onaftergetcurrrecord")
            || ext_count("onaftergetcurrrecord") != 1
            || ext_count("onaftergetrecord") != 0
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
            if h.cursor != Cursor::Row || h.draft || h.dirty || h.updates_asked != 0 || h.save_record_called {
                return false;
            }
            (h.parts.clone(), h.hidden_parts.clone())
        };
        let [(asking, asking_st)] = &hidden[..] else {
            return false;
        };
        let asking_control = &host_page.controls[*asking];
        if !Rc::ptr_eq(asking_st, part)
            || asking_control.owner.is_none()
            || !asking_control.factbox
            || asking_control.prop("updatepropagation").is_some()
            || page_type(part) != "cardpart"
            || !parts_of(part).is_empty()
            || ROW_TRIGGERS.iter().any(|t| self.declares_or_ext_declares(part, t))
            || engine.events.any_subscriber_of(object(part))
            || !part.borrow().seen_visible
        {
            return false;
        }
        let mut kinds = Vec::new();
        for (idx, sibling) in &shown {
            match self.measured_sibling(host, *idx, &host_page.controls[*idx], sibling) {
                Some(kind) if !kinds.contains(&kind) => kinds.push(kind),
                _ => return false,
            }
        }
        drop(engine);
        let visible = shown
            .iter()
            .map(|(i, _)| *i)
            .chain([*asking])
            .all(|i| matches!(self.control_visible(host, i), Ok(true)));
        if visible {
            part.borrow_mut().row_trigger_ask = true;
        }
        visible
    }

    /// The kind of the part `sibling`, at `control` of the host, if a cell has it beside the asking one:
    /// - a CardPart in the FactBoxes without a source table, link, parts, row triggers or subscriber;
    /// - a ListPart, `Editable = false`, one row, linked by one `field()` alone, without parts, subscriber or
    ///   `SIBLING_PROPERTIES`: outside the FactBoxes with only OnAfterGetRecord, or in them with only
    ///   OnAfterGetCurrRecord.
    fn measured_sibling(&mut self, host: &St, index: usize, control: &ir::Control, sibling: &St) -> Option<Sibling> {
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
        {
            return None;
        }
        if !self.has_source(sibling) {
            return (page_type == "cardpart"
                && control.factbox
                && control.part_link.as_ref().is_none_or(unlinked)
                && triggers.is_empty())
            .then_some(Sibling::Sourceless);
        }
        let read_only = engine.program.objects[object]
            .properties
            .iter()
            .any(|(n, v)| n.eq_ignore_ascii_case("editable") && v.trim().eq_ignore_ascii_case("false"));
        if page_type != "listpart"
            || !read_only
            || !control.part_link.as_ref().is_some_and(measured_link)
            || declares_property(&engine, object, &SIBLING_PROPERTIES)
            || sibling.borrow().window.len() != 1
            || self.source_rows(host, index, control, sibling) != Some(1)
        {
            return None;
        }
        match triggers[..] {
            ["onaftergetrecord"] if !control.factbox && self.declares(sibling, triggers[0]) => Some(Sibling::Lines),
            ["onaftergetcurrrecord"] if control.factbox && self.declares(sibling, triggers[0]) => Some(Sibling::Box),
            _ => None,
        }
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

    /// Refuses a `CurrPage.Update` or `SaveRecord` of the host of a part served above, or of another part of it: no cell has one after the
    /// part's ask.
    pub(in crate::pages) fn refuse_update_after_row_trigger_ask(&self, st: &St) -> Result<(), Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let host = host.as_ref().unwrap_or(st);
        if parts_of(host)
            .iter()
            .any(|p| !Rc::ptr_eq(p, st) && p.borrow().row_trigger_ask)
        {
            return unsupported(
                "CurrPage.Update of a page after a part without a source table asked for its own beside row triggers (not \
                 measured, al-runner issue 10372)",
            );
        }
        Ok(())
    }
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Sibling {
    Sourceless,
    Lines,
    Box,
}

/// Whether the page or a page extension of it declares one of `names`.
fn declares_property(engine: &crate::Engine, object: usize, names: &[&str]) -> bool {
    let extensions = engine.program.objects[object].page.as_ref();
    std::iter::once(object)
        .chain(extensions.into_iter().flat_map(|p| p.extensions.iter().copied()))
        .flat_map(|o| engine.program.objects[o].properties.iter())
        .any(|(n, _)| names.iter().any(|name| n.eq_ignore_ascii_case(name)))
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

/// A SubPageLink of one `field()` entry alone, without SubPageView or Provider.
fn measured_link(link: &PartLink) -> bool {
    matches!(link.entries[..], [LinkEntry::Field(..)]) && link.view.is_none() && link.provider.is_none()
}
