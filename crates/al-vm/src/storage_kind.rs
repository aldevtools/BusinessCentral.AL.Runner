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

    /// `kind` is in the set.
    pub const fn contains(self, kind: StorageKind) -> bool {
        self.0 & Self::bit(kind) != 0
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

/// Which number sequences (company, name) a carry changed: a call reads only the sequence it names, so a run that named
/// none of them saw what a fresh store holds. [`SeqScope::Any`]: not known, every name counts. Owner: this file.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum SeqScope {
    /// Exactly these sequences.
    Keys(std::collections::BTreeSet<(String, String)>),
    /// Any sequence.
    Any,
}

impl Default for SeqScope {
    /// No sequence changed.
    fn default() -> Self {
        SeqScope::Keys(Default::default())
    }
}

impl SeqScope {
    /// `other` too.
    pub fn merge(&mut self, other: &SeqScope) {
        match (&mut *self, other) {
            (SeqScope::Keys(a), SeqScope::Keys(b)) => a.extend(b.iter().cloned()),
            _ => *self = SeqScope::Any,
        }
    }

    /// Whether a call that named one of `calls` reads a sequence of the scope.
    pub fn reads(&self, calls: &std::collections::BTreeSet<(String, String)>) -> bool {
        match self {
            SeqScope::Any => true,
            SeqScope::Keys(k) => !k.is_disjoint(calls),
        }
    }
}

/// What a carry changed of the two stores: the kinds, and of the number sequences which ones ([`SeqScope`]). A run counts
/// as reading it when a call of a changed kind named a changed sequence (an IsolatedStorage call needs no name).
/// Owner: this file.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct StorageSet {
    /// The stores changed.
    pub kinds: StorageKinds,
    /// The sequences changed, when `kinds` holds the sequences.
    pub seq: SeqScope,
}

impl StorageSet {
    /// Nothing is known of either store: every call reads it.
    pub fn all() -> StorageSet {
        StorageSet {
            kinds: StorageKinds::ALL,
            seq: SeqScope::Any,
        }
    }

    /// The change of a session: the stores and sequences that differ from `start` (`Session::storage_set_differ`).
    pub fn new(kinds: StorageKinds, seq: SeqScope) -> StorageSet {
        StorageSet { kinds, seq }
    }

    /// Nothing changed.
    pub const fn is_empty(&self) -> bool {
        self.kinds.is_empty()
    }

    /// `other` too.
    pub fn merge(&mut self, other: &StorageSet) {
        self.kinds |= other.kinds;
        self.seq.merge(&other.seq);
    }

    /// Whether a run that made the calls of `kinds` and named `sequences` read what is in the set.
    pub fn read_by(&self, kinds: StorageKinds, sequences: &std::collections::BTreeSet<(String, String)>) -> bool {
        let (seq, iso) = (StorageKind::Sequences, StorageKind::IsolatedStorage);
        (self.kinds.contains(iso) && kinds.contains(iso))
            || (self.kinds.contains(seq) && kinds.contains(seq) && self.seq.reads(sequences))
    }
}
