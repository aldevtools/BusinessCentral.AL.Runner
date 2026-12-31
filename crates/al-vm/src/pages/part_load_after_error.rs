//! The load of a part after a host action that ended with an error, when the save before the action had changed its link.
//!
//! The part keeps its old line and rows as the error ends. The next test call on a part behind it, by one Provider link or
//! several, loads it and the parts behind it: by the new link when the action committed the save, else by the old one. A read
//! of the part itself loads nothing. A test move in it loads it when the save was committed: `First`, `Next` and `Previous`
//! are used up by the load, which finds from the held line, and in a part with OnAfterGetCurrRecord from the line the move
//! reached by the old link. Its other moves load it only where the save would have; else they keep main's answer. All of it is assumed (`subform-keeps-shown-line`). Entry point:
//! [`Session::load_part_after_failed_action`], before each test call.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

impl Session {
    /// The test calls `method` on page `st` or on one of its controls. The answer of the call, when the load serves it.
    pub(super) fn load_part_after_failed_action(&mut self, st: &St, method: PageOp) -> Result<Option<Value>, Signal> {
        let (host, Some(called)) = Self::tree_root(st) else {
            return Ok(None);
        };
        let Some((from, part)) = self.part_without_its_link(&host, called) else {
            return Ok(None);
        };
        if from != called {
            self.load_by_stored_host_row(&host, from, &part, true)?;
            return Ok(None);
        }
        let used_up = matches!(
            method,
            PageOp::TestPartFirst | PageOp::TestPartNext | PageOp::TestPartPrevious
        );
        let moves = used_up
            || matches!(
                method.method(),
                PageMethod::Last | PageMethod::GoToKey | PageMethod::GoToRecord | PageMethod::FindFirstField
            );
        if !moves {
            return Ok(None);
        }
        // `Last` and the finds load only where the save would have: else main's answer, which leaves the old link. What BC
        // does with them there is not explained.
        if !used_up && part.borrow().link_lost_to_error == Some(false) {
            part.borrow_mut().link_lost_to_error = None;
            return Ok(None);
        }
        if !used_up || !self.declares(&part, "onaftergetcurrrecord") {
            let loaded = self.load_by_stored_host_row(&host, from, &part, false)?;
            return Ok((loaded && used_up).then_some(Value::Boolean(true)));
        }
        // The move runs by the old link, with the mark off, and the load finds from the line it reached.
        let mark = part.borrow_mut().link_lost_to_error.take();
        let moved = self.test_page_op_held(method, st, &mut [])?;
        part.borrow_mut().link_lost_to_error = mark;
        self.load_by_stored_host_row(&host, from, &part, false)?;
        Ok(Some(moved))
    }

    /// Control `called` of `host`, or the nearest part it is linked to over any number of Provider links, that lost its link.
    fn part_without_its_link(&self, host: &St, called: usize) -> Option<(usize, St)> {
        let parts = host.borrow().parts.clone();
        std::iter::successors(Some(called), |c| self.link_provider(host, *c))
            .take(parts.len())
            .find_map(|c| {
                parts
                    .iter()
                    .find(|(i, p)| *i == c && p.borrow().link_lost_to_error.is_some())
                    .cloned()
            })
    }

    /// Loads `part` when its link is another one or `always`, then the parts behind it. Whether it loaded. The error may have
    /// rolled the save back, so the link is that of the stored host row, not of the shown one.
    fn load_by_stored_host_row(&mut self, host: &St, control: usize, part: &St, always: bool) -> Result<bool, Signal> {
        let rec = self.page_rec(host);
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        let shown = std::mem::replace(&mut rec.borrow_mut().fields, stored.into());
        let loaded = self.load_part_and_dependents(host, control, part, always);
        rec.borrow_mut().fields = shown;
        loaded
    }

    /// Loads `part` when the link of the host's row is another one or `always`, then the parts behind it.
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
        // A part can be declared before its Provider: again until no part is left.
        let mut before = 0;
        while before < loaded.len() {
            before = loaded.len();
            for (control, child) in &parts {
                let behind = self.link_provider(host, *control).is_some_and(|p| loaded.contains(&p));
                if behind && !loaded.contains(control) {
                    self.sync_part(host, *control, child)?;
                    loaded.push(*control);
                }
            }
        }
        Ok(())
    }
}
