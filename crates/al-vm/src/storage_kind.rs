//! The two stores a run carries besides the tables, kept apart: number sequences and isolated storage.
//!
//! The runner keeps them in two separate structures (`Session::sequences`, `Session::isolated_storage`). A later
//! codeunit reads one of them only through a call of its own kind (`NumberSequence.*` or `IsolatedStorage.*`,
//! `sessionops.rs` `session_op`). So whether a carry changed a store and whether a run called it are asked per kind
//! ([`StorageKinds`]), and a run counts as reading what a carry changed only when a kind is in both. This is the
//! runner's bookkeeping of two separate stores, not an AL semantic: no corpus case measures the two kinds against
//! each other, because nothing in BC links them. Owner of the kind: this file.

/// One of the two stores.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum StorageKind {
    /// The number sequences (`NumberSequence`).
    Sequences,
    /// The isolated storage (`IsolatedStorage`).
    IsolatedStorage,
}

/// A set of [`StorageKind`]s.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct StorageKinds(u8);

impl StorageKinds {
    /// No store.
    pub const NONE: StorageKinds = StorageKinds(0);
    /// Both stores: what is not known of either.
    pub const ALL: StorageKinds = StorageKinds(0b11);

    const fn bit(kind: StorageKind) -> u8 {
        match kind {
            StorageKind::Sequences => 0b01,
            StorageKind::IsolatedStorage => 0b10,
        }
    }

    /// The set of `kind` alone.
    pub const fn only(kind: StorageKind) -> StorageKinds {
        StorageKinds(Self::bit(kind))
    }

    /// `self` with `kind` added.
    pub fn with(self, kind: StorageKind) -> StorageKinds {
        StorageKinds(self.0 | Self::bit(kind))
    }

    /// No kind in the set.
    pub const fn is_empty(self) -> bool {
        self.0 == 0
    }

    /// A kind is in both sets.
    pub const fn intersects(self, other: StorageKinds) -> bool {
        self.0 & other.0 != 0
    }
}

impl std::ops::BitOr for StorageKinds {
    type Output = StorageKinds;
    fn bitor(self, other: StorageKinds) -> StorageKinds {
        StorageKinds(self.0 | other.0)
    }
}

impl std::ops::BitOrAssign for StorageKinds {
    fn bitor_assign(&mut self, other: StorageKinds) {
        self.0 |= other.0;
    }
}
