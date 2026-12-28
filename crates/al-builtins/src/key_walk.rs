//! How a record variable stands in its rows under a sort key with a lookup FlowField ([`KeyWalk`]). al-vm
//! `records/lookup_walk.rs` moves it and reads it.

/// The walk of a record variable under a lookup sort key since its last find. The number is the count of the writes that can
/// move its rows (al-vm `Session::key_writes`) at that find; `None` when the variable itself changed a value the walk rests
/// on.
#[derive(Debug, Default)]
pub enum KeyWalk {
    /// No row was read under such a key.
    #[default]
    None,
    /// `FindSet`, then only `Next` that answered 1.
    Forward(Option<u64>),
    /// Any other position: another find, a step back, an answer 0, a changed view, a copy.
    Turned(Option<u64>),
}

impl KeyWalk {
    /// The same find, no longer a loop that only goes forward.
    pub fn turned(&self) -> KeyWalk {
        match *self {
            KeyWalk::None => KeyWalk::None,
            KeyWalk::Forward(at) | KeyWalk::Turned(at) => KeyWalk::Turned(at),
        }
    }

    /// The writes counted at the find, `None` without a find.
    pub fn writes(&self) -> Option<Option<u64>> {
        match *self {
            KeyWalk::None => None,
            KeyWalk::Forward(at) | KeyWalk::Turned(at) => Some(at),
        }
    }

    /// The same walk with other writes.
    pub fn with_writes(&self, at: Option<u64>) -> KeyWalk {
        match self {
            KeyWalk::None => KeyWalk::None,
            KeyWalk::Forward(_) => KeyWalk::Forward(at),
            KeyWalk::Turned(_) => KeyWalk::Turned(at),
        }
    }
}

/// A copy of the variable did not walk itself.
impl Clone for KeyWalk {
    fn clone(&self) -> KeyWalk {
        self.turned()
    }
}
