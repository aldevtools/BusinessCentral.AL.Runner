//! What SetView, SetRecFilter and CopyFilter wrote into a group 1 set, for the calls main ran without it (assumption
//! `group-one-set-every-call`, al-runner issue 12500).
//!
//! These calls made no set before, so code under them ran clean. They refuse nothing now: a call that reads filters
//! ([`reads_filters`]) reads the set where a rule serves it and is flagged; every other call gives what it gives without it.
//! - A set only they wrote is an entry of [`MadeIn::View`].
//! - A SetRange or SetFilter over such a set makes the entry it makes on a table with no set. What the views wrote on other
//!   fields stays beside it ([`Entry::views`]): the older rules answer from the entry, then the views' part is added.
//!
//! Entry points: `view_set_use` and `with_views` (by `group1_use`), `field_written_over_views` (by `set_global_group_filter`
//! and `group1_written`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The calls whose answer depends on the filters of their variable in filter group 1.
fn reads_filters(op: Group1Op) -> bool {
    use RecordOp::*;
    match op {
        Group1Op::Record(m) => matches!(
            m,
            Count
                | CountApprox
                | IsEmpty
                | Find
                | FindFirst
                | FindLast
                | FindSet
                | Next
                | CalcSums
                | DeleteAll
                | ModifyAll
                | GetView
                | GetFilter
                | GetFilters
                | HasFilter
                | GetRangeMin
                | GetRangeMax
        ),
        Group1Op::RecordRef(m) => matches!(
            m,
            "Count"
                | "CountApprox"
                | "IsEmpty"
                | "Find"
                | "FindFirst"
                | "FindLast"
                | "FindSet"
                | "Next"
                | "DeleteAll"
                | "ModifyAll"
                | "GetView"
                | "GetFilters"
                | "HasFilter"
        ),
        Group1Op::Page | Group1Op::RowRead | Group1Op::OwnRead => false,
    }
}

impl Entry {
    /// See [`MadeIn::View`].
    pub(super) fn by_view(&self) -> bool {
        self.made_in == MadeIn::View
    }

    /// Every filter of the table's set.
    fn whole(&self) -> Vec<FieldFilter> {
        self.filters.iter().chain(&self.views).cloned().collect()
    }

    /// The text of [`Self::whole`], as [`group1_signature`] gives it.
    pub(super) fn whole_signature(&self) -> String {
        match self.views.is_empty() {
            true => self.signature.clone(),
            false => signature_of(&self.whole(), 1),
        }
    }

    /// `own`, the group 1 filters of a variable, are the entry's or those of the whole set.
    pub(super) fn is_held_as(&self, own: &str) -> bool {
        self.signature == own || !self.views.is_empty() && self.whole_signature() == own
    }
}

impl Session {
    /// What the call `op` reads where only views made the set `e`.
    pub(super) fn view_set_use(&self, rec: &Rec, (table, e): (u32, &Entry), op: Group1Op, args: &[Value]) -> Group1Use {
        if !reads_filters(op) || group1_signature(&rec.borrow()) == e.signature {
            return Group1Use::Own;
        }
        if e.taken_back() {
            assume(Assumption::GroupOneSetEveryCall);
            drop_old_group1(rec);
            return Group1Use::Own;
        }
        if self.rest(rec, (e, &e.filters), op, args).is_some() {
            return Group1Use::Own;
        }
        assume(Assumption::GroupOneSetEveryCall);
        Group1Use::Shared {
            table,
            filters: e.filters.clone(),
            step: LoopStep::Other,
            asks: None,
        }
    }

    /// `use_`, what the call `op` reads of the entry `e`, with what views wrote on other fields of the table.
    pub(super) fn with_views(
        &self,
        rec: &Rec,
        (table, e): (u32, &Entry),
        (op, args): (Group1Op, &[Value]),
        use_: Group1Use,
    ) -> Group1Use {
        if e.views.is_empty() || !reads_filters(op) || self.rest(rec, (e, &e.views), op, args).is_some() {
            return use_;
        }
        assume(Assumption::GroupOneSetEveryCall);
        let (step, asks) = match use_ {
            Group1Use::Shared { step, asks, .. } => (step, asks),
            Group1Use::Own => (LoopStep::Other, None),
        };
        Group1Use::Shared {
            table,
            filters: e.whole(),
            step,
            asks,
        }
    }

    /// The group 1 filters of `rec` where it holds the entry of its table and views wrote on other fields: they stay on it
    /// after a call that ran with the whole set.
    pub(super) fn held_beside_views(&self, table: u32, rec: &Rec) -> Option<Vec<FieldFilter>> {
        let e = (self.global_group1.filters.by_table.get(&table)).filter(|e| !e.views.is_empty())?;
        let r = rec.borrow();
        (group1_signature(&r) == e.signature).then(|| r.filters.iter().filter(|f| f.group == 1).cloned().collect())
    }

    /// A call wrote or cleared the filter on `field` of the table's set: what a view wrote there is gone. An entry with no
    /// other filter left is a set of views again.
    pub(super) fn field_written_over_views(&mut self, table: u32, field: Option<usize>) {
        let Some(e) = self.global_group1.filters.by_table.get_mut(&table) else {
            return;
        };
        e.views.retain(|f| Some(f.field) != field);
        if e.views.is_empty() || !e.filters.is_empty() || e.temporary_not_at_clears.is_some() {
            return;
        }
        let filters = std::mem::take(&mut e.views);
        *e = Entry {
            signature: signature_of(&filters, 1),
            filters,
            views: Vec::new(),
            setter: None,
            find_set_readers: Vec::new(),
            temporary_not_at_clears: None,
            worker: WorkerReads::None,
            marks: HitBits::EMPTY,
            by_rule: false,
            field_written: false,
            cleared_by_another: false,
            made_in: MadeIn::View,
        };
    }
}
