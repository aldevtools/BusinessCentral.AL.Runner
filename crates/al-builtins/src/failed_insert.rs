//! What a record variable keeps of its guarded Insert that answered false, for the Modify after it (al-vm `stale_own_modify.rs`,
//! `records/followed_target.rs`).

use crate::value::Value;

/// `RecordState::failed_insert`.
#[derive(Clone, Debug)]
pub struct FailedInsert {
    /// The row version the buffer held (0: none).
    pub version: i64,
    /// The primary key that existed.
    pub key: Vec<Value>,
    /// The session's noted writes (al-vm `WriteCounts::all`) and Commits then.
    pub writes: u64,
    pub commits: u64,
    /// The Insert's own trigger wrote or committed before it failed.
    pub trigger_wrote: bool,
}

impl FailedInsert {
    /// One of an earlier session: only the version is known, and no session has had that many Commits.
    pub fn of_version(version: i64) -> FailedInsert {
        FailedInsert {
            version,
            key: Vec::new(),
            writes: 0,
            commits: u64::MAX,
            trigger_wrote: false,
        }
    }
}
