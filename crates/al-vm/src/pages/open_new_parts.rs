//! TestPage `OpenNew()` of a top-level List, Card, Document or ListPlus host whose part controls are the measured kinds
//! (`host_moves_quiet_parts.rs` `measured_part_controls`; al-runner issue 10448, from 10394). Probe testpage/parts/
//! FirstStayParts.al (open corpus pull request 2005) FSP_Card_NewLastStays, FSP_Doc_NewLastStays, FSP_ListPlus_NewLastStays
//! (cells 39-41) and FSP_List_NewDirtyFirst (cell 51), through the assumption `host-move-unlinked-parts-keep`. Every other
//! shape opens as main did. Entry point: `linked_list_part_of_new_host` (from `open/landing.rs`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_ir::PageType;

impl Session {
    /// Whether `st` is a ListPart linked by field terms whose host page is the cells' (`measured_part_controls`), top-level and
    /// opened by the test's OpenNew, standing on the new row it started and nobody stored yet: BC runs the part's
    /// OnAfterGetCurrRecord once on its blank row, after the host's (FSP_Card_NewLastStays, FSP_Doc_NewLastStays,
    /// FSP_ListPlus_NewLastStays `open log` `H.AGCR0;L.AGCR0;...`, FSP_List_NewDirtyFirst `H.AGCR0;S.AGCR;S.Sub;L.AGCR0;...`).
    pub(super) fn linked_list_part_of_new_host(&self, st: &St) -> bool {
        let Some((host, control)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return false;
        };
        let host_object = host.borrow().object as usize;
        let new_host = {
            let h = host.borrow();
            h.host.is_none()
                && h.opened_by_test
                && h.mode == PageMode::New
                && !h.modal
                && h.draft
                && !h.draft_stored
                && h.draft_from_open
        };
        let linked = page_of(&self.engine(), &host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|l| !l.entries.is_empty());
        let measured = new_host
            && linked
            && self.has_repeater(st)
            && matches!(
                self.engine.object_facts[host_object].page_type,
                Some(PageType::List | PageType::Card | PageType::Document | PageType::ListPlus)
            )
            && self.measured_part_controls(host_object);
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        measured
    }
}
