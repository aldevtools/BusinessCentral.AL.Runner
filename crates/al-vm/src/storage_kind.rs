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

    /// `self` with `kind` removed.
    pub fn without(self, kind: StorageKind) -> StorageKinds {
        StorageKinds(self.0 & !Self::bit(kind))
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

    /// Whether a call that named `calls` reads a key of the scope; a call that named any key reads them all.
    pub fn reads_scope(&self, calls: &SeqScope) -> bool {
        match calls {
            SeqScope::Any => !self.is_none(),
            SeqScope::Keys(k) => self.reads(k),
        }
    }

    /// No key at all (not even "any").
    pub(crate) fn is_none(&self) -> bool {
        matches!(self, SeqScope::Keys(k) if k.is_empty())
    }
}

/// Which isolated storage slots (scope, key) a carry changed, or which a run named. A call reads and changes only the slot
/// it names, so a run that named none of the changed slots saw what the start holds: [`iso_named`] says which slot that is.
pub type IsoScope = SeqScope;

/// The slot a call of `scope` and `key` names: the key without trailing spaces and in lower case (the runtime matches a key
/// without its trailing spaces, `isolated_storage_reads.rs` `trailing_twin`; the case rule is not measured, so a key that
/// differs in case alone still names the slot).
pub fn iso_slot(scope: &str, key: &str) -> (String, String) {
    (scope.to_string(), key.trim_end_matches(' ').to_lowercase())
}

/// The slot an `IsolatedStorage.<method>` call of `scope` and `key` names. `Get`, `Set`, `Delete` and `Contains` name it in
/// their first argument and reach no other slot: corpus:"LT AC IsoStorage IsoLevel" (session-system/ACIsolatedStorageIsolation.al:21-24
/// and 51-72, 119-124 and 151: a Get of another key or of the same key in another scope finds nothing, a Set of other
/// slots leaves a slot's value, and the Delete of :59 empties the slot that the Get of :61 names) and corpus:"Test Isolated Storage"
/// (session-system/TestIsolatedStorage.al:43-45, 54-56 and 109-110: Contains answers for the key it names). Any other
/// method (`SetEncrypted`) counts as any slot.
pub fn iso_named(method: &str, scope: &str, key: &str) -> IsoScope {
    match method {
        "Get" | "Set" | "Delete" | "Contains" => IsoScope::Keys([iso_slot(scope, key)].into()),
        _ => IsoScope::Any,
    }
}

/// The slots whose entry differs between two states of the isolated storage: added, removed or changed. Both sides are
/// the store's `(scope, key) -> entry` pairs; the slots come back as [`iso_slot`] writes them.
pub fn iso_slots_differ<'a, V: PartialEq + 'a>(
    before: impl IntoIterator<Item = (&'a (String, String), &'a V)>,
    after: impl IntoIterator<Item = (&'a (String, String), &'a V)>,
) -> IsoScope {
    let before: std::collections::BTreeMap<_, _> = before.into_iter().collect();
    let after: std::collections::BTreeMap<_, _> = after.into_iter().collect();
    let slots = before
        .keys()
        .chain(after.keys())
        .filter(|k| before.get(*k) != after.get(*k))
        .map(|(scope, key)| iso_slot(scope, key))
        .collect();
    SeqScope::Keys(slots)
}

/// What a carry changed of the two stores: the kinds, and which sequences ([`SeqScope`]) and isolated storage slots ([`IsoScope`]). A run counts
/// as reading it when a call of a changed kind named a changed sequence (an IsolatedStorage call that named a changed slot, or any slot).
/// Owner: this file.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct StorageSet {
    /// The stores changed.
    pub kinds: StorageKinds,
    /// The sequences changed, when `kinds` holds the sequences.
    pub seq: SeqScope,
    /// The isolated storage slots changed, when `kinds` holds the isolated storage.
    pub iso: IsoScope,
}

impl StorageSet {
    /// Nothing is known of either store: every call reads it.
    pub fn all() -> StorageSet {
        StorageSet::any_of(StorageKinds::ALL)
    }

    /// Nothing is known of the stores `kinds`: every call of one of them reads it.
    pub fn any_of(kinds: StorageKinds) -> StorageSet {
        let mut set = StorageSet::default();
        set.widen(kinds);
        set
    }

    /// Nothing more is known of the stores `kinds`; what the set holds of another store stays as it is.
    pub fn widen(&mut self, kinds: StorageKinds) {
        self.kinds |= kinds;
        if kinds.contains(StorageKind::Sequences) {
            self.seq = SeqScope::Any;
        }
        if kinds.contains(StorageKind::IsolatedStorage) {
            self.iso = IsoScope::Any;
        }
    }

    /// The change of a session: the stores, sequences and isolated storage slots that differ from `start`
    /// (`Session::storage_set_differ`).
    pub fn new(kinds: StorageKinds, seq: SeqScope, iso: IsoScope) -> StorageSet {
        StorageSet { kinds, seq, iso }
    }

    /// Nothing changed.
    pub const fn is_empty(&self) -> bool {
        self.kinds.is_empty()
    }

    /// `other` too.
    pub fn merge(&mut self, other: &StorageSet) {
        self.kinds |= other.kinds;
        self.seq.merge(&other.seq);
        self.iso.merge(&other.iso);
    }

    /// Whether a run that made the calls of `kinds`, named `sequences` and the isolated storage slots `slots` read what is
    /// in the set.
    pub fn read_by(
        &self,
        kinds: StorageKinds,
        sequences: &std::collections::BTreeSet<(String, String)>,
        slots: &IsoScope,
    ) -> bool {
        let (seq, iso) = (StorageKind::Sequences, StorageKind::IsolatedStorage);
        (self.kinds.contains(iso) && kinds.contains(iso) && self.iso.reads_scope(slots))
            || (self.kinds.contains(seq) && kinds.contains(seq) && self.seq.reads(sequences))
    }
}

/// The NumberSequence and IsolatedStorage calls a stretch of a run made (`Session::take_storage_calls`): the kinds, the
/// sequences they named and the isolated storage slots they named.
#[derive(Debug, Clone, Default, PartialEq)]
pub struct StorageCalls {
    pub kinds: StorageKinds,
    pub sequences: std::collections::BTreeSet<(String, String)>,
    pub isolated: IsoScope,
    /// One of them was a `Contains` or a `Delete` (al-testrun `carry_after.rs` `After::one_run`).
    pub isolated_looked: bool,
    /// The slots its `Get` and `Contains` calls named (al-testrun `onrun.rs` `served_end`).
    pub isolated_read: IsoScope,
    /// An IsolatedStorage call named a key an earlier codeunit under Disabled isolation set, after the session undid a company
    /// open that may have changed it (`isolated_carry.rs`).
    pub unknown_key: bool,
}

impl StorageCalls {
    /// Adds the calls of `other`.
    pub fn merge(&mut self, other: &StorageCalls) {
        self.kinds |= other.kinds;
        self.sequences.extend(other.sequences.iter().cloned());
        self.isolated.merge(&other.isolated);
        self.isolated_looked |= other.isolated_looked;
        self.isolated_read.merge(&other.isolated_read);
        self.unknown_key |= other.unknown_key;
    }

    /// Whether these calls read what `set` holds ([`StorageSet::read_by`]).
    pub fn read(&self, set: &StorageSet) -> bool {
        set.read_by(self.kinds, &self.sequences, &self.isolated)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The slots that differ are the added, removed and changed ones, as [`iso_slot`] writes them; a slot that holds what
    /// it held is not among them.
    #[test]
    fn iso_slots_differ_names_added_removed_and_changed_slots_loosely() {
        let k = |s: &str, n: &str| (s.to_string(), n.to_string());
        let before = [(k("a", "Same"), 1), (k("a", "Gone"), 1), (k("a", "Chg"), 1)];
        let after = [(k("a", "Same"), 1), (k("a", "Chg"), 2), (k("a", "New  "), 1)];
        let got = iso_slots_differ(before.iter().map(|(k, v)| (k, v)), after.iter().map(|(k, v)| (k, v)));
        let want = SeqScope::Keys([k("a", "gone"), k("a", "chg"), k("a", "new")].into());
        assert_eq!(got, want);
    }

    /// `Get`, `Set`, `Delete` and `Contains` name the slot of their first argument and scope; another method names any slot.
    #[test]
    fn four_methods_name_their_slot() {
        let module = SeqScope::Keys([("app1".to_string(), "key".to_string())].into());
        let company = SeqScope::Keys([("app1:company:C".to_string(), "key".to_string())].into());
        for method in ["Get", "Set", "Delete", "Contains"] {
            assert_eq!(iso_named(method, "app1", "Key "), module, "{method}");
            assert_eq!(
                iso_named(method, "app1:company:C", "Key"),
                company,
                "{method} in another scope"
            );
        }
        assert_eq!(iso_named("SetEncrypted", "app1", "Key"), SeqScope::Any);
    }

    /// A call that named a key reads a changed slot only by that slot; one that named none reads any.
    #[test]
    fn a_named_call_reads_only_its_slot() {
        let k = |n: &str| ("a".to_string(), n.to_string());
        let set = StorageSet::new(
            StorageKinds::only(StorageKind::IsolatedStorage),
            SeqScope::default(),
            SeqScope::Keys([k("x")].into()),
        );
        let (calls, none) = (StorageKinds::only(StorageKind::IsolatedStorage), Default::default());
        assert!(set.read_by(calls, &none, &SeqScope::Keys([k("x")].into())));
        assert!(!set.read_by(calls, &none, &SeqScope::Keys([k("y")].into())));
        assert!(set.read_by(calls, &none, &SeqScope::Any));
    }
}
