//! The isolated storage keys a test codeunit under Disabled isolation leaves to the next codeunit, followed by key: which
//! keys its tests only set ([`Session::isolated_keys_only_set`], `al-testrun` `numbers_taken.rs` `disabled_unpinned`),
//! and the flag of every later call that names one (`Baseline::isolated_from_disabled`).

use crate::{Baseline, SequenceSite, Session};
use al_builtins::assumptions::{Assumption, assume};
use std::collections::BTreeSet;

/// An isolated storage slot (scope, key) as `storage_kind.rs` `iso_slot` writes it.
type Slot = (String, String);

impl Session {
    /// Notes a `Set`, `SetEncrypted` or `Delete` (`method`) of `slot`: the slot stays "only set" while its one change since
    /// the baseline is a plain `Set` that ran in a test method body. A session the body starts runs within it: BC keeps the
    /// key its codeunit or a company-open subscriber sets, also in another company and with no Commit statement
    /// (corpus-pr2934:"SKS Reads"/RunPlain, corpus-pr2934:"SKS Reads"/OtherPlain, corpus-pr2934:"SKS Reads"/OpenPlain).
    pub(crate) fn note_isolated_change(&mut self, slot: &Slot, method: &str) {
        let notes = &mut self.access_notes;
        let set_by_test = method == "Set" && notes.site == Some(SequenceSite::TestBody);
        (notes
            .isolated_only_set
            .entry(crate::storage_kind::iso_slot(&slot.0, &slot.1)))
        .and_modify(|only| *only = false)
        .or_insert(set_by_test);
    }

    /// A call names the slot of `scope` and `key`: what it finds there is assumed when an earlier codeunit under Disabled
    /// isolation set it. After a company open this session undid, what BC holds there is not known: the call is noted
    /// ([`crate::StorageCalls::unknown_key`]), and the test is refused when the codeunit has run to its end.
    pub(crate) fn note_isolated_from_disabled(&mut self, scope: &str, key: &str) {
        let set = &self.access_notes.isolated_from_disabled;
        if !set.is_empty() && set.contains(&crate::storage_kind::iso_slot(scope, key)) {
            if self.undid_started_open() && self.outside_uncounted_step() {
                self.access_notes.isolated_unknown_key = true;
            }
            assume(Assumption::DisabledTestIsolatedKeyNextCodeunit);
        }
    }

    /// The Module scope keys that `start` did not hold and whose one change since the baseline was a `Set` (not
    /// `SetEncrypted`) of a value that is not a SecretText, in a test method body. BC keeps the key for every value type
    /// that compiles, a Guid as `Format(Guid)` (assumption `disabled-test-isolated-key-next-codeunit`, corpus PR 2934).
    pub fn isolated_keys_only_set(&self, start: &Baseline) -> BTreeSet<Slot> {
        let slot_of = |k: &Slot| crate::storage_kind::iso_slot(&k.0, &k.1);
        let held: BTreeSet<Slot> = start.isolated_storage.keys().map(slot_of).collect();
        (self.isolated_storage.iter())
            .filter(|(_, (_, encrypted, secret))| !encrypted && !secret)
            .map(|(k, _)| slot_of(k))
            // The Module scope is the scope with the app alone (`sessionops.rs` `storage_scope`).
            .filter(|slot| !slot.0.contains(':') && !held.contains(slot))
            .filter(|slot| self.access_notes.isolated_only_set.get(slot) == Some(&true))
            .collect()
    }
}
