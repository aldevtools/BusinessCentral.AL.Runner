//! The one shape in which a sourceless part's own `CurrPage.Update(false)` is served beside row triggers: Posted Sales
//! Shipment with a FactBox a page extension adds (al-runner issue 10372). `no_source_part_pins.rs` refuses every row trigger
//! outside its measured cells and asks here; assumption `sourceless-part-own-update`.
//!
//! The cells are `Sib_All_*` and `Sib_P130_*` of corpus PR 2658 (testpage/parts/NoSrcPartOwnUpdate.al, pages in
//! NoSrcPartOwnUpdateSiblingsPages.al): the part's Update adds nothing to any trigger's log. Each condition below is a fact
//! those cells share; a shape without it is refused.

use al_ir::{self as ir, LinkEntry, PartLink};

use super::code_close_veto::TriggerKind;
use super::no_source_part_pins::{ROW_TRIGGERS, Route, parts_of};
use super::*;

impl Session {
    /// Whether the ask of `part` on `host`, opened on `route`, is in the measured shape:
    /// - a Document opened with OpenEdit or OpenView, over a table, its own OnAfterGetRecord, no OnAfterGetCurrRecord of
    ///   its own, one page extension's OnAfterGetCurrRecord, no find trigger, no OnAfterGetRecord from an extension, no
    ///   subscriber, the ask not coming from within its OnAfterGetRecord;
    /// - the part a CardPart without parts, row triggers or subscriber, added by a page extension, hidden when the host
    ///   opened and visible now, without UpdatePropagation;
    /// - beside it exactly two parts, the host page's own ListParts, shown: one outside the FactBoxes with only
    ///   OnAfterGetRecord, linked by one `field()`, and one in the FactBoxes with only OnAfterGetCurrRecord, linked by one
    ///   `field()`; a `const()` beside it goes with `UpdatePropagation = Both`, and neither part otherwise declares one;
    /// - the host on a stored row, no unsaved edit; the first of those parts with a row, the second with at most one;
    /// - neither the host nor those two asked for an Update themselves, none reads a temporary table or declares a
    ///   SourceTableView or RefreshOnActivate, and the host declares no DelayedInsert, ModifyAllowed, DeleteAllowed,
    ///   Editable, AutoSplitKey or MultipleNewLines.
    pub(in crate::pages) fn row_trigger_shape(&mut self, part: &St, host: &St, route: Route) -> bool {
        let engine = self.engine();
        let object = |st: &St| st.borrow().object as usize;
        let page_type = |st: &St| engine.object_facts[object(st)].page_type_lower();
        let host_page = page_of(&engine, host);
        let ext_count = |name: &str| host_page.ext_triggers.iter().filter(|(n, _, _)| n == name).count();
        let asked_in_host_agr = self
            .pages
            .trigger_kinds
            .iter()
            .any(|t| t.kind == TriggerKind::AfterGetRecord && std::ptr::eq(t.page, Rc::as_ptr(host)));
        if !matches!(route, Route::Edit | Route::View)
            || page_type(host) != "document"
            || !self.has_source(host)
            || !self.declares(host, "onaftergetrecord")
            || self.declares(host, "onaftergetcurrrecord")
            || ext_count("onaftergetcurrrecord") != 1
            || ext_count("onaftergetrecord") != 0
            || asked_in_host_agr
            || engine.events.any_subscriber_of(object(host))
            || ["onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(host, t))
        {
            return false;
        }
        let (shown, hidden) = {
            let h = host.borrow();
            (h.parts.clone(), h.hidden_parts.clone())
        };
        let [(asking, asking_st)] = &hidden[..] else {
            return false;
        };
        {
            let h = host.borrow();
            if h.cursor != Cursor::Row || h.draft || h.dirty {
                return false;
            }
        }
        let asking_control = &host_page.controls[*asking];
        if !Rc::ptr_eq(asking_st, part)
            || asking_control.owner.is_none()
            || update_propagation(asking_control).is_some()
            || page_type(part) != "cardpart"
            || !parts_of(part).is_empty()
            || ROW_TRIGGERS.iter().any(|t| self.declares_or_ext_declares(part, t))
            || engine.events.any_subscriber_of(object(part))
            || !matches!(self.control_visible(host, *asking), Ok(true))
        {
            return false;
        }
        let [first, second] = &shown[..] else {
            return false;
        };
        let (content, fact_box) = if host_page.controls[first.0].factbox {
            (second, first)
        } else {
            (first, second)
        };
        for ((idx, sibling), in_fact_box, trigger) in [
            (content, false, "onaftergetrecord"),
            (fact_box, true, "onaftergetcurrrecord"),
        ] {
            let control = &host_page.controls[*idx];
            let declared: Vec<&str> = ROW_TRIGGERS
                .into_iter()
                .filter(|t| self.declares_or_ext_declares(sibling, t))
                .collect();
            if control.factbox != in_fact_box
                || control.owner.is_some()
                || !control.part_link.as_ref().is_some_and(|link| {
                    let both = update_propagation(control).is_some_and(|v| v.eq_ignore_ascii_case("both"));
                    measured_link(link, in_fact_box) && link.consts.is_empty() != both
                })
                || !in_fact_box && update_propagation(control).is_some()
                || page_type(sibling) != "listpart"
                || declared != [trigger]
                || !self.declares(sibling, trigger)
                || !parts_of(sibling).is_empty()
                || engine.events.any_subscriber_of(object(sibling))
            {
                return false;
            }
        }
        let declares_property = |st: &St, names: &[&str]| {
            engine.program.objects[object(st)].properties.iter().any(|(n, v)| {
                names.iter().any(|name| n.eq_ignore_ascii_case(name))
                    && !(n.eq_ignore_ascii_case("sourcetabletemporary") && !v.trim().eq_ignore_ascii_case("true"))
            })
        };
        if declares_property(host, &HOST_PROPERTIES)
            || [host, &content.1, &fact_box.1]
                .into_iter()
                .any(|st| st.borrow().updates_asked != 0 || declares_property(st, &VIEW_PROPERTIES))
        {
            return false;
        }
        let (content, fact_box) = (content.1.clone(), fact_box.1.clone());
        drop(engine);
        matches!(self.view_row_count(&content), Ok(rows) if rows >= 1)
            && matches!(self.view_row_count(&fact_box), Ok(rows) if rows <= 1)
    }
}

/// Page properties that change which rows a page reads or when it reads them again.
const VIEW_PROPERTIES: [&str; 3] = ["sourcetabletemporary", "sourcetableview", "refreshonactivate"];

/// Page properties of the host that no cell varies from their default.
const HOST_PROPERTIES: [&str; 6] = [
    "delayedinsert",
    "modifyallowed",
    "deleteallowed",
    "editable",
    "autosplitkey",
    "multiplenewlines",
];

/// The `UpdatePropagation` a part control declares.
fn update_propagation(control: &ir::Control) -> Option<&str> {
    control.props.iter().find_map(|(n, v)| match v {
        ir::PropVal::Lit(text) if n.eq_ignore_ascii_case("updatepropagation") => Some(text.trim()),
        _ => None,
    })
}

/// A SubPageLink with exactly one `field()` entry and, on a FactBox (`in_fact_box`), at most one `const()` entry, without
/// SubPageView or Provider.
fn measured_link(link: &PartLink, in_fact_box: bool) -> bool {
    let fields = link
        .entries
        .iter()
        .filter(|e| matches!(e, LinkEntry::Field(..)))
        .count();
    fields == 1
        && link.consts.len() <= 1
        && link.view.is_none()
        && link.provider.is_none()
        && link.entries.iter().enumerate().all(|(at, entry)| match entry {
            LinkEntry::Field(..) => true,
            LinkEntry::Filter(..) => in_fact_box && link.consts.contains(&at),
            LinkEntry::FieldFilter(..) => false,
        })
}
