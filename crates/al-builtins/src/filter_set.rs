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
use std::rc::Rc;

use crate::filter::FieldFilter;

/// A set of this many filters or fewer is scanned, as it always was: the normal record holds none to five.
const INDEX_FROM: usize = 32;

#[derive(Default)]
pub struct FilterSet {
    items: Vec<FieldFilter>,
    /// The (field, group) of every item, while no `&mut` access to `items` happened since it was built.
    keys: Option<HashSet<(usize, i32)>>,
    /// What an XmlPort export notes about the view it gave the record; no state AL can see. A copy of the set carries it.
    pub xport: crate::xport_view::XportNote,
    /// The fields the record of `SetRecord` filters, on the Rec of the page that opened with it, until code writes a filter on one
    /// of them in any group; no state AL can see. A copy of the set carries it.
    set_record_fields: Option<Rc<[usize]>>,
    /// The filters of group 1 came from the table's set for a row read of the runtime (al-vm `Session::group1_view_now`), not
    /// from the variable: the set's signature then. No state AL can see. A copy of the set carries it.
    pub group1_from_set: Option<Rc<str>>,
}

impl FilterSet {
    /// Notes the fields that `given`, the filters of the record of `SetRecord`, filters.
    pub fn note_set_record(&mut self, given: &FilterSet) {
        self.set_record_fields = Some(given.iter().map(|f| f.field).collect());
    }

    /// Whether [`FilterSet::note_set_record`] noted the fields and no code wrote a filter on one of them since.
    pub fn keeps_set_record_fields(&self) -> bool {
        self.set_record_fields.is_some()
    }

    /// Code assigns another record's whole set (Copy, CopyFilters, SetTable, SetSelectionFilter). The note of
    /// [`FilterSet::note_set_record`] stays with the record variable it was made on: every filter here is written, so it
    /// goes, and the one of `from` does not come.
    pub fn assign(&mut self, from: FilterSet) {
        *self = from;
        self.set_record_fields = None;
    }

    /// Appends `filter` at the end, as `Vec::push`, and keeps the index.
    pub fn push(&mut self, filter: FieldFilter) {
        if let Some(keys) = &mut self.keys {
            keys.insert((filter.field, filter.group));
        }
        self.items.push(filter);
    }

    /// Removes the filters of `field` in `group` and keeps the order of the others: `retain` with that predicate.
    pub fn remove_key(&mut self, field: usize, group: i32) {
        self.xport.written(|f, g| (f, g) == (field, group));
        self.set_record_fields.take_if(|fields| fields.contains(&field));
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

    /// Removes the filters of `group` and keeps the order of the others.
    pub fn remove_group(&mut self, group: i32) {
        self.xport.written(|_, g| g == group);
        self.set_record_fields = None;
        self.retain(|f| f.group != group);
    }

    /// Replaces the filters of every group `covers` names with those of `from`. With every group covered the set ends equal to `from`, order included.
    pub fn replace_groups(&mut self, from: &FilterSet, covers: impl Fn(i32) -> bool) {
        self.xport.written(|_, g| covers(g));
        self.set_record_fields = None;
        if covers(1) {
            self.group1_from_set = from.group1_from_set.clone();
        }
        self.items.retain(|f| !covers(f.group));
        self.items
            .extend(from.items.iter().filter(|f| covers(f.group)).cloned());
        self.keys = None;
    }

    /// Takes every filter off, and the notes on them.
    pub fn clear(&mut self) {
        self.items.clear();
        self.keys = None;
        self.xport = Default::default();
        self.set_record_fields = None;
        self.group1_from_set = None;
    }
}

#[cfg(test)]
thread_local!(static SCANS: std::cell::Cell<usize> = const { std::cell::Cell::new(0) });

/// The filters alone: the index is no state AL can see, and callers compare this text (al-vm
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
            xport: self.xport.clone(),
            set_record_fields: self.set_record_fields.clone(),
            group1_from_set: self.group1_from_set.clone(),
        }
    }
}

impl From<Vec<FieldFilter>> for FilterSet {
    fn from(items: Vec<FieldFilter>) -> FilterSet {
        FilterSet {
            items,
            keys: None,
            xport: Default::default(),
            set_record_fields: None,
            group1_from_set: None,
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
    fn the_note_of_set_record_goes_with_a_write_of_one_of_its_fields() {
        let noted = || {
            let mut set = FilterSet::default();
            set.note_set_record(&vec![filter(2, 0), filter(3, 0)].into());
            set
        };
        let keeps = |write: &dyn Fn(&mut FilterSet)| {
            let mut set = noted();
            write(&mut set);
            set.keeps_set_record_fields()
        };
        assert!(keeps(&|s| s.remove_key(1, 0)));
        assert!(keeps(&|s| *s = s.clone()));
        assert!(!keeps(&|s| s.remove_key(3, 0)));
        assert!(!keeps(&|s| s.remove_key(2, 7)));
        assert!(!keeps(&|s| s.remove_group(0)));
        assert!(!keeps(&|s| s.replace_groups(&FilterSet::default(), |_| true)));
        assert!(!keeps(&|s| s.clear()));
        // A record's whole set assigned by code: neither the source's note nor the target's stays.
        assert!(!keeps(&|s| s.assign(noted())));
        assert!(!keeps(&|s| *s = Vec::new().into()));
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
}
