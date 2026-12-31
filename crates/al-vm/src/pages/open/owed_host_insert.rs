//! The insert of a host on the line `TestPage.New()` started, which an action of its part makes before it runs (assumption
//! `host-new-empty-part`; what the part owes then: `owed_round.rs`).
//!
//! What BC does after a failed insert is not measured. Parts whose `New()` is not refused without this rule go on beside the
//! line that is not stored, as they do there:
//! - A first call on the part after a typed key has its own rule for the failed insert (`part_call_stores_pending.rs`).
//! - Without a typed key no insert is tried there. So what the insert's code left is put back (`BeforeInsert`), and code that
//!   is refused does not refuse the call.
//!
//! Beside a part whose `New()` is refused there, a failed insert is refused.

use super::owed_round::Unmeasured;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::value::Instance;

type Instances = Vec<(Rc<RefCell<Instance>>, Vec<Value>)>;

/// The state before an insert that may be taken back. The content of a list, a dictionary, a record or a codeunit variable that
/// the insert's code changed is not kept, nor are sequences.
struct BeforeInsert {
    data: crate::isolated_commit::Saved,
    phase: crate::transactions::TxPhase,
    fields: al_builtins::record_fields::Fields,
    /// The single instances that exist, and the variables of these and of the host page.
    singletons: std::collections::HashMap<usize, Rc<RefCell<Instance>>>,
    variables: Instances,
}

impl Session {
    fn before_insert(&self, host: &St) -> BeforeInsert {
        let singletons = self.singletons.clone();
        let variables = singletons
            .values()
            .chain(&host.borrow().instance)
            .map(|i| (i.clone(), i.borrow().globals.clone()))
            .collect();
        BeforeInsert {
            data: self.isolated_subscriber_save(),
            phase: self.tx.phase,
            fields: self.page_rec(host).borrow().fields.clone(),
            singletons,
            variables,
        }
    }

    fn put_back_before_insert(&mut self, host: &St, before: BeforeInsert) {
        self.undo_isolated_subscriber(before.data, before.phase);
        self.singletons = before.singletons;
        for (instance, globals) in before.variables {
            instance.borrow_mut().globals = globals;
        }
        self.page_rec(host).borrow_mut().fields = before.fields;
    }

    /// The insert of `host`, with the key that was typed or blank, before call `m` on its part `child`. The parts are linked
    /// afresh, which is the pass they owe.
    pub(super) fn store_host_for_part(
        &mut self,
        host: &St,
        (child, target): (&St, Option<&ControlTarget>),
        m: PageMethod,
        parts: &[(usize, St)],
    ) -> Result<(), Signal> {
        assume(Assumption::HostNewEmptyPart);
        let dirty = host.borrow().dirty;
        let goes_on = |c: &St| matches!(c.borrow().owed_round.unmeasured(), Some(Unmeasured::GoesOn { .. }));
        let go_on = parts.iter().all(|(_, c)| goes_on(c));
        if go_on && child.borrow().part_accessed {
            // No cell calls a part that was reached before; without this module such a call stores nothing.
            return self.leave_line_unmeasured(host, parts);
        }
        if go_on && dirty && self.store_pending_at_first_part_call(host, child, m, target, false)? {
            // `first_part_access` comes after this and would store the row a second time.
            child.borrow_mut().part_accessed = true;
            return if host.borrow().draft {
                self.leave_line_unmeasured(host, parts)
            } else {
                Ok(())
            };
        }
        let before = go_on.then(|| self.before_insert(host));
        let stored = if dirty {
            self.save_row(host)
        } else {
            self.insert_new_host_for_part(host, m, true, false).map(|_| ())
        };
        match (stored, before) {
            (Err(Signal::Error(_) | Signal::Unsupported(_)), Some(before)) => {
                self.put_back_before_insert(host, before);
                host.borrow_mut().dirty = dirty;
                self.leave_line_unmeasured(host, parts)
            }
            (Err(Signal::Error(_)), None) => unsupported(
                "a failed insert of the host's new row before an action of its part (what the action then does is not pinned)",
            ),
            (Ok(()), _) => Self::refuse_vetoed_insert_since_new(host),
            (r, _) => r,
        }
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
