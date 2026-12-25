//! A new, unsaved host whose part, linked by a field, shows stored rows: the new record's key is blank, so the link finds
//! the rows with the blank link value. This module owns the open of such a host (`new_host_shows_part_rows`, asked when the
//! part lands on its first row) and the marks it leaves on the host. The open is the same on every page type: the part shows
//! those rows and nothing is stored.
//! - A Document or a Card host is pinned (pages/parts/PartLineBeforeHostKey.al QH_BlankRows_*). It takes the mark
//!   `new_host_part_rows`; the calls after the open are gated by that mark's readers.
//! - A ListPlus or a List host runs through assumption `open-new-part-rows` (corpus PR 2840,
//!   pages/parts/NewHostLinkedPartBlankRows.al), on the hosts its cells open (`open_new_cell`). It takes the mark
//!   `open_new_cells` too, and until it closes only the calls the cells make are served (`refuse_uncelled_call`).
//! - Any other host is refused. A Worksheet never comes here from OpenNew: BC raises there, and so does the runner.
//!
//! The insert that a first call on a part in the content area makes, and that a part in the FactBoxes does not, is in
//! `new_host_part_access.rs`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Part `child`, control `control` of `host`, linked by a field, shows rows while `host` is a new, unsaved record.
    pub(in crate::pages) fn new_host_shows_part_rows(
        &self,
        host: &St,
        child: &St,
        control: usize,
    ) -> Result<(), Signal> {
        let object = host.borrow().object as usize;
        let pinned = host.borrow().host.is_none()
            && matches!(
                self.engine.object_facts[object].page_type,
                Some(ir::PageType::Document | ir::PageType::Card)
            );
        if !pinned {
            if !self.open_new_cell(host, child, control)? {
                return unsupported(
                    "a linked part that shows rows while its host is a new, unsaved record of a page other than a Document or Card page, outside the measured OpenNew of a ListPlus or List page (not pinned)",
                );
            }
            assume(Assumption::OpenNewPartRows);
            host.borrow_mut().open_new_cells = true;
        }
        host.borrow_mut().new_host_part_rows = true;
        Ok(())
    }

    /// Whether a cell of corpus PR 2840 opens `host` so: the test's OpenNew of a ListPlus or a List page over a stored table,
    /// whose one part control is a ListPart over a stored table, linked by one `field(..)` entry per field of the host's
    /// primary key and nothing else. The part stands in the FactBoxes, editable (NewHost_LPFactBox_*) or not
    /// (NewHost_LPFactBoxRO_*, NewHost_ListFactBoxRO_*), or, on a ListPlus, in the content area with a part page that says
    /// nothing against editing (NewHost_LPContent_*).
    fn open_new_cell(&self, host: &St, child: &St, control: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let (object, part_object) = (host.borrow().object as usize, child.borrow().object as usize);
        let controls = &page_of(&engine, host).controls;
        let part = &controls[control];
        let area_measured = match engine.object_facts[object].page_type {
            Some(ir::PageType::ListPlus) => part.factbox || part_page_plain(&engine, part_object)?,
            Some(ir::PageType::List) => part.factbox,
            _ => false,
        };
        let opened_so = {
            let h = host.borrow();
            h.test_open_new() && h.draft_from_open
        };
        let list_part = matches!(&engine.object_facts[part_object].page_type,
            Some(ir::PageType::Other(t)) if t == "listpart");
        if !(area_measured
            && opened_so
            && list_part
            && controls.iter().filter(|c| c.kind == ir::ControlKind::Part).count() == 1)
        {
            return Ok(false);
        }
        let host_rec = self.page_rec(host);
        if host_rec.borrow().temporary || self.page_rec(child).borrow().temporary {
            return Ok(false);
        }
        let key = self.table(&host_rec)?.keys[0].clone();
        Ok(part.part_link.as_ref().is_some_and(|l| {
            l.provider.is_none()
                && l.view.is_none()
                && l.entries.len() == key.len()
                && key.iter().all(|k| {
                    l.entries
                        .iter()
                        .any(|e| matches!(e, ir::LinkEntry::Field(_, hf) if hf == k))
                })
        }))
    }
}

/// Whether part page `object` says nothing against editing, as the content part of the cells.
fn part_page_plain(engine: &Engine, object: usize) -> Result<bool, Signal> {
    for name in ["Editable", "InsertAllowed", "ModifyAllowed", "DeleteAllowed"] {
        if effective_prop(engine, object, name)?.is_some() {
            return Ok(false);
        }
    }
    Ok(true)
}

/// Refuses `call`, made on the open page `host` or on one of its parts or controls, when the host opened through assumption
/// `open-new-part-rows` and no cell makes the call (`celled`).
pub(super) fn refuse_uncelled_call(host: &St, call: PageMethod, celled: bool) -> Result<(), Signal> {
    let h = host.borrow();
    if h.open && h.open_new_cells && !celled {
        return unsupported(format!(
            "{call} after OpenNew of a ListPlus or List page whose part shows rows of the blank key, other than Close, a field read or First and Visible of the part (not pinned)"
        ));
    }
    Ok(())
}
