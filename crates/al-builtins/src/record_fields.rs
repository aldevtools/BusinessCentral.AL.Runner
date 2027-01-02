//! A record's field buffer (`RecordState::fields`): the field values in the table's field order. Its length never changes
//! after the record is made, so it reads and writes as a slice (`[Value]`), never as a growable vector.
//!
//! The buffer is copy-on-write (issue 8570). Buffers of plain values ([`plain`]) share them until something takes `&mut` to
//! one of them, which copies them first: a fresh record shares its table's initial values ([`Fields::shared`]), and a clone
//! shares the buffer it was made from (a record handed by value, an xRec and a snapshot are mostly only read). A clone of a
//! buffer with any other value is a deep copy.
//!
//! The one invariant: values with more than one holder are all plain, never a value with identity or interior state (a Blob
//! buffer, a RecordId, a List, ...). So a Blob's holder count (`RecordState::blob_copies_of`, the `Arc::strong_count` rules)
//! sees the same holders as with a copy.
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

/// The values of the buffer that rest on an assumption: their positions (a bit each), and the assumption a read of one of
/// them marks.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ValueMark {
    cols: u32,
    pub assumption: Assumption,
}

impl ValueMark {
    /// The mark of the values at `cols`, or none when there is no such value.
    pub fn on(cols: impl IntoIterator<Item = usize>, assumption: Assumption) -> Option<ValueMark> {
        let bit = |at: usize| {
            1u32.checked_shl(at as u32)
                .expect("a marked column is one of the first 32")
        };
        let cols = cols.into_iter().fold(0, |all, at| all | bit(at));
        (cols != 0).then_some(ValueMark { cols, assumption })
    }

    /// Whether the value at `at` rests on the assumption.
    #[inline]
    pub fn covers(self, at: usize) -> bool {
        at < 32 && self.cols >> at & 1 == 1
    }

    /// The mark without the value at `at`.
    pub fn without(self, at: usize) -> Option<ValueMark> {
        ValueMark::on((0..32).filter(|&c| c != at && self.covers(c)), self.assumption)
    }
}

/// Whether `v` holds no state of its own beside its value, so a copy of it is as good as the value itself.
#[inline]
pub fn plain(v: &Value) -> bool {
    matches!(
        v,
        Value::Null
            | Value::Boolean(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Byte(_)
            | Value::Char(_)
            | Value::Text(_)
            | Value::Code(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Duration(_)
            | Value::Guid(_)
            | Value::DateFormula(_)
            | Value::Option(..)
            | Value::Enum(..)
    )
}

/// The field values of a record, in the table's field order.
pub struct Fields {
    /// More than one holder: shared, so all plain and read only (see the module text).
    values: Rc<Vec<Value>>,
    /// The values that rest on an assumption, if any (see the module text).
    mark: Option<ValueMark>,
    /// The read that filled the buffer, when a walk under a lookup sort key rests on it ([`crate::key_walk`]). It goes with
    /// the values as the mark does.
    read: ReadId,
}

impl Clone for Fields {
    fn clone(&self) -> Fields {
        let values = if self.is_shared() || self.iter().all(plain) {
            Rc::clone(&self.values)
        } else {
            Rc::new(self.to_vec())
        };
        Fields {
            values,
            mark: self.mark,
            read: self.read,
        }
    }
}

impl Fields {
    /// A buffer that shares `values` (a table's initial values, plain values only) until its first write.
    pub fn shared(values: Rc<Vec<Value>>) -> Fields {
        debug_assert!(values.iter().all(plain));
        Fields {
            values,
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
        Rc::strong_count(&self.values) > 1
    }

    /// The values as a vector of their own.
    pub fn into_vec(self) -> Vec<Value> {
        Rc::unwrap_or_clone(self.values)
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
            values: Rc::new(v),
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
        &self.values
    }
}

/// Every `&mut` to the values (indexing, `get_mut`, `iter_mut`, `swap`, `mem::replace` of an element) comes through here, so
/// a shared buffer is copied before the first write and the other holders keep their values. It leaves the mark as it is: it
/// cannot see which value is written, so the writers of a marked value drop the mark themselves.
impl DerefMut for Fields {
    #[inline]
    fn deref_mut(&mut self) -> &mut [Value] {
        Rc::make_mut(&mut self.values).as_mut_slice()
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
