//! How a record variable stands in its rows under a sort key with a lookup FlowField ([`KeyWalk`]). al-vm
//! `records/lookup_walk.rs` sets it and reads it.

use crate::filter::FieldFilter;
use std::sync::atomic::{AtomicU64, Ordering};

/// Names one read of a row: the buffer it filled carries it, and so does a copy of that buffer. The default names no read.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct ReadId(u64);

impl ReadId {
    /// A name no other read of the process has.
    pub fn fresh() -> ReadId {
        static NEXT: AtomicU64 = AtomicU64::new(1);
        ReadId(NEXT.fetch_add(1, Ordering::Relaxed))
    }
}

/// What a measured read left on the record variable under a lookup sort key. The default is the state of every other
/// variable: `Next` is then not measured.
#[derive(Debug, Default)]
pub struct KeyWalk {
    pub stand: Stand,
    /// `FindSet` under these filters, then only `Next` that answered 1.
    pub forward: Option<Vec<FieldFilter>>,
}

/// The part of a [`KeyWalk`] that a copy of the variable has too.
#[derive(Debug, Default, Clone)]
pub struct Stand {
    /// The buffer this says something about (`Fields::read_id`). Another one, whoever put it into the variable, ends the walk.
    pub read: ReadId,
    pub stamp: Option<Box<Stamp>>,
    /// The variable's own `Modify` moved its row since the last read.
    pub own_moved: bool,
}

/// The read that put the variable on its row: its key and direction, and the writes counted at that moment.
#[derive(Debug, Clone)]
pub struct Stamp {
    pub key: usize,
    /// The fields of the key: every `SetCurrentKey` on fields of no key has the same index (`RecordState::adhoc`).
    pub adhoc: Option<(usize, Vec<usize>)>,
    pub ascending: bool,
    pub field_descending: u32,
    /// The table and the lookup sources that decide its rows, each with its writes so far.
    pub writes: Vec<(u32, u64)>,
    pub rollbacks: u64,
}

impl Stamp {
    /// Whether `r` still sorts as it did at the read, whichever call set its key or direction since.
    pub fn sorts_as(&self, r: &crate::value::RecordState) -> bool {
        self.key == r.key
            && self.adhoc == r.adhoc
            && self.ascending == r.ascending
            && self.field_descending == r.field_descending
    }
}

impl From<Stand> for KeyWalk {
    fn from(stand: Stand) -> KeyWalk {
        KeyWalk { stand, forward: None }
    }
}

impl KeyWalk {
    /// The same read, no longer a loop that only goes forward.
    pub fn turned(&self) -> KeyWalk {
        self.stand.clone().into()
    }
}

/// A copy of the variable did not walk itself.
impl Clone for KeyWalk {
    fn clone(&self) -> KeyWalk {
        self.turned()
    }
}
