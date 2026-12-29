//! How a record variable stands in its rows under a sort key with a lookup FlowField ([`KeyWalk`]). al-vm
//! `records/lookup_walk.rs` sets it and reads it.

use crate::filter::FieldFilter;
use crate::value::Value;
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
    /// The values of the buffer as that read left them: an assignment since shows as a difference. Empty when not known.
    pub row: Vec<Value>,
    /// The stamp of that read after a call that ended it for `Next`, when `Find` may still start from the buffer; `row` is
    /// then the buffer after that call.
    pub find_only: Option<(Box<Stamp>, FindOnly)>,
}

/// The one call since the read that left [`KeyWalk::find_only`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FindOnly {
    SetPosition,
    /// `Find('>')` or `Find('<')` that answered false: the buffer is as it was.
    FoundNothing,
}

/// The part of a [`KeyWalk`] that a copy of the variable has too.
#[derive(Debug, Default, Clone)]
pub struct Stand {
    /// The buffer this says something about (`Fields::read_id`). Another one, whoever put it into the variable, ends the walk.
    pub read: ReadId,
    pub stamp: Option<Box<Stamp>>,
    /// The variable's own `Modify` moved its row since the last read.
    pub own_moved: bool,
    /// A lookup source was written since the read, and a `Find()` or `=` that answered false made a new stamp after it.
    pub source_written: bool,
    /// The same for the record's own table, or the variable's own `Modify` that moves no row was counted as seen.
    pub table_written: bool,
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
    /// Read by `Get` or `GetBySystemId`, with no other read since. A set read keeps looked up values that `Find('=')` compares.
    pub point: bool,
    /// `ReadIsolation` and `LockTable()` leave the stamp: a measured read left it on a Record, with no `Next` since.
    pub lock_kept: bool,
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

impl crate::value::RecordState {
    /// The read the walk rests on was one of a set: a find or `Next`.
    pub fn set_read_of_key_walk(&mut self) {
        if let Some(s) = self.key_walk.stand.stamp.as_deref_mut() {
            s.point = false;
        }
    }
}

impl From<Stand> for KeyWalk {
    fn from(stand: Stand) -> KeyWalk {
        KeyWalk {
            stand,
            ..Default::default()
        }
    }
}

impl KeyWalk {
    /// The same read, no longer a loop that only goes forward.
    pub fn turned(&self) -> KeyWalk {
        KeyWalk {
            stand: self.stand.clone(),
            forward: None,
            row: self.row.clone(),
            find_only: None,
        }
    }
}

/// A copy of the variable did not walk itself.
impl Clone for KeyWalk {
    fn clone(&self) -> KeyWalk {
        self.turned()
    }
}
