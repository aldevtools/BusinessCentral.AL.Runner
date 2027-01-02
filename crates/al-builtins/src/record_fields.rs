//! A record's field buffer (`RecordState::fields`): the field values in the table's field order. Its length never changes
//! after the record is made, so it reads and writes as a slice (`[Value]`), never as a growable vector.
//!
//! The buffer is copy-on-write (issue 8570): a fresh record of a table whose initial values are all plain values shares
//! them (`Shared`) until something takes `&mut` to them, which copies them first. Every other buffer is `Owned`.
//!
//! The one invariant: a `Shared` slice is never written and holds only plain values, never a value with identity or
//! interior state (a Blob buffer, a RecordId, a List, ...). Al-vm `Session::initial_fields` is the only maker. So a Blob's
//! holder count (`RecordState::blob_copies_of`, the `Arc::strong_count` rules) sees the same holders as with a copy.
//!
//! Values of the buffer may carry a mark ([`ValueMark`]): the assumption they rest on. Its one owner is al-vm
//! `platform/assumed_value.rs` (the Field table's RelationFieldNo of a relation that names no field, issue 10396,
//! AllObjWithCaption's Object Subtype of a CDS table, and the values of a Key row, `platform/fields.rs` `key_row_mark`), which
//! sets it, clears it on a write of such a value and reads it. The mark goes with the values: a clone copies
//! it, and a buffer made from values (`Default`, `From<Vec<Value>>`, [`Fields::shared`]) has none. It is no part of
//! the values: `Debug`, `into_vec` and the iterators give the values alone.

use crate::assumptions::Assumption;
use crate::key_walk::ReadId;
use crate::value::Value;
use std::ops::{Deref, DerefMut};
use std::rc::Rc;

/// The values of the buffer that rest on an assumption: their positions (a bit each, counted from the first one), and the
/// assumption a read of one of them marks.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ValueMark {
    first: u32,
    cols: u32,
    pub assumption: Assumption,
}

impl ValueMark {
    /// The mark of the values at `cols`, or none when there is no such value.
    pub fn on(cols: impl IntoIterator<Item = usize>, assumption: Assumption) -> Option<ValueMark> {
        let cols: Vec<usize> = cols.into_iter().collect();
        let first = *cols.iter().min()? as u32;
        let bit = |at: usize| {
            1u32.checked_shl(at as u32 - first)
                .expect("the marked columns are within 32 of each other")
        };
        let cols = cols.into_iter().fold(0, |all, at| all | bit(at));
        Some(ValueMark {
            first,
            cols,
            assumption,
        })
    }

    /// Whether the value at `at` rests on the assumption.
    #[inline]
    pub fn covers(self, at: usize) -> bool {
        at.checked_sub(self.first as usize)
            .is_some_and(|at| at < 32 && self.cols >> at & 1 == 1)
    }

    /// The mark without the value at `at`.
    pub fn without(self, at: usize) -> Option<ValueMark> {
        let all = self.first as usize..self.first as usize + 32;
        ValueMark::on(all.filter(|&c| c != at && self.covers(c)), self.assumption)
    }
}

/// The field values of a record, in the table's field order.
#[derive(Clone)]
pub struct Fields {
    values: Values,
    /// The values that rest on an assumption, if any (see the module text).
    mark: Option<ValueMark>,
    /// The read that filled the buffer, when a walk under a lookup sort key rests on it ([`crate::key_walk`]). It goes with
    /// the values as the mark does.
    read: ReadId,
}

#[derive(Clone)]
enum Values {
    /// A buffer of the record's own. Its clone is a deep copy.
    Owned(Vec<Value>),
    /// Values shared with other buffers, read only; the first mutable access copies them into `Owned`. Its clone shares.
    Shared(Rc<[Value]>),
}

impl Fields {
    /// A buffer that shares `values` (a table's initial values, plain values only) until its first write.
    pub fn shared(values: Rc<[Value]>) -> Fields {
        Fields {
            values: Values::Shared(values),
            mark: None,
            read: ReadId::default(),
        }
    }

    /// The read a walk under a lookup sort key rests on; the default when none does.
    #[inline]
    pub fn read_id(&self) -> ReadId {
        self.read
    }

    /// Names the read that filled the buffer (`RecordState::settle_key_walk`, and the login image's thaw).
    pub fn set_read_id(&mut self, read: ReadId) {
        self.read = read;
    }

    /// Whether the buffer still shares its values with another (copied on the first write).
    pub fn is_shared(&self) -> bool {
        matches!(self.values, Values::Shared(_))
    }

    /// The values as a vector of their own.
    pub fn into_vec(self) -> Vec<Value> {
        match self.values {
            Values::Owned(v) => v,
            Values::Shared(rc) => rc.to_vec(),
        }
    }

    /// The values of the buffer that rest on an assumption, if any.
    #[inline]
    pub fn value_mark(&self) -> Option<ValueMark> {
        self.mark
    }

    /// Sets or drops the mark (al-vm `platform/assumed_value.rs` only).
    #[inline]
    pub fn set_value_mark(&mut self, mark: Option<ValueMark>) {
        self.mark = mark;
    }
}

impl Default for Fields {
    fn default() -> Fields {
        Fields::from(Vec::new())
    }
}

impl From<Vec<Value>> for Fields {
    fn from(v: Vec<Value>) -> Fields {
        Fields {
            values: Values::Owned(v),
            mark: None,
            read: ReadId::default(),
        }
    }
}

impl From<Fields> for Vec<Value> {
    fn from(f: Fields) -> Vec<Value> {
        f.into_vec()
    }
}

impl Deref for Fields {
    type Target = [Value];
    #[inline]
    fn deref(&self) -> &[Value] {
        match &self.values {
            Values::Owned(v) => v,
            Values::Shared(rc) => rc,
        }
    }
}

/// Every `&mut` to the values (indexing, `get_mut`, `iter_mut`, `swap`, `mem::replace` of an element) comes through here, so
/// a shared buffer is copied before the first write and the other holders keep their values. It leaves the mark as it is: it
/// cannot see which value is written, so the writers of a marked value drop the mark themselves.
impl DerefMut for Fields {
    #[inline]
    fn deref_mut(&mut self) -> &mut [Value] {
        if let Values::Shared(rc) = &self.values {
            self.values = Values::Owned(rc.to_vec());
        }
        match &mut self.values {
            Values::Owned(v) => v,
            Values::Shared(_) => unreachable!("copied above"),
        }
    }
}

/// Prints the values alone, as the `Vec<Value>` this type replaced did (not the mark).
impl std::fmt::Debug for Fields {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        <[Value] as std::fmt::Debug>::fmt(self, f)
    }
}

impl IntoIterator for Fields {
    type Item = Value;
    type IntoIter = std::vec::IntoIter<Value>;
    fn into_iter(self) -> Self::IntoIter {
        self.into_vec().into_iter()
    }
}

impl<'a> IntoIterator for &'a Fields {
    type Item = &'a Value;
    type IntoIter = std::slice::Iter<'a, Value>;
    fn into_iter(self) -> Self::IntoIter {
        self.iter()
    }
}

impl<'a> IntoIterator for &'a mut Fields {
    type Item = &'a mut Value;
    type IntoIter = std::slice::IterMut<'a, Value>;
    fn into_iter(self) -> Self::IntoIter {
        self.iter_mut()
    }
}

#[cfg(test)]
mod tests;
