//! The load of a part after a host action that ended with an error, when the save before the action had changed its link.
//!
//! The part keeps its old line and rows as the error ends. The next test call on a part linked to it by Provider loads it, and
//! that part after it: by the new link when the action committed the save, else by the old one. A test move in the part itself
//! loads it when the save was committed. The load finds from the held line (`part_reload_landing.rs`). `First` then goes to
//! the line before the one the part landed on, and stays on that one in a part without OnAfterGetCurrRecord. All of it is
//! assumed (`subform-keeps-shown-line`). Entry point: [`Session::load_part_after_failed_action`], before each test call.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

impl Session {
    /// The test calls `method` on page `st` or on one of its controls. The answer of the call, when the load serves it.
    pub(super) fn load_part_after_failed_action(&mut self, st: &St, method: PageOp) -> Result<Option<Value>, Signal> {
        let (host, Some(called)) = Self::tree_root(st) else {
            return Ok(None);
        };
        let provider = self.link_provider(&host, called);
        let from = provider.unwrap_or(called);
        let part = (host.borrow().parts.iter())
            .find(|(i, c)| *i == from && c.borrow().link_lost_to_error)
            .map(|(_, c)| c.clone());
        let Some(part) = part else {
            return Ok(None);
        };
        let moves = matches!(
            method.method(),
            PageMethod::First
                | PageMethod::Last
                | PageMethod::Next
                | PageMethod::Previous
                | PageMethod::GoToKey
                | PageMethod::GoToRecord
        );
        if provider.is_none() && !moves {
            return Ok(None);
        }
        // The error may have rolled the save back, so the link is that of the stored host row, not of the shown one.
        let rec = self.page_rec(&host);
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(None);
        };
        let shown = std::mem::replace(&mut rec.borrow_mut().fields, stored.into());
        let loaded = self.load_part_and_dependents(&host, from, &part, provider.is_some());
        rec.borrow_mut().fields = shown;
        if !loaded? || provider.is_some() || method != PageOp::TestPartFirst {
            return Ok(None);
        }
        if self.declares(&part, "onaftergetcurrrecord") {
            self.test_page_op_held(PageOp::TestPartPrevious, st, &mut [])?;
        }
        Ok(Some(Value::Boolean(true)))
    }

    /// Loads `part` when its link is another one or `always`, then the parts linked to it by Provider. Whether it loaded.
    fn load_part_and_dependents(&mut self, host: &St, control: usize, part: &St, always: bool) -> Result<bool, Signal> {
        if !always && self.link_changed(host, control, part)?.is_none() {
            return Ok(false);
        }
        assume(Assumption::SubformKeepsShownLine);
        self.sync_part(host, control, part)?;
        self.sync_parts_behind(host, vec![control])?;
        Ok(true)
    }

    /// The parts of `host` linked by Provider to one of the parts `loaded`, or to a part behind it, load after it.
    pub(super) fn sync_parts_behind(&mut self, host: &St, mut loaded: Vec<usize>) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        for (control, child) in &parts {
            let behind = self.link_provider(host, *control).is_some_and(|p| loaded.contains(&p));
            if behind && !loaded.contains(control) {
                self.sync_part(host, *control, child)?;
                loaded.push(*control);
            }
        }
        Ok(())
    }
}
