//! The marks of the buffers more than one variable can hold (ADR-086 step 3, review round 1 M2): a record buffer that a
//! `Record`, `RecordRef`, `FieldRef` or `KeyRef` share, a `List`, a `Dictionary`, an array, a Json value, a .NET object, a
//! Blob. A write through one holder reaches every other, so the marks of what the buffer holds are the buffer's own, not
//! a variable's. [`cells_of`] is the one resolver from a value to the buffers that hold what it shows: its own
//! ([`cell_of`]) and, for a node of a Json or Xml tree, every node above it (`al_builtins::library_tree::parent_of`). A
//! write through a node changes what each node above it shows (the parent's `WriteTo`), and a read of a node joins the
//! nodes above it (its path, its document); a node taken off its tree keeps its own marks. An HttpHeaders handle and its
//! owner (a content, a request, a response, a client's default headers) hold one buffer, the header list; a File holds
//! the Blob its streams write. A Blob keeps
//! its marks in the buffer (`BlobBuf::marks`, so they travel with every copy of the Blob into a row), every other buffer
//! in [`Cells`], keyed by its address.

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

/// The buffers that hold what `v` shows, its own first (see the module comment).
pub(super) fn cells_of(v: &Value) -> Chain {
    let up = match v {
        Value::Library(_, h) => al_builtins::library_tree::parent_of(h),
        _ => None,
    };
    Chain { own: cell_of(v), up }
}

/// The buffers of [`cells_of`].
pub(super) struct Chain {
    own: Option<Cell>,
    /// The next node up the tree.
    up: Option<Rc<std::cell::RefCell<LibraryValue>>>,
}

impl Iterator for Chain {
    type Item = Cell;
    fn next(&mut self) -> Option<Cell> {
        if let Some(own) = self.own.take() {
            return Some(own);
        }
        let h = self.up.take()?;
        self.up = al_builtins::library_tree::parent_of(&h);
        Some(shared_cell(&h))
    }
}

/// The buffer `v` holds, or that the stream `v` reads or writes; `None` for a value no other variable can share.
fn cell_of(v: &Value) -> Option<Cell> {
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
                // One header list per owner: `GetHeaders` hands out a new handle on it each time (al-builtins `http/`).
                (LibraryValue::HttpHeaders(list), _) => shared(list),
                (LibraryValue::HttpContent(s), _) => shared(&s.headers),
                (LibraryValue::HttpRequest(s), _) => shared(&s.headers),
                (LibraryValue::HttpResponse(s), _) => shared(&s.headers),
                (LibraryValue::HttpClient(s), _) => shared(&s.default_headers),
                // A File's streams write the buffer it holds (al-builtins `file.rs` `FileState::blob`).
                (LibraryValue::File(f), _) => Some(Cell::Blob(std::sync::Arc::downgrade(&f.blob))),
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

    /// The marks of what `v` shows, when it holds a buffer.
    pub(super) fn of(&self, v: &Value) -> HitSet {
        cells_of(v).fold(HitSet::NONE, |m, c| m | self.marks(&c))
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

    /// Drops the marks of every buffer no variable holds any more.
    pub(super) fn drop_dead(&mut self) {
        self.0.retain(|_, (_, w)| w.strong_count() > 0);
    }
}
