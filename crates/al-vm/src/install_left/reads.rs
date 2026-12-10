//! The state a later read sees besides the `refuse` class of the session field table (`session_fields.rs`), one row per
//! field: whether it holds what a new session holds (install code that ran in a session of its own may not leave it
//! otherwise, [`Session::not_as_new_why`](crate::Session)) and what stopped Company Triggers of a partner app's install
//! session must leave as they found it (`stop_left.rs`, review of PR 9620, round 4). One table answers both, so a field
//! added for one is decided for the other.
//!
//! The rows of the transaction state, the UI state and the event state are made next to their owners'
//! destructuring (`install_left.rs` [`tx_rows`](super::tx_rows), `clients.rs`); this module holds the row type and the
//! fields of `Session` itself.

use crate::Session;
use crate::login_image::fields::Canon;
use crate::state_render::content;

/// One field of the state a later read sees.
pub(crate) struct Read {
    /// Its name, as `install_left` reports it.
    pub(crate) field: &'static str,
    /// It holds what a new session holds.
    pub(crate) holds: bool,
    pub(crate) stop: Stop,
}

/// What stopped Company Triggers must leave of one field ([`Read::stop`]).
#[derive(Clone, Copy)]
pub(crate) enum Stop {
    /// Its value, in a form equal values share: the same before and after the stop.
    Value(fn(&Session) -> String),
    /// It has no comparable form: it holds a new session's value, as far as AL code can tell, after the stop as it did
    /// before (one that did not before: whether the stop changed it cannot be told). The flag is that answer: the row's
    /// `holds`, or for a list of weak references whether it has no live entry ([`live_as_new`]).
    AsNew(bool),
    /// Not compared with the others: the row's `why` ([`elsewhere`]) names what sets it back or compares it, or why no AL
    /// code reads it.
    Elsewhere,
}

/// A row whose value the stop compares.
pub(crate) fn value(holds: bool, field: &'static str, value: fn(&Session) -> String) -> Read {
    Read {
        field,
        holds,
        stop: Stop::Value(value),
    }
}

/// A row with no comparable form.
pub(crate) fn as_new(holds: bool, field: &'static str) -> Read {
    live_as_new(holds, holds, field)
}

/// A row with no comparable form whose state is a list of weak references: `holds` that the list is empty, as
/// `install_left` asks; `no_live` that no entry still lives, which is all AL code can tell of it (each reader passes
/// over a gone entry). An entry whose owner is gone stays until the next note, so the stop compares `no_live`.
pub(crate) fn live_as_new(holds: bool, no_live: bool, field: &'static str) -> Read {
    Read {
        field,
        holds,
        stop: Stop::AsNew(no_live),
    }
}

/// How a predicate counts a list of weak references.
#[derive(Clone, Copy)]
pub(crate) enum Weaks {
    /// Every entry, gone ones included: an empty list, what `install_left` and the session image ask (main's answer).
    All,
    /// The live entries only: what stopped Company Triggers compare (`stop_left.rs`). An entry whose owner is gone stays
    /// until the list's next note, and no reader can reach it: each passes over a gone entry, and a `Weak` keeps its
    /// allocation, so a new owner never shares a gone one's address.
    Live,
}

impl Weaks {
    /// No entry of `list` counts: `lives` says whether an entry still has a reader (for most lists, [`lives`]).
    pub(crate) fn none<T>(self, list: &[T], lives: impl Fn(&T) -> bool) -> bool {
        match self {
            Weaks::All => list.is_empty(),
            Weaks::Live => !list.iter().any(lives),
        }
    }
}

/// The owner of a weak reference still lives.
pub(crate) fn lives<T>(w: &std::rc::Weak<T>) -> bool {
    w.strong_count() > 0
}

/// A row of the `refuse` class or of an `own` field with a requirement (`session_fields.rs` `refused_reads`): `holds` its
/// predicate, `stop` its stop form.
pub(crate) fn with_stop(holds: bool, field: &'static str, stop: Stop) -> Read {
    Read { field, holds, stop }
}

/// A row the stop leaves to `why`, written for the reader of the table.
pub(crate) fn elsewhere(holds: bool, field: &'static str, _why: &'static str) -> Read {
    Read {
        field,
        holds,
        stop: Stop::Elsewhere,
    }
}

/// The first row that does not hold, by its field name.
pub(crate) fn first_not_held(rows: impl IntoIterator<Item = Read>) -> Option<&'static str> {
    rows.into_iter().find_map(|r| (!r.holds).then_some(r.field))
}

/// The `Random` rows: the stamp compares the sequence and marks the session when it moved (al-testrun
/// `baseline_roots.rs`, `stop_left.rs` [`Session::mark_random_left`]); a later `Random` then refuses.
const RANDOM: &str = "the Random stamp (state_stamp.rs `LeftStamp`): a moved sequence marks the session";

impl Session {
    /// Every row of the table, in the order `install_left` tries them: the fields of `Session` itself, the transaction
    /// state after the last Commit, the owned sub-states, the UI state and the event state.
    pub(crate) fn read_rows(&self) -> Vec<Read> {
        let fresh_guid_key = al_host::seed::fixed_guid_key(self.host.guid_seed.unwrap_or(self.host.random_seed));
        let mut rows = vec![
            value(
                self.last_error == al_builtins::native::AlError::default(),
                "last_error",
                |s| s.last_error.canon(),
            ),
            value(
                self.isolated_committed == self.isolated_storage,
                "isolated_committed",
                |s| s.isolated_committed.canon(),
            ),
            value(self.demo_written.is_empty(), "demo_written", |s| s.demo_written.canon()),
            value(!self.gl_setup_written, "gl_setup_written", |s| {
                s.gl_setup_written.canon()
            }),
            value(!self.setup_caption_read_early, "setup_caption_read_early", |s| {
                s.setup_caption_read_early.canon()
            }),
            value(self.table_connections.is_empty(), "table_connections", |s| {
                s.table_connections.canon()
            }),
            value(
                self.default_table_connection.is_empty(),
                "default_table_connection",
                |s| s.default_table_connection.canon(),
            ),
            value(self.sequences_changed.is_empty(), "sequences_changed", |s| {
                s.sequences_changed.canon()
            }),
            elsewhere(
                self.singletons.is_empty(),
                "singletons",
                "set back to the initial SingleInstance state, and compared by the LeftStamp",
            ),
            value(self.guid_key == fresh_guid_key, "guid_key", |s| s.guid_key.canon()),
            elsewhere(self.unseeded_base == self.host.random_seed, "unseeded_base", RANDOM),
            elsewhere(!self.randomized_with_seed, "randomized_with_seed", RANDOM),
            elsewhere(self.random_draws == 0, "random_draws", RANDOM),
            elsewhere(!self.reseeded_in_test, "reseeded_in_test", RANDOM),
            elsewhere(self.inherited_draws == 0, "inherited_draws", RANDOM),
            elsewhere(!self.run_seeded_in_test, "run_seeded_in_test", RANDOM),
            elsewhere(self.carried_draws == 0, "carried_draws", RANDOM),
            elsewhere(self.unseeded_randomizes == 0, "unseeded_randomizes", RANDOM),
            value(
                self.install_row_version == self.restored_row_version,
                "install_row_version",
                |s| content(&(s.install_row_version, s.restored_row_version)),
            ),
            value(self.baseline_origin.is_none(), "baseline_origin", |s| {
                s.baseline_origin.canon()
            }),
            value(!self.in_test_codeunit, "in_test_codeunit", |s| {
                s.in_test_codeunit.canon()
            }),
            value(!self.isolation_from_hub, "isolation_from_hub", |s| {
                s.isolation_from_hub.canon()
            }),
            value(!self.hub_disabled, "hub_disabled", |s| s.hub_disabled.canon()),
            value(self.blob_saves.is_default(), "blob_saves", |s| s.blob_saves.canon()),
            value(self.test_object.is_none(), "test_object", |s| s.test_object.canon()),
            value(self.http_policy.is_none(), "http_policy", |s| s.http_policy.canon()),
            value(self.tdd_reached.is_empty(), "tdd_reached", |s| s.tdd_reached.canon()),
            value(self.media.tenant_media.image().rows.is_empty(), "media.objects", |s| {
                s.media.tenant_media.image().rows.canon()
            }),
            value(self.media.issued.borrow().is_empty(), "media.issued", |s| {
                s.media.issued.borrow().canon()
            }),
            value(
                self.media.tenant_media.image().removed.is_empty(),
                "media.removed",
                |s| s.media.tenant_media.image().removed.canon(),
            ),
            value(
                self.media.outside_tenant.borrow().is_empty(),
                "media.outside_tenant",
                |s| s.media.outside_tenant.borrow().canon(),
            ),
            value(
                self.media.tenant_media.image().clear_released.is_empty(),
                "media.clear_released",
                |s| s.media.tenant_media.image().clear_released.canon(),
            ),
            value(
                self.media_removed.0.is_empty() && self.media_removed.1.is_empty() && self.media_set_added.is_empty(),
                "media_removed",
                |s| {
                    format!(
                        "{} set items added {}",
                        content(&s.media_removed),
                        content(&s.media_set_added)
                    )
                },
            ),
            value(self.application_areas.is_empty(), "application_areas", |s| {
                s.application_areas.canon()
            }),
            value(self.encrypted.is_empty(), "encrypted", |s| s.encrypted.canon()),
            value(
                self.encryption_key == crate::EncryptionKey::Present,
                "encryption_key",
                |s| s.encryption_key.canon(),
            ),
            value(
                self.clock_key == al_host::seed::clock_key(self.host.run_seed, 0, ""),
                "clock_key",
                |s| s.clock_key.canon(),
            ),
            value(self.caption_translations.is_empty(), "caption_translations", |s| {
                s.caption_translations.canon()
            }),
            value(self.ui_caption_translated.is_empty(), "ui_caption_translated", |s| {
                s.ui_caption_translated.canon()
            }),
        ];
        rows.extend(self.tx_after_commit_rows());
        rows.extend([
            live_as_new(
                self.variant_refs.as_new(),
                self.variant_refs.holds_no_live_handle(),
                "variant_refs",
            ),
            live_as_new(
                self.temp_blob_impl_fields.as_new(),
                self.temp_blob_impl_fields.holds_no_live(),
                "temp_blob_impl_fields",
            ),
            elsewhere(
                self.global_group1.is_empty(),
                "global_group1",
                "the LeftStamp's group 1 filters (LeftStamp::group1_changed)",
            ),
        ]);
        rows.extend(super::clients::ui_rows(&self.ui_state));
        rows.extend(super::clients::events_rows(&self.events));
        rows
    }
}
