//! An order knows the assumptions it rests on: the marks the comparisons that built it made. A table keeps those of its
//! primary key (`PMap::order_marks`), a kept list those of its own key ([`Ordered`]). A read that uses an order raises
//! its marks ([`raise_order`], [`Ordered::used`]), also when another test or install code built it.
//! Unit tests: `memory/ordered_tests.rs`.

use super::*;
use al_builtins::assumptions::{HitBits, add_hit_bits, with_marks_apart};

/// Items in the order of a key, with the marks of the comparisons that put them there.
pub(super) struct Ordered<T> {
    items: Vec<T>,
    marks: HitBits,
}

impl<T> Ordered<T> {
    /// The items `build` puts in order.
    pub(super) fn built(build: impl FnOnce() -> Vec<T>) -> Ordered<T> {
        let (items, marks) = with_marks_apart(build);
        Ordered { items, marks }
    }

    /// This order with one write applied by `change`; `None` when that does not work out. It keeps the marks it had: the
    /// other rows stand where the earlier comparisons put them.
    pub(super) fn changed(&self, change: impl FnOnce(&[T]) -> Option<Vec<T>>) -> Option<Ordered<T>> {
        let (items, marks) = with_marks_apart(|| change(&self.items));
        items.map(|items| Ordered {
            items,
            marks: self.marks | marks,
        })
    }

    /// A read rests on this order: raises its marks.
    pub(super) fn used(&self) {
        add_hit_bits(self.marks);
    }
}

impl<T> std::ops::Deref for Ordered<T> {
    type Target = [T];
    fn deref(&self) -> &[T] {
        &self.items
    }
}

/// A read finds rows by the primary key order of `table`: raises the marks of that order, unless `equal_only` tells that
/// the read takes the rows equal to one value, wherever the others stand ([`Seek::one_key`], [`Seek::equal_only`]).
pub(super) fn raise_order(table: &Table, equal_only: impl FnOnce() -> bool) {
    let marks = table.order_marks();
    if marks != HitBits::EMPTY && !equal_only() {
        add_hit_bits(marks);
    }
}

impl Seek {
    /// Whether the bounds are one value each: the rows between them are the rows equal to them.
    pub(super) fn equal_only(&self) -> bool {
        let points = self.points.iter().filter(|p| **p).count();
        self.lo.len() == points && self.hi.len() == points
    }

    /// Whether the bounds hold every field of the key to one value: at most one row, so its order does not count.
    pub(super) fn one_key(&self) -> bool {
        self.equal_only() && self.lo.len() == self.fields.len()
    }
}
