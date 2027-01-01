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
        TableKeys {
            declared: &t.keys,
            system_id: t.fields.iter().position(|f| f.id == SYSTEM_ID),
            system_key: engine.object_facts[object].has_system_id_key(),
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

    /// Whether the table has the SystemId key, for a reader that marks what it leaves out itself.
    pub(crate) fn has_system_key(&self) -> bool {
        self.system_key
    }

    /// The number of the key at place `k` in the Key table (`No.`), which counts the Removed keys before it. `CurrentKeyIndex`
    /// shows it in two places: what it reads for the SystemId key, and the error of a disabled key. A declared key is selected
    /// by, and reads there as, its place.
    pub(crate) fn number(&self, k: usize) -> i32 {
        let live = (self.rows()).filter(|(_, row)| !matches!(row, KeyRow::Removed(_)));
        live.map(|(no, _)| no).nth(k).expect("a key of the table")
    }
}
