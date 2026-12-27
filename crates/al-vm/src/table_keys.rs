//! Which keys a table has: the declared ones and, after them, the key BC adds on the SystemId. The one owner of the count, the
//! fields and the Key table number of a key, for `RecordRef.KeyCount`, `KeyIndex` and `CurrentKeyIndex` (`refs.rs`,
//! `refs/key_index.rs`), KeyRef (`refs.rs`) and the rows of the Key virtual table (`platform/fields.rs`). Entry point:
//! [`TableKeys::of`].
//!
//! The TableType alone decides whether the SystemId key is there (`ObjectFacts::has_system_id_key`), never how a RecordRef was
//! opened. Where it is missing, an answer that would be another one with the key marks
//! `key-table-declared-key-properties`.
//!
//! Not asked here: a sorting. `SetCurrentKey` and `SetView` go by the table's fields, not by this list.

use al_builtins::assumptions::{Assumption, assume};
use al_data::TableDef;
use al_ir::RemovedKey;

use crate::Engine;
use crate::hostvalues::SYSTEM_ID;

/// The keys of one table. A place counts the keys `KeyIndex` counts, from 0.
pub(crate) struct TableKeys<'a> {
    declared: &'a [Vec<usize>],
    /// The position of the SystemId field, where the table has that field.
    system_id: Option<usize>,
    /// Whether BC adds the key on the SystemId.
    system_key: bool,
    /// Whether the number read on a declared key is measured next to Removed keys: no TableType, Normal or Temporary.
    read_measured: bool,
    /// The keys declared with `ObsoleteState = Removed`: only the Key table's numbers count them.
    removed: &'a [RemovedKey],
}

/// One key as the Key table lists it.
pub(crate) enum KeyRow<'a> {
    Removed(&'a RemovedKey),
    /// The declared key at this place.
    Declared(usize),
    SystemId,
}

impl<'a> TableKeys<'a> {
    /// The keys of `t`, a table of `engine`.
    pub(crate) fn of(engine: &'a Engine, t: &'a TableDef) -> TableKeys<'a> {
        let object = t.object as usize;
        let facts = &engine.object_facts[object];
        TableKeys {
            declared: &t.keys,
            system_id: t.fields.iter().position(|f| f.id == SYSTEM_ID),
            system_key: facts.has_system_id_key(),
            read_measured: facts.has_system_id_key() || facts.temporary(),
            // From the head: the rows of the Key table ask for every table, and an object would be made for each (ADR-054).
            removed: (engine.program.objects.heads()[object].table.as_ref()).map_or(&[], |d| &d.removed_keys),
        }
    }

    /// `KeyCount`.
    pub(crate) fn count(&self) -> usize {
        self.declared.len() + usize::from(self.system_key_fields().is_some())
    }

    /// The fields of the key at place `k`, or none where the table has no such key.
    pub(crate) fn fields(&self, k: usize) -> Option<Vec<usize>> {
        match self.declared.get(k) {
            Some(declared) => Some(declared.clone()),
            None if k == self.declared.len() => self.system_key_fields(),
            None => None,
        }
    }

    /// Whether `sorting`, a sorting no declared key starts with, is the SystemId key.
    pub(crate) fn is_system_key(&self, sorting: &[usize]) -> bool {
        self.system_id.is_some_and(|p| sorting == [p]) && self.system_key_fields().is_some()
    }

    /// The fields of the SystemId key. The question marks a table that has the field and no key on it.
    fn system_key_fields(&self) -> Option<Vec<usize>> {
        let field = self.system_id?;
        if !self.system_key {
            assume(Assumption::KeyTableDeclaredKeyProperties);
            return None;
        }
        Some(vec![field])
    }

    /// Every key with its number (`No.`) in the Key table: the declared ones in declaration order with the Removed ones at
    /// their place, then the SystemId key, also where the table has none ([`TableKeys::has_system_key`]).
    pub(crate) fn rows(&self) -> impl Iterator<Item = (i32, KeyRow<'a>)> + use<'a> {
        let (removed, last) = (self.removed, self.declared.len());
        (0..=last)
            .flat_map(move |k| {
                let before = removed.iter().filter(move |r| r.before as usize == k);
                before.map(KeyRow::Removed).chain([match k == last {
                    true => KeyRow::SystemId,
                    false => KeyRow::Declared(k),
                }])
            })
            .zip(1..)
            .map(|(row, no)| (no, row))
    }

    pub(crate) fn has_removed(&self) -> bool {
        !self.removed.is_empty()
    }

    /// What `RecordRef.CurrentKeyIndex()` reads for the declared key at place `k` where that is not its place: its `No.`,
    /// when a Removed key follows it or no key at all follows it (corpus PR 2486, KeyRefActiveDisabledKeyNumbers.al; corpus
    /// PR 2551, RecordRefCurrentKeyIndexRemovedNeighbors.al; corpus PR 2972, "LT CKR Next Key Row"; assumption
    /// removed-key-current-key-index).
    pub(crate) fn read_apart(&self, k: usize) -> Option<i32> {
        let last_of_all = k + 1 == self.declared.len() && !self.system_key;
        if !self.read_measured || !(self.removed_next(k) || last_of_all) {
            return None;
        }
        Some(self.number(k)).filter(|&no| no != k as i32 + 1)
    }

    /// What `RecordRef.CurrentKeyIndex()` reads for the declared key at place `k`: its place from 1, or `read_apart`.
    pub(crate) fn read(&self, k: usize) -> i32 {
        self.read_apart(k).unwrap_or(k as i32 + 1)
    }

    /// Whether `read(k)` is another number with the extensions' keys in the order of their objects (`schema.extensions`)
    /// than in the order of their paths, the one this table is lowered in (assumption table-extension-key-order).
    pub(crate) fn read_rests_on_order(&self, k: usize, schema: &al_ir::Table) -> bool {
        // The table's own rows have rank 0 and stay first.
        let rank = |owner: Option<u32>| {
            let at = owner.and_then(|o| schema.extensions.iter().position(|&e| e == o as usize));
            at.map_or(0, |at| at + 1)
        };
        let mut removed = schema.removed_keys.iter();
        let mut rows: Vec<(usize, KeyRow)> = (self.rows())
            .filter_map(|(_, row)| match row {
                KeyRow::Removed(r) => Some((rank(removed.next().map(|r| r.declared_in)), KeyRow::Removed(r))),
                KeyRow::Declared(d) => Some((rank(schema.key_declared_in.get(d).copied().flatten()), row)),
                KeyRow::SystemId => None,
            })
            .collect();
        // Stable: the keys of one extension keep their written order.
        rows.sort_by_key(|(rank, _)| *rank);
        let (mut declared, mut removed, mut at) = (Vec::new(), Vec::new(), k);
        for (_, row) in rows {
            match row {
                KeyRow::Removed(r) => removed.push(RemovedKey {
                    before: declared.len() as u32,
                    ..r.clone()
                }),
                KeyRow::Declared(d) => {
                    if d == k {
                        at = declared.len();
                    }
                    declared.push(self.declared[d].clone());
                }
                KeyRow::SystemId => {}
            }
        }
        let by_object = TableKeys {
            declared: &declared,
            removed: &removed,
            system_id: self.system_id,
            system_key: self.system_key,
            read_measured: self.read_measured,
        };
        by_object.read(at) != self.read(k)
    }

    /// Whether a Removed key is declared right after the declared key at place `k`.
    pub(crate) fn removed_next(&self, k: usize) -> bool {
        self.removed.iter().any(|r| r.before as usize == k + 1)
    }

    /// Whether the table has the SystemId key, for a reader that marks what it leaves out itself.
    pub(crate) fn has_system_key(&self) -> bool {
        self.system_key
    }

    /// The number of the key at place `k` in the Key table (`No.`), which counts the Removed keys before it. `CurrentKeyIndex`
    /// shows it for the SystemId key, in the error of a disabled key, and for some declared keys (`read_apart`). A declared
    /// key is selected by its place.
    pub(crate) fn number(&self, k: usize) -> i32 {
        let live = (self.rows()).filter(|(_, row)| !matches!(row, KeyRow::Removed(_)));
        live.map(|(no, _)| no).nth(k).expect("a key of the table")
    }
}
