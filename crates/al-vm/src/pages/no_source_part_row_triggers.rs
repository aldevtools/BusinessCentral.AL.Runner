//! The one shape in which a sourceless part's own `CurrPage.Update(false)` is served beside row triggers: a Document whose
//! subform, FactBox and itself have row triggers, with a part a page extension adds (al-runner issue 10372).
//! `no_source_part_pins.rs` refuses every row trigger outside its measured cells and asks here; assumption
//! `sourceless-part-own-update`.
//!
//! The cells are the `Sib_All_*` ones of corpus PR 2658 (testpage/parts/NoSrcPartOwnUpdate.al:4532, :5204, :5452 and
//! :5702, pages 69196 and 69197 in NoSrcPartOwnUpdateSiblingsPages.al): the part's Update adds nothing to any trigger's
//! log. Each condition below is a fact those cells share; a shape without it is refused. The `Sib_P130_*` cells (empty
//! FactBox, two subform rows, `const()`, UpdatePropagation) stay refused while this runner logs other triggers than BC on
//! their pages (al-runner issue 11649).

use al_ir::{self as ir, LinkEntry, PartLink};

use super::code_close_veto::TriggerKind;
use super::no_source_part_pins::{ROW_TRIGGERS, Route, parts_of};
use super::*;

impl Session {
    /// Whether the ask of `part` on `host`, opened on `route`, is in the measured shape:
    /// - a Document opened with OpenEdit or OpenView, over a table, its own OnAfterGetRecord, no OnAfterGetCurrRecord of
    ///   its own, one page extension's OnAfterGetCurrRecord, no find trigger, no OnAfterGetRecord from an extension, no
    ///   subscriber, the ask not coming from within its OnAfterGetRecord, on a stored row without an unsaved edit;
    /// - the part a CardPart without parts, row triggers or subscriber, added by a page extension, without
    ///   UpdatePropagation, hidden when the host opened and visible now;
    /// - beside it exactly two parts, the host page's own ListParts, shown, `Editable = false`, one row each, linked by
    ///   one `field()` alone, without UpdatePropagation: one outside the FactBoxes with only OnAfterGetRecord, and one in
    ///   the FactBoxes with only OnAfterGetCurrRecord;
    /// - neither the host nor those two asked for an Update themselves or declares a property that changes which rows a
    ///   page reads, when it reads them or what it may write (`HOST_PROPERTIES`, `SIBLING_PROPERTIES`).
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
                || !control.part_link.as_ref().is_some_and(measured_link)
                || update_propagation(control).is_some()
                || !engine.program.objects[object(sibling)]
                    .properties
                    .iter()
                    .any(|(n, v)| n.eq_ignore_ascii_case("editable") && v.trim().eq_ignore_ascii_case("false"))
                || page_type(sibling) != "listpart"
                || declared != [trigger]
                || !self.declares(sibling, trigger)
                || !parts_of(sibling).is_empty()
                || engine.events.any_subscriber_of(object(sibling))
            {
                return false;
            }
        }
        // The page's own and every page extension's.
        let declares_property = |st: &St, names: &[&str]| {
            let extensions = engine.program.objects[object(st)].page.as_ref();
            std::iter::once(object(st))
                .chain(extensions.into_iter().flat_map(|p| p.extensions.iter().copied()))
                .flat_map(|o| engine.program.objects[o].properties.iter())
                .any(|(n, _)| names.iter().any(|name| n.eq_ignore_ascii_case(name)))
        };
        if declares_property(host, &HOST_PROPERTIES)
            || [&content.1, &fact_box.1]
                .into_iter()
                .any(|st| declares_property(st, &SIBLING_PROPERTIES))
            || [host, &content.1, &fact_box.1]
                .into_iter()
                .any(|st| st.borrow().updates_asked != 0)
        {
            return false;
        }
        let (content, fact_box) = (content.1.clone(), fact_box.1.clone());
        drop(engine);
        [content, fact_box]
            .iter()
            .all(|st| matches!(self.view_row_count(st), Ok(1)))
    }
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

/// The `UpdatePropagation` a part control declares.
fn update_propagation(control: &ir::Control) -> Option<&str> {
    control.props.iter().find_map(|(n, v)| match v {
        ir::PropVal::Lit(text) if n.eq_ignore_ascii_case("updatepropagation") => Some(text.trim()),
        _ => None,
    })
}

/// A SubPageLink of one `field()` entry alone, without SubPageView or Provider.
fn measured_link(link: &PartLink) -> bool {
    matches!(link.entries[..], [LinkEntry::Field(..)]) && link.view.is_none() && link.provider.is_none()
}
