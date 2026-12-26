//! What a record variable's buffer holds of its row ([`LoadState`]): the SetLoadFields list, the fetched buffer and
//! whether it is partial. [`LoadedWithout`] is what it would hold without assumption `by-value-record-copy`.

use crate::assumptions::{Assumption, assume};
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
    pub partial: Held<bool>,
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

/// A part of what the buffer holds that may be another one without assumption `by-value-record-copy`. An answer reads it
/// through [`LoadState::decide`], which records the assumption; the value is private, so no reader gets past that by
/// accident.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Held<T>(T);

impl<T> Held<T> {
    pub fn new(held: T) -> Held<T> {
        Held(held)
    }

    /// The part itself, for a step that decides no answer (a fetch, a copy), or whose caller records the assumption by a
    /// `note_*` function of al-vm `load_without.rs`.
    pub fn noted(&self) -> &T {
        &self.0
    }

    pub fn get_mut(&mut self) -> &mut T {
        &mut self.0
    }
}

/// The loaded fields an answer is decided from ([`LoadState::decide`]).
pub struct Loaded<'a> {
    /// The rest of the buffer: `None` until a row was fetched.
    pub buffer: Option<&'a Buffer>,
    pub have: &'a FieldSet,
    /// The fields assigned while outside `have`.
    pub assigned: &'a [usize],
    pub partial: bool,
}

impl LoadState {
    /// The answer `answer` gives for the fields the buffer holds. Where it is another one for the fields it would hold
    /// without assumption `by-value-record-copy`, the assumption is recorded.
    pub fn decide<T: PartialEq>(&self, answer: impl Fn(Loaded<'_>) -> T) -> T {
        let now = self.held_noted(&answer);
        if let Some(w) = &self.loaded_without {
            let without = answer(Loaded {
                buffer: self.buffer.as_ref(),
                have: &w.have,
                assigned: &w.assigned,
                partial: !matches!(w.have, FieldSet::All),
            });
            if without != now {
                assume(Assumption::ByValueRecordCopy);
            }
        }
        now
    }

    /// [`LoadState::decide`] for a caller that records the assumption itself ([`Held::noted`]).
    pub fn held_noted<T>(&self, answer: impl Fn(Loaded<'_>) -> T) -> T {
        let nothing = FieldSet::Of(Vec::new());
        answer(Loaded {
            buffer: self.buffer.as_ref(),
            have: self.buffer.as_ref().map_or(&nothing, |b| &b.have.0),
            assigned: self.buffer.as_ref().map_or(&[], |b| &b.assigned),
            partial: self.partial.0,
        })
    }

    /// Whether a read of field `pos` loads the missing fields, with or without the assumption.
    pub fn read_loads(&self, pos: usize) -> bool {
        (self.buffer.as_ref()).is_some_and(|b| !b.have.0.contains(pos))
            || (self.loaded_without.as_ref()).is_some_and(|w| !w.have.contains(pos))
    }

    /// Takes the loaded fields of `from`, not its request: an assignment, `RecordRef.SetTable`, a `Clear`.
    pub fn take_loaded(&mut self, from: LoadState) {
        self.buffer = from.buffer;
        self.partial = from.partial;
        self.loaded_without = from.loaded_without;
    }

    /// Keeps `without` as [`LoadState::loaded_without`] where the buffer of a record of `fields` fields holds other ones.
    pub fn set_loaded_without(&mut self, without: Option<LoadedWithout>, fields: usize) {
        let held = |p| self.buffer.as_ref().is_some_and(|b| b.have.0.contains(p));
        self.loaded_without = without
            .filter(|w| (0..fields).any(|p| w.have.contains(p) != held(p)))
            .map(Rc::new);
    }

    /// Whether reads and writes of fields tell [`LoadState::touch`] and [`LoadState::written`].
    pub fn tracks_fields(&self) -> bool {
        self.partial.0 || self.loaded_without.is_some()
    }

    /// A field of the buffer was read: an omitted one is loaded on demand
    /// (corpus:"Test Record Partial Load"/PartialLoad_ReadOmittedField_JitLoadsRealValue, corpus:"Test Record Partial Load"/PartialLoad_CurrentKeyFields_AreForceLoaded).
    pub fn touch(&mut self, pos: usize) {
        if let Some(w) = &mut self.loaded_without {
            Rc::make_mut(w).have.add(pos);
        }
        if let Some(b) = &mut self.buffer {
            if !b.have.0.contains(pos) {
                b.have.0.add(pos);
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
            if !b.have.0.contains(pos) {
                b.unsure.add(pos);
                if !b.assigned.contains(&pos) {
                    b.assigned.push(pos);
                }
            }
        }
    }
}
