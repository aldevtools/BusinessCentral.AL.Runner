//! The ReadIsolation state of a record variable: the level AL code assigned to it, and whether a FindSet(true) has read
//! through it since (al-vm `recmeta.rs` answers the getter from both).

/// The `ReadIsolation` of a record variable, as member indexes of the platform option type. Copying it keeps both facts;
/// assigning a level, and whatever sets the level back to Default, drops the FindSet(true).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct ReadIsolation {
    assigned: i32,
    found_for_update: bool,
}

impl ReadIsolation {
    /// The state after `ReadIsolation := level`.
    pub fn level(level: i32) -> Self {
        Self {
            assigned: level,
            found_for_update: false,
        }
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
