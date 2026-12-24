//! The cell of a Blob buffer. The cell is the identity: every slot and stream of one Blob holds the same `Arc<BlobCell>`.
//! Behind it is the content ([`BlobBuf`]), and that is copied late: a second holder (`blob_copies`) gets a cell of its own that
//! reads the first one's buffer, and the first change through either cell ([`BlobCell::borrow_mut`]) gives that cell its own
//! copy. So a hand-over costs the same for every length of the content, and no reader or writer sees that a copy was late.
//! Entry: [`BlobCell`].

use crate::blob_copies::SharedBefore;
use crate::stream::BlobBuf;
use std::ops::{Deref, DerefMut};
use std::sync::{Arc, RwLock, RwLockReadGuard, RwLockWriteGuard, TryLockError};

/// A buffer that follows the borrowing rules of a `RefCell` (any number of readers or one writer,
/// else a panic) and can be shared between threads: the platform listings hold blob columns, and
/// the test threads read them.
#[derive(Debug)]
pub struct BlobCell(RwLock<Held>);

#[derive(Debug)]
#[allow(
    clippy::large_enum_variant,
    reason = "a box would cost every new Blob a second allocation"
)]
enum Held {
    /// A buffer no other cell reads.
    Own(BlobBuf),
    Together(Together),
}

/// A buffer this cell reads together with the cells of a hand-over, none of which changed it since. What belongs to one
/// holder alone is kept here and stays at its default in `buf`.
#[derive(Debug)]
struct Together {
    buf: Arc<BlobBuf>,
    shared_before: Option<SharedBefore>,
    own_temp_read: bool,
}

impl Together {
    /// The buffer with this holder's own marks.
    fn whole(&self) -> BlobBuf {
        self.marked(BlobBuf::clone(&self.buf))
    }

    fn marked(&self, buf: BlobBuf) -> BlobBuf {
        BlobBuf {
            shared_before: self.shared_before.clone(),
            own_temp_read: self.own_temp_read,
            ..buf
        }
    }
}

impl Held {
    fn buf(&self) -> &BlobBuf {
        match self {
            Held::Own(buf) => buf,
            Held::Together(t) => &t.buf,
        }
    }

    fn looked_at(&self) {
        let link = match self {
            Held::Own(buf) => &buf.shared_before,
            Held::Together(t) => &t.shared_before,
        };
        if let Some(link) = link {
            link.looked_at();
        }
    }

    /// The buffer as this cell's own, copied when another cell still reads it.
    fn own(&mut self) -> &mut BlobBuf {
        if let Held::Together(t) = self {
            let buf = std::mem::take(&mut t.buf);
            *self = Held::Own(t.marked(Arc::unwrap_or_clone(buf)));
        }
        match self {
            Held::Own(buf) => buf,
            Held::Together(_) => unreachable!("the buffer was made the cell's own above"),
        }
    }

    /// Lays the buffer open to a second cell.
    fn together(&mut self) -> &mut Together {
        if let Held::Own(buf) = self {
            let mut buf = std::mem::take(buf);
            *self = Held::Together(Together {
                shared_before: buf.shared_before.take(),
                own_temp_read: std::mem::take(&mut buf.own_temp_read),
                buf: Arc::new(buf),
            });
        }
        match self {
            Held::Together(t) => t,
            Held::Own(_) => unreachable!("the buffer was laid open above"),
        }
    }
}

impl Default for BlobCell {
    fn default() -> BlobCell {
        BlobCell::new(BlobBuf::default())
    }
}

impl BlobCell {
    pub fn new(buf: BlobBuf) -> BlobCell {
        BlobCell(RwLock::new(Held::Own(buf)))
    }

    /// Shared access; panics while the buffer is borrowed mutably, as `RefCell::borrow` does. The marks of the holder alone
    /// (`BlobBuf::shared_before`, `BlobBuf::own_temp_read`) are read through [`BlobCell::with_whole`].
    pub fn borrow(&self) -> BlobRead<'_> {
        let guard = self.read();
        guard.looked_at();
        BlobRead(guard)
    }

    /// Exclusive access; panics while the buffer is borrowed, as `RefCell::borrow_mut` does.
    pub fn borrow_mut(&self) -> BlobWrite<'_> {
        let Some(mut guard) = self.write() else {
            panic!("already borrowed")
        };
        guard.looked_at();
        guard.own();
        BlobWrite(guard)
    }

    /// Gives `read` the buffer with every mark of this holder, for a copy or a form of the whole buffer.
    pub fn with_whole<T>(&self, read: impl FnOnce(&BlobBuf) -> T) -> T {
        let guard = self.read();
        guard.looked_at();
        match &*guard {
            Held::Together(t) if t.own_temp_read || t.shared_before.is_some() => read(&t.whole()),
            held => read(held.buf()),
        }
    }

    /// The cell a second holder takes (`blob_copies`): it has this one's content and marks, but is not a record's own read
    /// (`BlobBuf::own_temp_read`). `linked`: a later write to one of the two flags a look at the other ([`SharedBefore`]).
    pub(crate) fn second(&self, linked: bool) -> BlobCell {
        let Some(mut guard) = self.write() else {
            // Somebody reads the buffer just now, so it cannot be laid open.
            assert!(!linked, "already borrowed");
            return BlobCell::new(self.with_whole(|buf| BlobBuf {
                shared_before: None,
                own_temp_read: false,
                ..buf.clone()
            }));
        };
        guard.looked_at();
        // The streams that follow a replaced buffer belong to its cell, and a copy stands in no view (`LiveView`).
        if !guard.buf().live_view.is_none() {
            let buf = guard.own();
            let shared_before = linked.then(|| buf.shared_before.get_or_insert_default().clone());
            return BlobCell::new(BlobBuf {
                shared_before,
                own_temp_read: false,
                ..buf.clone()
            });
        }
        let first = guard.together();
        BlobCell(RwLock::new(Held::Together(Together {
            buf: first.buf.clone(),
            shared_before: linked.then(|| first.shared_before.get_or_insert_default().clone()),
            own_temp_read: false,
        })))
    }

    fn read(&self) -> RwLockReadGuard<'_, Held> {
        match self.0.try_read() {
            Ok(g) => g,
            Err(TryLockError::Poisoned(p)) => p.into_inner(),
            Err(TryLockError::WouldBlock) => panic!("already mutably borrowed"),
        }
    }

    /// `None` while the buffer is borrowed.
    fn write(&self) -> Option<RwLockWriteGuard<'_, Held>> {
        match self.0.try_write() {
            Ok(g) => Some(g),
            Err(TryLockError::Poisoned(p)) => Some(p.into_inner()),
            Err(TryLockError::WouldBlock) => None,
        }
    }
}

/// What [`BlobCell::borrow`] gives.
pub struct BlobRead<'a>(RwLockReadGuard<'a, Held>);

impl Deref for BlobRead<'_> {
    type Target = BlobBuf;
    fn deref(&self) -> &BlobBuf {
        self.0.buf()
    }
}

/// What [`BlobCell::borrow_mut`] gives: the cell's own buffer.
pub struct BlobWrite<'a>(RwLockWriteGuard<'a, Held>);

impl Deref for BlobWrite<'_> {
    type Target = BlobBuf;
    fn deref(&self) -> &BlobBuf {
        self.0.buf()
    }
}

impl DerefMut for BlobWrite<'_> {
    fn deref_mut(&mut self) -> &mut BlobBuf {
        self.0.own()
    }
}

#[cfg(test)]
#[path = "blob_cell_tests.rs"]
mod tests;
