//! What a record variable's buffer holds of its row ([`LoadState`]): the SetLoadFields list, the fetched buffer and
//! whether it is partial. [`LoadedWithout`] is what it would hold without assumption `by-value-record-copy`.

use crate::value::{Buffer, FieldSet};
use std::rc::Rc;

/// Partial-record state of a record variable. A default one is a full load that fetched nothing.
#[derive(Debug, Clone, Default)]
pub struct LoadState {
    /// `SetLoadFields`: the list and whether `RecordRef.SetTable` handed it on; read only through its marking accessors.
    pub list: crate::load_list::LoadList,
    /// What the buffer holds; `None` until a row was fetched into it (and after `Clear`).
    pub buffer: Option<Buffer>,
    /// The buffer is partial: a read of an omitted field loads it, so reads and writes of
    /// fields tell `touch` and `written`. Kept as its own flag so the full-load path pays one
    /// branch.
    pub partial: bool,
    /// What AL code did to the fields since the last `Clear`; `Init` keeps it. Read only by
    /// `AreFieldsLoaded` (al-vm `partial.rs`).
    pub write_mark: crate::load_write_mark::WriteMark,
    /// The fields the buffer would hold without assumption `by-value-record-copy`, `None` where they are the ones it holds:
    /// a by-value copy fetched a whole row where the request it left with its caller names some fields, or a later
    /// subscriber's copy holds other loaded fields than the first one's. Set only through [`LoadState::set_loaded_without`];
    /// it moves with the buffer. What answers otherwise with those fields records the assumption (al-vm `load_without.rs`).
    pub loaded_without: Option<Rc<LoadedWithout>>,
}

/// What a record's buffer would hold without assumption `by-value-record-copy` ([`LoadState::loaded_without`]).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LoadedWithout {
    pub have: FieldSet,
    /// The fields assigned while outside `have`, as [`Buffer::assigned`].
    pub assigned: Vec<usize>,
}

impl LoadState {
    /// Takes the loaded fields of `from`, not its request: an assignment, `RecordRef.SetTable`, a `Clear`.
    pub fn take_loaded(&mut self, from: LoadState) {
        self.buffer = from.buffer;
        self.partial = from.partial;
        self.loaded_without = from.loaded_without;
    }

    /// Keeps `without` as [`LoadState::loaded_without`] where the buffer of a record of `fields` fields holds other ones.
    pub fn set_loaded_without(&mut self, without: Option<LoadedWithout>, fields: usize) {
        let held = |p| self.buffer.as_ref().is_some_and(|b| b.have.contains(p));
        self.loaded_without = without
            .filter(|w| (0..fields).any(|p| w.have.contains(p) != held(p)))
            .map(Rc::new);
    }

    /// Whether reads and writes of fields tell [`LoadState::touch`] and [`LoadState::written`].
    pub fn tracks_fields(&self) -> bool {
        self.partial || self.loaded_without.is_some()
    }

    /// A field of the buffer was read: an omitted one is loaded on demand
    /// (corpus:"Test Record Partial Load"/PartialLoad_ReadOmittedField_JitLoadsRealValue, corpus:"Test Record Partial Load"/PartialLoad_CurrentKeyFields_AreForceLoaded).
    pub fn touch(&mut self, pos: usize) {
        if let Some(w) = &mut self.loaded_without {
            Rc::make_mut(w).have.add(pos);
        }
        if let Some(b) = &mut self.buffer {
            if !b.have.contains(pos) {
                b.have.add(pos);
                b.unsure.remove(pos);
            }
        }
    }

    /// A field of the buffer was assigned. Whether that counts as loading it is not pinned.
    pub fn written(&mut self, pos: usize) {
        if let Some(w) = &mut self.loaded_without {
            let w = Rc::make_mut(w);
            if !w.have.contains(pos) && !w.assigned.contains(&pos) {
                w.assigned.push(pos);
            }
        }
        if let Some(b) = &mut self.buffer {
            if !b.have.contains(pos) {
                b.unsure.add(pos);
                if !b.assigned.contains(&pos) {
                    b.assigned.push(pos);
                }
            }
        }
    }
}
