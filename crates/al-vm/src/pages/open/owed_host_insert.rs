//! The insert of a host on the line `TestPage.New()` started, which an action of its part makes before it runs (assumption
//! `host-new-empty-part`; what the part owes then: `owed_round.rs`).
//!
//! A failed insert, and a false from OnInsertRecord, are refused: what BC does then is measured (runner issue 12803) and not
//! implemented. Beside parts whose `New()` is not refused without this rule there is no refusal to keep, so no insert is tried
//! that is not tried there: only a first call on the part after a typed key stores the host (`part_call_stores_pending.rs`).

use super::owed_round::Unmeasured;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The insert of `host`, with the key that was typed or blank, before call `m` on its part `child`. The parts are linked
    /// afresh, which is the pass they owe.
    pub(super) fn store_host_for_part(
        &mut self,
        host: &St,
        (child, target): (&St, Option<&ControlTarget>),
        m: PageMethod,
        parts: &[(usize, St)],
    ) -> Result<(), Signal> {
        let dirty = host.borrow().dirty;
        let goes_on = |c: &St| matches!(c.borrow().owed_round.unmeasured(), Some(Unmeasured::GoesOn { .. }));
        let go_on = parts.iter().all(|(_, c)| goes_on(c));
        if go_on {
            // No cell calls a part that was reached before; without this module such a call stores nothing.
            let handled = !child.borrow().part_accessed
                && dirty
                && self.store_pending_at_first_part_call(host, child, m, target, false)?;
            if handled {
                // `first_part_access` comes after this and would store the row a second time.
                child.borrow_mut().part_accessed = true;
                if !host.borrow().draft {
                    return Ok(());
                }
            }
            return self.leave_line_unmeasured(host, parts);
        }
        assume(Assumption::HostNewEmptyPart);
        let stored = if dirty {
            self.save_row(host)
        } else {
            self.insert_new_host_for_part(host, m, true, false).map(|_| ())
        };
        // Visible() or Editable() of a part's field swallows the error of the insert and answers `Ok` (`part_save_swallowed.rs`).
        let failed = match &stored {
            Err(Signal::Error(_)) => true,
            Ok(()) => host.borrow().part_insert_swallowed,
            Err(_) => false,
        };
        if failed {
            return unsupported(
                "a failed insert of the host's new row before a call on its part (what the call then does is not pinned)",
            );
        }
        stored.and_then(|()| Self::refuse_vetoed_insert_since_new(host))
    }

    /// OnInsertRecord answered false to the insert of `host`, beside a part whose `New()` is refused without this rule: BC
    /// tries no second insert (cells D_RF_*, LP_RF_*), which this module does not know.
    pub(in crate::pages) fn refuse_vetoed_insert_since_new(host: &St) -> Result<(), Signal> {
        if host.borrow().draft && Self::parts_since_new(host).iter().any(|(_, c)| Self::new_refused(c)) {
            return unsupported(
                "OnInsertRecord answered false to the insert of the host's new row before a call on its part (not pinned)",
            );
        }
        Ok(())
    }
}
