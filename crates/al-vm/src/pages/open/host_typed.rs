//! A host the test typed into, before a call on one of its parts: when BC stores the host's row beside a link value that failed its
//! validation as the host opened (`failed_link.rs`) or a part in the FactBoxes area whose link value was not validated
//! (`factbox_line.rs`). Entry points: `save_typed_host_at_part_call` and `note_part_reached` (every test call on a part of such a
//! host), `note_action_on_typed_host` (an action of the host).

use super::failed_link::{open_pinned, part_host, shows_row};
use super::*;
use crate::pages::state::FailedLinkScope;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Stores what the test typed into the host of part `st`, one with a failed link value or with an unvalidated line in the FactBoxes
    /// area, at the test call `name` on the part (`on_field`: on a field of it; `writes`: `.Value :=`). The first call on a part of the
    /// content area stores it, Activate and SetValue on a field of any part always do, no other call does (the `HostTyped_*` cells of
    /// "PGF Failed Link Beside Tests"). The code the save runs makes no difference, an error of it is swallowed, which is refused.
    pub(super) fn save_typed_host_at_part_call(
        &mut self,
        st: &St,
        name: PageMethod,
        on_field: bool,
        writes: bool,
    ) -> Result<(), Signal> {
        let Some((host, _)) = part_host(st) else {
            return Ok(());
        };
        if !host.borrow().dirty || !decides_host_save(&host) {
            return Ok(());
        }
        if !call_measured_after_typing(name, on_field) || !self.typed_host_save_measured(&host) {
            if open_pinned(&host) || host.borrow().failed_link.is_none() {
                // The pages main opened before keep its rules (`first_part_access`).
                return Ok(());
            }
            return unsupported(format!(
                "TestPart.{name} after the test typed into a host with a failed link value (whether this call stores its row is not pinned)"
            ));
        }
        let writes = writes && name == PageMethod::Value;
        let focuses = on_field && (writes || matches!(name, PageMethod::Activate | PageMethod::SetValue));
        // `first_part_access` has nothing left to store.
        let reached = std::mem::replace(&mut st.borrow_mut().part_accessed, true);
        assume(Assumption::PartLinkErrorSwallowed);
        if !focuses && (reached || self.in_factboxes(st)) {
            return Ok(());
        }
        let used = self.ret_used;
        host.borrow_mut().part_call_saving = true;
        let saved = self.save_row(&host);
        host.borrow_mut().part_call_saving = false;
        self.ret_used = used;
        match saved {
            Err(Signal::Error(_)) => unsupported(
                "an error in the save of a host the test typed into, at a call on a part beside a link value that failed or was not validated as the host opened (BC swallows it, not implemented)",
            ),
            other => other,
        }
    }

    /// Whether the save of the row of `host` has the form of the `HostTyped_*` cells: a stored row, on a page that allows it, without a
    /// table extension or a subscriber of the page.
    fn typed_host_save_measured(&self, host: &St) -> bool {
        let engine = self.engine();
        let page = host.borrow().object as usize;
        let table = self.page_rec(host).borrow().table as usize;
        shows_row(host)
            && !matches!(flag_denied(&engine, page, "ModifyAllowed"), Ok(true) | Err(_))
            && !engine.events.any_subscriber_of(page)
            && (engine.program.objects[table].table.as_ref()).is_some_and(|t| t.extensions.is_empty())
    }

    /// Refuses the error `saved` of the save of page `st`, a host with a failed link value: BC swallows it, at Close too.
    pub(in crate::pages) fn refuse_failed_save_beside_failed_link<T>(
        st: &St,
        saved: &Result<T, Signal>,
    ) -> Result<(), Signal> {
        if matches!(saved, Err(Signal::Error(_)))
            && (st.borrow().failed_link.as_ref()).is_some_and(|l| l.scope == FailedLinkScope::Measured)
        {
            return unsupported(
                "an error in the save of a host with a failed link value (BC swallows it, not implemented)",
            );
        }
        Ok(())
    }

    /// Notes that an action of host `st` stores what the test typed into it: BC does not store it then, also as the action updates the
    /// page. A host main did not open is refused at once, on the others the update is (`refuse_save_beside_failed_link`).
    pub(in crate::pages) fn note_action_on_typed_host(st: &St) -> Result<(), Signal> {
        let mut s = st.borrow_mut();
        if !s.dirty {
            return Ok(());
        }
        match s.failed_link.as_mut() {
            Some(link) if link.scope != FailedLinkScope::AsBefore && !link.open_pinned => unsupported(
                "an action after the test typed into a host with a failed link value (BC does not store the row then, not implemented)",
            ),
            Some(link) => {
                link.stored_by_action = true;
                Ok(())
            }
            None => Ok(()),
        }
    }
}

/// Whether `save_typed_host_at_part_call` says when a call on a part of `host` stores it: beside a failed link value whose parts all have
/// a measured form, and beside a part whose link value was not validated.
fn decides_host_save(host: &St) -> bool {
    let h = host.borrow();
    match &h.failed_link {
        Some(link) => link.scope == FailedLinkScope::Measured,
        None => h.parts.iter().any(|(_, part)| super::opened_on_factbox_line(part)),
    }
}

/// Whether the `HostTyped_*` cells make the test call `name` on a part (`on_field`: on a field of it) after typing into the host.
fn call_measured_after_typing(name: PageMethod, on_field: bool) -> bool {
    use PageMethod as M;
    if matches!(name, M::Visible | M::Enabled | M::Caption | M::Editable) {
        return true;
    }
    if on_field {
        matches!(
            name,
            M::Value
                | M::SetValue
                | M::Activate
                | M::AssertEquals
                | M::AsBoolean
                | M::AsDate
                | M::AsDecimal
                | M::AsInteger
                | M::AsTime
        )
    } else {
        matches!(
            name,
            M::First | M::Last | M::Next | M::Previous | M::New | M::GoToKey | M::FindFirstField | M::Filter
        )
    }
}

/// Notes that a test call this module or `factbox_line.rs` answered reached part `st`, as `first_part_access` does for the others.
pub(super) fn note_part_reached(st: &St, answer: &Result<Option<Value>, Signal>) {
    let ours = !matches!(answer, Ok(None)) && part_host(st).is_some_and(|(host, _)| decides_host_save(&host));
    if ours {
        st.borrow_mut().part_accessed = true;
    }
}
