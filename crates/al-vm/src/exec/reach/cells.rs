//! The marks of the buffers more than one variable can hold (ADR-086 step 3, review round 1 M2): a record buffer that a
//! `Record`, `RecordRef`, `FieldRef` or `KeyRef` share, a `List`, a `Dictionary`, an array, a Json value, a .NET object, a
//! Blob. A write through one holder reaches every other, so the marks of what the buffer holds are the buffer's own, not
//! a variable's. [`cell_of`] is the one resolver from a value to its buffer; a Blob keeps its marks in the buffer
//! (`BlobBuf::marks`, so they travel with every copy of the Blob into a row), every other buffer in [`Cells`], keyed by
//! its address.

use al_builtins::assumptions::HitSet;
use al_builtins::library_kind::LibraryKind;
use al_builtins::stream::BlobCell;
use al_builtins::value::{LibraryValue, Value};
use std::any::Any;
use std::collections::HashMap;
use std::rc::{Rc, Weak};

/// A buffer a value holds. Weak: the Blob sharing checks count a buffer's holders (`temp_blob_share.rs`), and the marks
/// must not add one; a weak handle also keeps the address of a dropped buffer from being reused while its marks are kept.
pub(super) enum Cell {
    Blob(std::sync::Weak<BlobCell>),
    Shared(Weak<dyn Any>),
}

/// The buffer `v` holds, or that the stream `v` reads or writes; `None` for a value no other variable can share.
pub(super) fn cell_of(v: &Value) -> Option<Cell> {
    fn shared<T: 'static>(rc: &Rc<T>) -> Option<Cell> {
        Some(shared_cell(rc))
    }
    match v {
        Value::Blob(b) => Some(Cell::Blob(std::sync::Arc::downgrade(b))),
        Value::Record(r) => shared(r),
        Value::List(l) => shared(l),
        Value::Dictionary(d) => shared(d),
        Value::Array(a) => shared(a),
        Value::DotNet(o) => shared(o),
        Value::Library(kind, h) => {
            let held = h.try_borrow().ok()?;
            match (&*held, kind) {
                (LibraryValue::OutStream(b, ..), _) => Some(Cell::Blob(std::sync::Arc::downgrade(b))),
                (LibraryValue::InStream(s), _) => s.live_blob().map(|b| Cell::Blob(std::sync::Arc::downgrade(b))),
                (
                    LibraryValue::RecordRef(r)
                    | LibraryValue::FieldRef(r, _)
                    | LibraryValue::KeyFieldRef(r, _)
                    | LibraryValue::KeyRef(r, _)
                    | LibraryValue::UserNameFieldRef { rec: r, .. },
                    _,
                ) => shared(r),
                (_, LibraryKind::InStream | LibraryKind::OutStream) => None,
                _ => shared(h),
            }
        }
        _ => None,
    }
}

/// The buffer `rc` points to, of any kind but a Blob.
pub(super) fn shared_cell<T: 'static>(rc: &Rc<T>) -> Cell {
    Cell::Shared(Rc::downgrade(rc) as Weak<dyn Any>)
}

/// The marks of the buffers other than Blobs, by address.
#[derive(Default)]
pub(super) struct Cells(HashMap<usize, (HitSet, Weak<dyn Any>)>);

fn key(w: &Weak<dyn Any>) -> usize {
    w.as_ptr().cast::<()>() as usize
}

impl Cells {
    /// The marks of what `cell` holds.
    pub(super) fn marks(&self, cell: &Cell) -> HitSet {
        match cell {
            Cell::Blob(b) => b.upgrade().map_or(HitSet::NONE, |b| b.borrow().marks),
            Cell::Shared(w) if !self.0.is_empty() => self.0.get(&key(w)).map_or(HitSet::NONE, |(m, _)| *m),
            Cell::Shared(_) => HitSet::NONE,
        }
    }

    /// The marks of what `v` holds, when it holds a buffer.
    pub(super) fn of(&self, v: &Value) -> HitSet {
        cell_of(v).map_or(HitSet::NONE, |c| self.marks(&c))
    }

    /// `m` is written into `cell`: it joins the marks of what the buffer holds (another holder may hold the rest).
    pub(super) fn join(&mut self, cell: &Cell, m: HitSet) {
        if m.is_none() {
            return;
        }
        match cell {
            Cell::Blob(b) => {
                if let Some(b) = b.upgrade() {
                    let mut buf = b.borrow_mut();
                    buf.marks = buf.marks | m;
                }
            }
            Cell::Shared(w) if w.strong_count() > 0 => {
                let slot = self.0.entry(key(w)).or_insert_with(|| (HitSet::NONE, w.clone()));
                slot.0 = slot.0 | m;
            }
            Cell::Shared(_) => {}
        }
    }

    /// The content of `cell` was replaced whole by content that carries `m`: the marks of the old content go with it.
    pub(super) fn set(&mut self, cell: &Cell, m: HitSet) {
        match cell {
            Cell::Blob(b) => {
                if let Some(b) = b.upgrade() {
                    b.borrow_mut().marks = m;
                }
            }
            Cell::Shared(w) if m.is_none() => {
                self.0.remove(&key(w));
            }
            Cell::Shared(w) if w.strong_count() > 0 => {
                self.0.insert(key(w), (m, w.clone()));
            }
            Cell::Shared(_) => {}
        }
    }

    /// No buffer other than a Blob carries marks.
    pub(super) fn is_empty(&self) -> bool {
        self.0.is_empty()
    }

    /// Drops the marks of every buffer no variable holds any more.
    pub(super) fn drop_dead(&mut self) {
        self.0.retain(|_, (_, w)| w.strong_count() > 0);
    }
}
