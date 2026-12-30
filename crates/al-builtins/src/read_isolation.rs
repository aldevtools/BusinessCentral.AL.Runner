//! The ReadIsolation state of a record variable: the level AL code assigned to it, and whether a FindSet(true) has read
//! through it since (al-vm `recmeta.rs` answers the getter from both).

/// The `ReadIsolation` of a record variable, as member indexes of the platform option type. Copying it keeps every fact;
/// assigning a level, and whatever sets the level back to Default, drops the FindSet(true).
#[derive(Clone, Copy, Default)]
pub struct ReadIsolation {
    assigned: i32,
    found_for_update: bool,
    assigned_in: u64,
}

/// Two states are alike by what AL code can read of them: the transaction of the assignment is left out here and in `Debug`.
impl PartialEq for ReadIsolation {
    fn eq(&self, other: &Self) -> bool {
        (self.assigned, self.found_for_update) == (other.assigned, other.found_for_update)
    }
}

impl Eq for ReadIsolation {}

impl std::fmt::Debug for ReadIsolation {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("ReadIsolation")
            .field("assigned", &self.assigned)
            .field("found_for_update", &self.found_for_update)
            .finish()
    }
}

impl ReadIsolation {
    /// The state after `ReadIsolation := level` in the transaction `tx`, the count of transactions ended before it.
    pub fn level(level: i32, tx: u64) -> Self {
        Self {
            assigned: level,
            found_for_update: false,
            assigned_in: tx,
        }
    }

    /// Whether the level was assigned in the transaction `tx` (al-vm `records/locking_reads.rs` asks it of a locking level).
    pub fn assigned_in(self, tx: u64) -> bool {
        self.assigned_in == tx
    }

    /// The level AL code assigned, Default (0) otherwise. What a read locks and every other rule of the runner goes by
    /// this one: a FindSet(true) changes the getter's answer only.
    pub fn assigned(self) -> i32 {
        self.assigned
    }

    /// Whether a FindSet(true) has read through the variable since the level was last set.
    pub fn found_for_update(self) -> bool {
        self.found_for_update
    }

    /// A FindSet(true) reads through the variable.
    pub fn note_find_for_update(&mut self) {
        self.found_for_update = true;
    }

    /// A by-value copy does not take the FindSet(true) along.
    pub fn forget_find_for_update(&mut self) {
        self.found_for_update = false;
    }
}
