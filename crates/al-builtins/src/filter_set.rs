//! The filters of one record variable, in the order AL sees them (GetFilters, GetView, HasFilter, CopyFilters), and the
//! replacement of the filters of one field in one filter group that `SetRange` and `SetFilter` make.
//!
//! A `Vec<FieldFilter>` made that replacement a scan of every filter: with n filters set one by one, n scans of n
//! (al-runner issue 10996, corpus:"BQ Tests 9" BgQueryCache_Run_AllForms_100000Filters_FirstAnswer). A set of more than
//! [`INDEX_FROM`] filters keeps the (field, group) pairs it holds, so a replacement of a pair it does not hold scans
//! nothing. The index is a hint that is right only until the vector is touched: every access through `DerefMut` drops it,
//! and the next replacement rebuilds it. Only [`FilterSet::push`] and [`FilterSet::remove_key`] keep it. Reads, order and
//! contents are those of the `Vec` it dereferences to; a set of up to [`INDEX_FROM`] filters has no index and scans as
//! before.

use std::collections::HashSet;
use std::ops::{Deref, DerefMut};

use crate::filter::FieldFilter;

/// A set of this many filters or fewer is scanned, as it always was: the normal record holds none to five.
const INDEX_FROM: usize = 32;

#[derive(Default)]
pub struct FilterSet {
    items: Vec<FieldFilter>,
    /// The (field, group) of every item, while no `&mut` access to `items` happened since it was built.
    keys: Option<HashSet<(usize, i32)>>,
    /// The (field, group) of the filters a writer without a reading cell put there ([`FilterSet::note_unread_writer`]). A
    /// copy of the set carries it.
    unread_writer: Vec<(usize, i32)>,
    /// The (field, group) of the filters a report's `DataItemTableView` put there ([`FilterSet::note_item_view`]). A copy of
    /// the set carries it.
    item_view: Vec<(usize, i32)>,
}

impl FilterSet {
    /// Appends `filter` at the end, as `Vec::push`, and keeps the index.
    pub fn push(&mut self, filter: FieldFilter) {
        if let Some(keys) = &mut self.keys {
            keys.insert((filter.field, filter.group));
        }
        self.items.push(filter);
    }

    /// Removes the filters of `field` in `group` and keeps the order of the others: `retain` with that predicate.
    pub fn remove_key(&mut self, field: usize, group: i32) {
        self.unread_writer.retain(|k| *k != (field, group));
        self.item_view.retain(|k| *k != (field, group));
        if self.items.len() > INDEX_FROM {
            let items = &self.items;
            let keys = self
                .keys
                .get_or_insert_with(|| items.iter().map(|f| (f.field, f.group)).collect());
            if !keys.remove(&(field, group)) {
                return;
            }
        }
        #[cfg(test)]
        SCANS.with(|s| s.set(s.get() + 1));
        self.items.retain(|f| !(f.field == field && f.group == group));
    }

    /// `Vec::retain`, and ends the item view note of a filter it removes: a filter put in its place, by SetView or SetRecFilter,
    /// is one that code set, also when it says the same.
    pub fn retain(&mut self, keep: impl FnMut(&FieldFilter) -> bool) {
        self.keys = None;
        self.items.retain(keep);
        let items = &self.items;
        self.item_view
            .retain(|&(field, group)| items.iter().any(|f| f.field == field && f.group == group));
    }

    /// Takes every filter off, and the notes on them.
    pub fn clear(&mut self) {
        self.items.clear();
        self.keys = None;
        self.unread_writer.clear();
        self.item_view.clear();
    }

    /// Notes that a writer whose filters no cell reads back through a TestPage wrote the filters `which` names (al-vm
    /// `records/filter_writer.rs` says which writers those are). `SetRange` and `SetFilter` of the field end the note
    /// ([`FilterSet::remove_key`]). Runtime bookkeeping AL cannot see.
    pub fn note_unread_writer(&mut self, which: impl Fn(&FieldFilter) -> bool) {
        for f in self.items.iter().filter(|f| which(f)) {
            if !self.unread_writer.contains(&(f.field, f.group)) {
                self.unread_writer.push((f.field, f.group));
            }
        }
    }

    /// The (field, group) of the filters under a note.
    pub fn unread_writers(&self) -> &[(usize, i32)] {
        &self.unread_writer
    }

    /// Whether `filter`, one of this set, is under a note of [`FilterSet::note_unread_writer`].
    pub fn has_unread_writer(&self, filter: &FieldFilter) -> bool {
        self.unread_writer.contains(&(filter.field, filter.group))
    }

    /// Notes that a report's `DataItemTableView` gave the filters `which` names (al-vm `reports/item_view.rs`). Whatever takes
    /// the filter off ends the note ([`FilterSet::remove_key`], [`FilterSet::retain`], [`FilterSet::clear`]). Runtime bookkeeping AL cannot see.
    pub fn note_item_view(&mut self, which: impl Fn(&FieldFilter) -> bool) {
        for f in self.items.iter().filter(|f| which(f)) {
            if !self.item_view.contains(&(f.field, f.group)) {
                self.item_view.push((f.field, f.group));
            }
        }
    }

    /// Puts the filters of `from` that `which` names at the end, each with its item view note: for a caller that takes filters
    /// off a record and gives the same ones back.
    pub fn put_back(&mut self, from: &FilterSet, which: impl Fn(&FieldFilter) -> bool) {
        self.extend(from.iter().filter(|f| which(f)).cloned());
        self.note_item_view(|f| from.is_item_view(f) && which(f));
    }

    /// Whether `filter`, one of this set, is under a note of [`FilterSet::note_item_view`].
    pub fn is_item_view(&self, filter: &FieldFilter) -> bool {
        self.item_view.contains(&(filter.field, filter.group))
    }
}

#[cfg(test)]
thread_local!(static SCANS: std::cell::Cell<usize> = const { std::cell::Cell::new(0) });

/// The filters alone: the index and the notes are no state AL can see, and callers compare this text (al-vm
/// `temp_rec_position`, `UnlinkedPass`, the login's compared state).
impl std::fmt::Debug for FilterSet {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        self.items.fmt(f)
    }
}

impl Clone for FilterSet {
    /// The copy has no index: it is built when the copy needs it.
    fn clone(&self) -> FilterSet {
        FilterSet {
            items: self.items.clone(),
            keys: None,
            unread_writer: self.unread_writer.clone(),
            item_view: self.item_view.clone(),
        }
    }
}

impl From<Vec<FieldFilter>> for FilterSet {
    fn from(items: Vec<FieldFilter>) -> FilterSet {
        FilterSet {
            items,
            keys: None,
            unread_writer: Vec::new(),
            item_view: Vec::new(),
        }
    }
}

impl FromIterator<FieldFilter> for FilterSet {
    fn from_iter<I: IntoIterator<Item = FieldFilter>>(iter: I) -> FilterSet {
        FilterSet::from(iter.into_iter().collect::<Vec<_>>())
    }
}

impl<'a> IntoIterator for &'a FilterSet {
    type Item = &'a FieldFilter;
    type IntoIter = std::slice::Iter<'a, FieldFilter>;
    fn into_iter(self) -> Self::IntoIter {
        self.items.iter()
    }
}

impl<'a> IntoIterator for &'a mut FilterSet {
    type Item = &'a mut FieldFilter;
    type IntoIter = std::slice::IterMut<'a, FieldFilter>;
    fn into_iter(self) -> Self::IntoIter {
        self.keys = None;
        self.items.iter_mut()
    }
}

impl IntoIterator for FilterSet {
    type Item = FieldFilter;
    type IntoIter = std::vec::IntoIter<FieldFilter>;
    fn into_iter(self) -> Self::IntoIter {
        self.items.into_iter()
    }
}

impl Deref for FilterSet {
    type Target = Vec<FieldFilter>;
    fn deref(&self) -> &Vec<FieldFilter> {
        &self.items
    }
}

impl DerefMut for FilterSet {
    fn deref_mut(&mut self) -> &mut Vec<FieldFilter> {
        self.keys = None;
        &mut self.items
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::filter::FilterExpr;

    fn filter(field: usize, group: i32) -> FieldFilter {
        FieldFilter::new(field, FilterExpr::Range(None, None), group)
    }

    fn pairs(set: &FilterSet) -> Vec<(usize, i32)> {
        set.iter().map(|f| (f.field, f.group)).collect()
    }

    fn scans() -> usize {
        SCANS.with(std::cell::Cell::get)
    }

    #[test]
    fn many_new_keys_scan_nothing_and_a_replacement_keeps_the_order() {
        let mut set = FilterSet::default();
        let before = scans();
        for i in 0..5000 {
            set.remove_key(i % 500, (i / 500) as i32);
            set.push(filter(i % 500, (i / 500) as i32));
        }
        // Up to INDEX_FROM filters each replacement scans (the 33rd call builds the index); after that none does.
        assert_eq!(scans() - before, INDEX_FROM + 1);
        assert_eq!(set.len(), 5000);
        set.remove_key(7, 3);
        set.push(filter(7, 3));
        let mut want: Vec<(usize, i32)> = (0..5000).map(|i| (i % 500, (i / 500) as i32)).collect();
        want.retain(|&p| p != (7, 3));
        want.push((7, 3));
        assert_eq!(pairs(&set), want);
    }

    #[test]
    fn a_touch_through_deref_mut_drops_the_index() {
        let mut set = FilterSet::default();
        for i in 0..100 {
            set.push(filter(i, 0));
        }
        set.remove_key(1000, 0);
        set.retain(|f| f.field != 5);
        set.remove_key(5, 0);
        assert_eq!(set.len(), 99);
        set[0].field = 200;
        set.remove_key(200, 0);
        assert_eq!(set.len(), 98);
        set.remove_key(0, 0);
        assert_eq!(set.len(), 98);
    }

    /// The note names one (field, group), goes along with a copy, and ends when SetRange or SetFilter replaces the filter, or
    /// when every filter goes.
    #[test]
    fn an_unread_writer_is_noted_until_the_filter_is_replaced() {
        let mut set = FilterSet::default();
        set.push(filter(1, 0));
        set.push(filter(1, 2));
        set.note_unread_writer(|f| f.group == 0);
        let mut copy = set.clone();
        assert!(copy.has_unread_writer(&filter(1, 0)) && !copy.has_unread_writer(&filter(1, 2)));
        let mut plain = set.clone();
        plain.unread_writer.clear();
        assert_eq!(
            format!("{set:?}"),
            format!("{plain:?}"),
            "the note is no part of the text"
        );
        copy.remove_key(1, 0);
        copy.push(filter(1, 0));
        assert!(!copy.has_unread_writer(&filter(1, 0)));
        set.clear();
        set.push(filter(1, 0));
        assert!(!set.has_unread_writer(&filter(1, 0)));
    }

    #[test]
    fn an_item_view_filter_is_noted_in_copies_until_it_is_replaced() {
        let mut set = FilterSet::default();
        set.push(filter(1, 2));
        set.push(filter(2, 2));
        set.note_item_view(|_| true);
        let mut copy = set.clone();
        copy.remove_key(1, 2);
        copy.push(filter(1, 2));
        assert_eq!(
            copy.iter().map(|f| copy.is_item_view(f)).collect::<Vec<_>>(),
            [true, false]
        );
        assert!(set.iter().all(|f| set.is_item_view(f)));
        // A filter that `retain` takes off is no view filter when it is put back, and the others stay noted.
        let mut rewritten = set.clone();
        rewritten.retain(|f| f.field != 1);
        rewritten.push(filter(1, 2));
        assert_eq!(
            rewritten.iter().map(|f| rewritten.is_item_view(f)).collect::<Vec<_>>(),
            [true, false]
        );
        // `put_back` gives the same filters back with their notes, and only the named ones.
        let mut back = FilterSet::default();
        back.put_back(&rewritten, |f| f.group == 2);
        back.put_back(&rewritten, |f| f.field == 9);
        assert_eq!(
            back.iter().map(|f| (f.field, back.is_item_view(f))).collect::<Vec<_>>(),
            [(2, true), (1, false)]
        );
        set.clear();
        set.push(filter(1, 2));
        assert!(!set.is_item_view(&set[0]));
    }
}
