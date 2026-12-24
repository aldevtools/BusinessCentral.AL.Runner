//! The one shape in which a sourceless part's own `CurrPage.Update(false)` is served beside row triggers: Posted Sales
//! Shipment with a FactBox a page extension adds (al-runner issue 10372). `no_source_part_pins.rs` refuses every row trigger
//! outside its measured cells and asks here; assumption `sourceless-part-own-update`.
//!
//! The cells are `Sib_All_*` and `Sib_P130_*` of corpus PR 2658 (testpage/parts/NoSrcPartOwnUpdate.al, pages in
//! NoSrcPartOwnUpdateSiblingsPages.al): the part's Update adds nothing to any trigger's log. Each condition below is a fact
//! those cells share; a shape without it is refused.

use al_ir::{LinkEntry, PartLink};

use super::code_close_veto::TriggerKind;
use super::no_source_part_pins::{ROW_TRIGGERS, Route, parts_of};
use super::*;

impl Session {
    /// Whether the ask of `part` on `host`, opened on `route`, is in the measured shape:
    /// - a Document opened with OpenEdit or OpenView, over a table, its own OnAfterGetRecord, no OnAfterGetCurrRecord of
    ///   its own, one page extension's OnAfterGetCurrRecord, no find trigger, no OnAfterGetRecord from an extension, no
    ///   subscriber, the ask not coming from within its OnAfterGetRecord;
    /// - the part a CardPart without parts, row triggers or subscriber, added by a page extension, hidden when the host
    ///   opened and visible now;
    /// - beside it exactly two parts, the host page's own ListParts, shown: one outside the FactBoxes with only
    ///   OnAfterGetRecord, linked by one `field()`, and one in the FactBoxes with only OnAfterGetCurrRecord, linked by one
    ///   `field()` and possibly `const()`;
    /// - neither the host nor those two asked for an Update themselves, and none reads a temporary table.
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
        let asking_control = &host_page.controls[*asking];
        if !Rc::ptr_eq(asking_st, part)
            || asking_control.owner.is_none()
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
                || !control
                    .part_link
                    .as_ref()
                    .is_some_and(|link| measured_link(link, in_fact_box))
                || page_type(sibling) != "listpart"
                || declared != [trigger]
                || !self.declares(sibling, trigger)
                || !parts_of(sibling).is_empty()
                || engine.events.any_subscriber_of(object(sibling))
            {
                return false;
            }
        }
        [host, &content.1, &fact_box.1].into_iter().all(|st| {
            st.borrow().updates_asked == 0
                && !engine.program.objects[object(st)].properties.iter().any(|(n, v)| {
                    n.eq_ignore_ascii_case("sourcetabletemporary") && v.trim().eq_ignore_ascii_case("true")
                })
        })
    }
}

/// A SubPageLink with exactly one `field()` entry and, on a FactBox (`in_fact_box`), any `const()` entries, without
/// SubPageView or Provider.
fn measured_link(link: &PartLink, in_fact_box: bool) -> bool {
    let fields = link
        .entries
        .iter()
        .filter(|e| matches!(e, LinkEntry::Field(..)))
        .count();
    fields == 1
        && link.view.is_none()
        && link.provider.is_none()
        && link.entries.iter().enumerate().all(|(at, entry)| match entry {
            LinkEntry::Field(..) => true,
            LinkEntry::Filter(..) => in_fact_box && link.consts.contains(&at),
            LinkEntry::FieldFilter(..) => false,
        })
}
