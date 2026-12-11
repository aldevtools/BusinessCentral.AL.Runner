//! The `SetLoadFields` list of a record variable (`LoadState::list`) and its one reader. `RecordRef.SetTable` may hand a
//! RecordRef's list on in place of the record's own (assumption `load-fields-set-table-list`). Every read of the list goes
//! through [`LoadList::request`] or [`LoadList::empty_served`], which take that assumption while the list is a handed-on one:
//! the fields are private to this module, so a read that decides a value cannot skip the mark. Writes, the copy paths
//! (`Clone`, `PartialEq`) and the RecordRef.Get(RecordId) set-aside take none: they decide no value.

use crate::assumptions::{Assumption, assume};

/// `SetLoadFields`: the field positions requested; `None` is the table's default (all).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct LoadList {
    request: Option<Vec<usize>>,
    /// `request` is empty and a Get after a full Get of the row through another variable reads every field loaded
    /// (`Session::row_cache_get`): the last `SetLoadFields` named only FlowFields and FlowFilters, or `RecordRef.SetTable`
    /// handed on a RecordRef's empty list. `RecordRef.SetLoadFields(0)` and `AddLoadFields` clear it; read only with an
    /// empty request.
    empty_served: bool,
    /// `request` is the list `RecordRef.SetTable` handed on in place of the record's own; a read of it takes assumption
    /// `load-fields-set-table-list`. A list the record sets itself ([`LoadList::replace`]) and `Clear` drop it;
    /// `AddLoadFields` with fields keeps it, the list still starts from the handed-on one.
    set_table_list: bool,
}

/// The list RecordRef.Get(RecordId) sets aside while the ref fetches the full row ([`LoadList::set_aside`]).
#[must_use]
pub struct SetAside(LoadList);

impl LoadList {
    /// Takes the assumption when the list is a handed-on one: the caller reads it to decide a value.
    fn mark(&self) {
        if self.set_table_list {
            assume(Assumption::LoadFieldsSetTableList);
        }
    }

    /// The requested field positions; `None` is the full load.
    pub fn request(&self) -> Option<&Vec<usize>> {
        self.mark();
        self.request.as_ref()
    }

    /// See the field: an empty request a Get after a full Get of the row serves fully loaded.
    pub fn empty_served(&self) -> bool {
        self.mark();
        self.empty_served
    }

    /// The record's own call replaces the whole `SetLoadFields` request (SetLoadFields, AddLoadFields(), SetBaseLoadFields,
    /// Reset, RecordRef.SetLoadFields): the request no longer comes from `RecordRef.SetTable`.
    pub fn replace(&mut self, request: Option<Vec<usize>>) {
        self.request = request;
        self.set_table_list = false;
    }

    pub fn set_empty_served(&mut self, empty_served: bool) {
        self.empty_served = empty_served;
    }

    /// Adds the fields the request lacks; the full load stays as it is. A handed-on list stays handed on.
    pub fn add(&mut self, fields: impl IntoIterator<Item = usize>) {
        if let Some(req) = &mut self.request {
            for p in fields {
                if !req.contains(&p) {
                    req.push(p);
                }
            }
        }
    }

    /// RecordRef.SetTable hands `src`'s list on (refs.rs `set_table_load_list` cites the pins); an empty one is served. A
    /// list equal to the record's own changes nothing and is not marked.
    pub fn hand_on(&mut self, src: &LoadList) {
        let empty_served = src.empty_served || src.request.as_ref().is_some_and(Vec::is_empty);
        if (&self.request, self.empty_served) == (&src.request, empty_served) {
            return;
        }
        self.request = src.request.clone();
        self.empty_served = empty_served;
        self.set_table_list = true;
    }

    /// Takes the list out, leaving the full load, until [`LoadList::restore`].
    pub fn set_aside(&mut self) -> SetAside {
        SetAside(std::mem::take(self))
    }

    pub fn restore(&mut self, aside: SetAside) {
        *self = aside.0;
    }

    /// Heap bytes of the list (the login image's size estimate).
    pub fn heap_bytes(&self) -> usize {
        self.request
            .as_ref()
            .map_or(0, |r| r.len() * std::mem::size_of::<usize>())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::assumptions::take_hits;

    fn handed_on() -> LoadList {
        let mut l = LoadList::default();
        l.replace(Some(vec![3]));
        let src = LoadList::default();
        l.hand_on(&src);
        l
    }

    #[test]
    fn every_read_of_a_handed_on_list_takes_the_mark() {
        let l = handed_on();
        take_hits();
        let _ = l.request();
        assert!(take_hits().contains(&Assumption::LoadFieldsSetTableList));
        let _ = l.empty_served();
        assert!(take_hits().contains(&Assumption::LoadFieldsSetTableList));
    }

    #[test]
    fn own_list_and_writes_take_no_mark() {
        let mut l = handed_on();
        take_hits();
        l.add([4]);
        let aside = l.set_aside();
        l.restore(aside);
        let copy = l.clone();
        assert!(copy == l);
        assert!(!take_hits().contains(&Assumption::LoadFieldsSetTableList));
        l.replace(None);
        let _ = l.request();
        assert!(!take_hits().contains(&Assumption::LoadFieldsSetTableList));
    }
}
