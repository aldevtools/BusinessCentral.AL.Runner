//! A TestPage filter on a part whose host page has no source table (al-runner issue 11239). The gates that compare a filtered
//! part against measured shapes read the host's Rec, which such a host has none of. The one shape corpus PR 2587 measures
//! and the runner gives BC's values on runs the ordinary path, under an assumption; every other one is refused. Entry
//! point: `Session::sourceless_host_filter` (by `served` and `measured_reread`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// A filter on part `st` of `host`, which has no source table. Measured (corpus PR 2587, NoSrcHostPartFilter.al, "LT NSPF
    /// Test"/EditHost_FilterTwiceAroundSecondAction_PartShowsFilteredRow): a top-level Card the test opened with OpenEdit, its
    /// one part an unlinked ListPart over a temporary table, neither page with a trigger, extension or subscriber. Not OpenView:
    /// there BC's Next on the one filtered row moves (ViewHost_FilterTwiceAroundSecondAction_PartShowsFilteredRow), the
    /// runner's does not.
    pub(super) fn sourceless_host_filter(&self, host: &St, st: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let plain = |page: &St| {
            let p = page_of(&engine, page);
            p.triggers.is_empty() && p.ext_triggers.is_empty() && self.unextended_unsubscribed(page)
        };
        let page_type = |page: &St| engine.object_facts[page.borrow().object as usize].page_type.clone();
        let controls = &page_of(&engine, host).controls;
        let one_part = controls.iter().filter(|c| c.kind == ir::ControlKind::Part).count() == 1;
        let measured = {
            let h = host.borrow();
            h.test_open_edit()
        } && page_type(host) == Some(ir::PageType::Card)
            && one_part
            && !self.part_linked(st)
            && page_type(st) == Some(ir::PageType::Other("listpart".into()))
            && self.has_source(st)
            && self.page_rec(st).borrow().temporary
            && plain(host)
            && plain(st);
        if !measured {
            return unsupported("TestFilter on a part of a page without a source table, on a shape no probe measured");
        }
        assume(Assumption::SourcelessHostPartFilter);
        Ok(())
    }
}
