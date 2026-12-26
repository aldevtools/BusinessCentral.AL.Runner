//! The `SetLoadFields` list of a record variable (`LoadState::list`) and its one reader. `RecordRef.SetTable` may hand a
//! RecordRef's list on in place of the record's own (assumption `load-fields-set-table-list`). Every read of the list goes
//! through [`LoadList::request`] or [`LoadList::empty_served`], which take that assumption while the list is a handed-on one:
//! the fields are private to this module, so a read that decides a value cannot skip the mark. Writes, the copy paths
//! (`Clone`, `PartialEq`) and the RecordRef.Get(RecordId) set-aside take none: they decide no value.

use crate::assumptions::{Assumption, assume};

/// `SetLoadFields`: the field positions requested; `None` is the table's default (all).
#[derive(Debug, Clone, Default)]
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
    /// `request` is the one a by-value copy did not take from its caller's record (assumption `by-value-record-copy`): the
    /// copy reads it as no request, and it is only kept for the reads whose answer it would change
    /// ([`LoadList::left_request`]). It moves with the list, and every call that replaces the list ends it.
    left_with_caller: bool,
}

/// Two lists are equal when a record reads them alike: a request left with the caller is no request.
impl PartialEq for LoadList {
    fn eq(&self, other: &LoadList) -> bool {
        let read = |l: &LoadList| (l.empty_served, l.set_table_list);
        self.taken() == other.taken() && read(self) == read(other)
    }
}

impl Eq for LoadList {}

/// The list RecordRef.Get(RecordId) sets aside while the ref fetches the full row ([`LoadList::set_aside`]).
#[must_use]
pub struct SetAside(LoadList);

impl LoadList {
    /// Takes the assumption when the list is a handed-on one: the caller reads it to decide a value.
    fn mark(&self) {
        if self.set_table_list {
            assume(Assumption::LoadFieldsSetTableList);
        }
        if self.left_with_caller {
            assume(Assumption::ByValueRecordCopy);
        }
    }

    /// The requested field positions; `None` is the full load.
    pub fn request(&self) -> Option<&Vec<usize>> {
        self.mark();
        self.taken()
    }

    /// The request for a step that records assumption `by-value-record-copy` itself where the left request would change its
    /// answer: a fetch (`LoadState::loaded_without`), a copy, the functions that answer from the request.
    pub fn request_noted(&self) -> Option<&Vec<usize>> {
        if self.set_table_list {
            assume(Assumption::LoadFieldsSetTableList);
        }
        self.taken()
    }

    fn taken(&self) -> Option<&Vec<usize>> {
        self.request.as_ref().filter(|_| !self.left_with_caller)
    }

    /// The request this list would hold if the by-value copy had taken its caller's; `None` where nothing was left.
    pub fn left_request(&self) -> Option<&Vec<usize>> {
        self.request.as_ref().filter(|_| self.left_with_caller)
    }

    /// The by-value copy that holds this list does not take the request in it.
    pub fn leave_with_caller(&mut self) {
        if self.request_noted().is_some() {
            self.left_with_caller = true;
            self.set_table_list = false;
        }
    }

    /// This list with the request it left with its caller taken: what the copy would hold without the assumption.
    pub fn with_left_request(mut self) -> LoadList {
        self.left_with_caller = false;
        self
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
        self.left_with_caller = false;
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
        let empty_served = src.empty_served || src.taken().is_some_and(Vec::is_empty);
        self.set_table_list |= (self.taken(), self.empty_served) != (src.taken(), empty_served);
        self.request = src.request.clone();
        self.empty_served = empty_served;
        self.left_with_caller = src.left_with_caller;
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
