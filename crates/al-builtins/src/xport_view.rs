//! The view a linked nested table element of an XmlPort export starts each pass with ([`ViewStart`]), and the note on a record
//! ([`XportNote`], carried by its `FilterSet` and so by every copy of the record) that tells which readers see that BC gives the
//! element this view back and keeps its link in filter group 4, set once before OnPreXmlItem. A reader whose answer is the one the
//! record gave without the two rules passes no assumption `xmlport-linked-pass-view` (corpus-pr2678:"LT XTN View Tests"; al-vm
//! `xmlports/pass.rs` sets the notes, `xmlports/linked_rows.rs` compares the rows a reader gets).

use std::rc::Rc;

use crate::assumptions::{Assumption, assume};
use crate::filter::FieldFilter;
use crate::record_op::RecordOp;
use crate::value::RecordState;

/// The filter group of the link of a linked nested table element: BC's Link group.
pub const LINK_GROUP: i32 = 4;

/// The filters, key, direction and MarkedOnly of a table element record at the start of a pass.
#[derive(Clone)]
pub struct ViewStart {
    pub filters: Vec<FieldFilter>,
    pub filter_group: i32,
    pub key: usize,
    pub adhoc: Option<(usize, Vec<usize>)>,
    pub ascending: bool,
    pub field_descending: u32,
    pub marked_only: bool,
}

impl ViewStart {
    pub fn of(r: &RecordState) -> ViewStart {
        ViewStart {
            filters: r.filters.to_vec(),
            filter_group: r.filter_group,
            key: r.key,
            adhoc: r.adhoc.clone(),
            ascending: r.ascending,
            field_descending: r.field_descending,
            marked_only: r.marked_only,
        }
    }

    pub fn restore(self, r: &mut RecordState) {
        r.filters = self.filters.into();
        r.filter_group = self.filter_group;
        r.key = self.key;
        r.adhoc = self.adhoc;
        r.ascending = self.ascending;
        r.field_descending = self.field_descending;
        r.marked_only = self.marked_only;
    }

    /// The primary key, ascending.
    pub fn primary_ascending(&self) -> bool {
        self.key == 0 && self.adhoc.is_none() && self.ascending && self.field_descending == 0
    }

    /// Whether `r` reads its table as this view does. A record with MarkedOnly does not tell: its marks are not part of the view.
    pub fn reads_as(&self, r: &RecordState) -> bool {
        !r.marked_only
            && !self.marked_only
            && (r.key, r.ascending, r.field_descending) == (self.key, self.ascending, self.field_descending)
            && r.adhoc == self.adhoc
            && r.filters.len() == self.filters.len()
            && r.filters
                .iter()
                .zip(&self.filters)
                .all(|(now, then)| now.identical(then))
    }

    /// The view a later export of the instance starts from without a SourceTableView, where the export before started from `self`
    /// and the record holds `left` now. It is `left`, unless the filters GetFilters lists are the ones they were at the start of
    /// that export: then the filters of every group and the current group go back to `self`, and the key and the direction stay
    /// `left`'s (corpus-pr2678:"LT XTN View Tests"). `same_text` tells whether GetFilters writes two filters of one field alike:
    /// `SetRange(F, 30)` and `SetFilter(F, '30')` are one text, `'30..30'` is another.
    pub fn after_export(&self, left: ViewStart, same_text: impl Fn(&FieldFilter, &FieldFilter) -> bool) -> ViewStart {
        match self.lists_the_filters_of(&left, same_text) {
            true => ViewStart {
                filters: self.filters.clone(),
                filter_group: self.filter_group,
                ..left
            },
            false => {
                // Without a group of its own the link of this export would go to another group than that of the export before.
                if left.filter_group != self.filter_group {
                    assume(Assumption::XmlportLinkedPassView);
                }
                left
            }
        }
    }

    /// Whether GetFilters lists the same for both: MarkedOnly and the filters of the current group, whichever group that is.
    fn lists_the_filters_of(&self, other: &ViewStart, same_text: impl Fn(&FieldFilter, &FieldFilter) -> bool) -> bool {
        let listed = |v: &ViewStart| v.filters.iter().filter(|f| f.group == v.filter_group).count();
        self.marked_only == other.marked_only
            && listed(self) == listed(other)
            && (self.filters.iter().filter(|f| f.group == self.filter_group))
                .all(|f| (other.slot(f.field, other.filter_group)).is_some_and(|o| same_text(f, o)))
    }

    fn slot(&self, field: usize, group: i32) -> Option<&FieldFilter> {
        self.filters.iter().find(|f| f.field == field && f.group == group)
    }
}

/// What a record says about the export of the element it belongs to, or was copied from.
#[derive(Default, Clone)]
pub struct XportNote {
    /// The slots of the link fields that would hold other filters without a group of its own for the link: it would stand in the
    /// current group and be set again before the rows are read. A write of the slot is the same with both and ends its entry.
    without: Vec<Slot>,
    /// The view this pass started from and the one the record held before: until the pass read its rows, and after that where the
    /// record still shows it ([`pass_read`]).
    pub restored: Option<Rc<Restored>>,
}

/// The filters one field would have in one filter group.
#[derive(Clone)]
struct Slot {
    field: usize,
    group: i32,
    filters: Vec<FieldFilter>,
}

impl XportNote {
    /// Code or the export writes the filters `slot` (field, group) names, or takes them off.
    pub fn written(&mut self, slot: impl Fn(usize, i32) -> bool) {
        self.without.retain(|s| !slot(s.field, s.group));
        if let Some(v) = &mut self.restored
            && v.start
                .filters
                .iter()
                .chain(&v.left.filters)
                .any(|f| slot(f.field, f.group))
        {
            Rc::make_mut(v).filters_written(slot);
        }
    }
}

/// `method` ran on `r` with `args` arguments: a key, a direction or MarkedOnly that code wrote whole is the same with both views.
pub fn part_written(r: &mut RecordState, method: RecordOp, args: usize) {
    let writes = match method {
        RecordOp::SetCurrentKey | RecordOp::SetView => true,
        RecordOp::Ascending | RecordOp::MarkedOnly => args > 0,
        _ => false,
    };
    let Some(v) = r.filters.xport.restored.as_mut().filter(|_| writes) else {
        return;
    };
    let Restored { start, left, .. } = Rc::make_mut(v);
    match method {
        RecordOp::MarkedOnly => left.marked_only = start.marked_only,
        RecordOp::Ascending => (left.ascending, left.field_descending) = (start.ascending, start.field_descending),
        _ => {
            // Another key ends the directions of single fields.
            if (left.key, &left.adhoc) != (r.key, &r.adhoc) {
                left.field_descending = 0;
            }
            (left.key, left.adhoc) = (start.key, start.adhoc.clone());
        }
    }
}

/// The filters `r` would hold without a group of its own for the link.
fn held_without(r: &RecordState) -> impl Iterator<Item = &FieldFilter> {
    let slots = &r.filters.xport.without;
    (r.filters.iter())
        .filter(|f| !slots.iter().any(|s| (s.field, s.group) == (f.field, f.group)))
        .chain(slots.iter().flat_map(|s| &s.filters))
}

/// The filters `r` would hold on `fields` without a group of its own for the link.
pub fn without_link_group(r: &RecordState, fields: &[usize]) -> Vec<FieldFilter> {
    let on = held_without(r).filter(|f| fields.contains(&f.field));
    on.cloned().collect()
}

/// Whether every filter of `r` would stand in `group` without a group of its own for the link.
pub fn all_in_without_link_group(r: &RecordState, group: i32) -> bool {
    held_without(r).all(|f| f.group == group)
}

/// Notes that `r` would hold `filters` on `fields` without a group of its own for the link.
pub fn note_without_link_group(r: &mut RecordState, fields: &[usize], filters: &[FieldFilter]) {
    let in_slot = |of: &[FieldFilter], field, group| -> Vec<FieldFilter> {
        let on = of.iter().filter(|f| (f.field, f.group) == (field, group));
        on.cloned().collect()
    };
    let mut without: Vec<Slot> = Vec::new();
    for f in r.filters.iter().chain(filters).filter(|f| fields.contains(&f.field)) {
        let (field, group) = (f.field, f.group);
        let filters = in_slot(filters, field, group);
        let now = in_slot(&r.filters, field, group);
        let same = now.len() == filters.len() && now.iter().zip(&filters).all(|(a, b)| a.expr.identical(&b.expr));
        if !same && !without.iter().any(|s| (s.field, s.group) == (field, group)) {
            without.push(Slot { field, group, filters });
        }
    }
    r.filters.xport.without = without;
}

/// Rows are read through the filters of `r` by a reader that does not compare them: assumed when the filters are others without a
/// group of its own for the link.
pub fn rows_read(r: &RecordState) {
    if link_filters_differ(r) {
        assume(Assumption::XmlportLinkedPassView);
    }
}

/// Whether an export noted anything on `r`.
pub fn is_noted(r: &RecordState) -> bool {
    let note = &r.filters.xport;
    note.restored.is_some() || !note.without.is_empty()
}

/// Whether `r` could let other rows through, or the same in another order, without the two rules.
pub fn view_differs(r: &RecordState) -> bool {
    link_filters_differ(r) || shows_restored(r)
}

/// `r` as it would be without the two rules and without a note: the link where it would stand, and what the pass before left where
/// this pass wrote nothing. `None`: not decided ([`Restored::undone`]).
pub fn without_rules(r: &RecordState) -> Option<RecordState> {
    let mut other = r.clone();
    other.filters = held_without(r).cloned().collect();
    if let Some(v) = &r.filters.xport.restored {
        v.undone(&other)?.restore(&mut other);
    }
    Some(other)
}

/// [`without_rules`] of `r`, where only the restored view puts a filter in `group`: the pass before left none there.
pub fn left_without_group(r: &RecordState, group: i32) -> Option<RecordState> {
    let holds = |s: &RecordState| s.filters.iter().any(|f| f.group == group);
    if !holds(r) || !shows_restored(r) {
        return None;
    }
    without_rules(r).filter(|left| !holds(left))
}

/// Whether the filters of `r` on the link fields are others without a group of its own for the link. The group a filter stands in
/// does not matter, except the OR group.
fn link_filters_differ(r: &RecordState) -> bool {
    let slots = &r.filters.xport.without;
    if slots.is_empty() {
        return false;
    }
    let fields: Vec<_> = slots.iter().map(|s| s.field).collect();
    let without = without_link_group(r, &fields);
    let now: Vec<_> = r.filters.iter().filter(|f| fields.contains(&f.field)).collect();
    let alike = |a: &FieldFilter, b: &FieldFilter| {
        a.field == b.field && (a.group == b.group || a.group >= 0 && b.group >= 0) && a.expr.identical(&b.expr)
    };
    let gone = without.iter().any(|w| !now.iter().any(|n| alike(w, n)));
    let new = now.iter().any(|n| !without.iter().any(|w| alike(w, n)));
    gone || new
}

/// `start` replaced `left` at the start of a pass; `links` are the fields of the link, which each pass sets anew. A part the code
/// of the pass wrote since stands in `left` as in `start`: it is the same with both.
#[derive(Clone)]
pub struct Restored {
    pub start: ViewStart,
    pub left: ViewStart,
    pub links: Vec<usize>,
}

fn same(a: Option<&FieldFilter>, b: Option<&FieldFilter>) -> bool {
    match (a, b) {
        (None, None) => true,
        (Some(a), Some(b)) => a.expr.identical(&b.expr),
        _ => false,
    }
}

/// Whether `f` is a filter on one of the link fields `links`: [`XportNote`] tells those apart slot by slot.
fn of_link(f: &FieldFilter, links: &[usize]) -> bool {
    links.contains(&f.field)
}

impl Restored {
    /// The restored view of a pass of the element with `links`, or `None` where it is the one the record holds.
    pub fn over(start: &ViewStart, r: &RecordState, links: Vec<usize>) -> Option<Restored> {
        let now = ViewStart::of(r);
        let left = match &r.filters.xport.restored {
            // The pass before read no row, or the same rows with the view it had without the rule: that view goes on.
            Some(before) if before.shows(r) => before.undone(r).unwrap_or_else(|| {
                assume(Assumption::XmlportLinkedPassView);
                before.left.clone()
            }),
            _ => now,
        };
        let differs = Restored::parts(start, &left, &links).any(|p| p);
        differs.then(|| Restored {
            start: start.clone(),
            left,
            links,
        })
    }

    /// Code wrote the filters `slot` names. In the group the pass started with they could have gone to the group the pass before
    /// left: that stays open ([`Restored::undone`]).
    fn filters_written(&mut self, slot: impl Fn(usize, i32) -> bool) {
        let Restored { start, left, .. } = self;
        let open = (start.filter_group != left.filter_group).then_some(start.filter_group);
        let ended = |f: &FieldFilter| slot(f.field, f.group) && Some(f.group) != open;
        left.filters.retain(|f| !ended(f));
        left.filters.extend(start.filters.iter().filter(|f| ended(f)).cloned());
    }

    /// Whether each part of view `a` differs from the same part of `b`: the filters by field and group, then group, key,
    /// direction and MarkedOnly.
    fn parts<'a>(a: &'a ViewStart, b: &'a ViewStart, links: &'a [usize]) -> impl Iterator<Item = bool> + 'a {
        (a.filters.iter().chain(&b.filters))
            .filter(|f| !of_link(f, links))
            .map(|f| (f.field, f.group))
            .map(|(field, group)| !same(a.slot(field, group), b.slot(field, group)))
            .chain([
                a.filter_group != b.filter_group,
                (a.key, &a.adhoc) != (b.key, &b.adhoc),
                a.ascending != b.ascending,
                a.field_descending != b.field_descending,
                a.marked_only != b.marked_only,
            ])
    }

    /// The view of `r` with what the pass before left in the parts the code of this pass did not write. `None` where the code wrote
    /// a filter in the group the pass started with and the pass before left another group: the filter could have gone there.
    fn undone(&self, r: &RecordState) -> Option<ViewStart> {
        let (start, left, now) = (&self.start, &self.left, ViewStart::of(r));
        let written = |f: &FieldFilter| !same(start.slot(f.field, f.group), now.slot(f.field, f.group));
        let in_start_group = |f: &&FieldFilter| f.group == start.filter_group;
        if start.filter_group != left.filter_group
            && (start.filters.iter().chain(&now.filters))
                .filter(in_start_group)
                .any(written)
        {
            return None;
        }
        let kept = |f: &&FieldFilter| of_link(f, &self.links) || written(f);
        let given = |f: &&FieldFilter| !kept(f);
        let filters = (now.filters.iter().filter(kept)).chain(left.filters.iter().filter(given));
        fn part<T: PartialEq>(start: &T, left: T, now: T) -> T {
            if now == *start { left } else { now }
        }
        let (key, adhoc) = part(
            &(start.key, start.adhoc.clone()),
            (left.key, left.adhoc.clone()),
            (now.key, now.adhoc.clone()),
        );
        Some(ViewStart {
            filters: filters.cloned().collect(),
            filter_group: part(&start.filter_group, left.filter_group, now.filter_group),
            key,
            adhoc,
            ascending: part(&start.ascending, left.ascending, now.ascending),
            field_descending: part(&start.field_descending, left.field_descending, now.field_descending),
            marked_only: part(&start.marked_only, left.marked_only, now.marked_only),
        })
    }

    /// Whether record `r` shows a part of the restored view that differs from what the pass before left: a part the code of this
    /// pass wrote itself is the same with both.
    pub fn shows(&self, r: &RecordState) -> bool {
        let (start, left) = (&self.start, &self.left);
        let now = ViewStart::of(r);
        let filters = (start.filters.iter().chain(&left.filters)).any(|f| {
            let (s, l) = (start.slot(f.field, f.group), left.slot(f.field, f.group));
            !of_link(f, &self.links) && !same(s, l) && same(s, now.slot(f.field, f.group))
        });
        // A filter written in the restored group would have gone to the group the pass before left.
        let moved = start.filter_group != left.filter_group
            && (now.filter_group == start.filter_group
                || (now.filters.iter())
                    .any(|f| f.group == start.filter_group && !same(Some(f), left.slot(f.field, f.group))));
        let part = |differs: bool, kept: bool| differs && kept;
        filters
            || moved
            || part(
                (start.key, &start.adhoc) != (left.key, &left.adhoc),
                (start.key, &start.adhoc) == (now.key, &now.adhoc),
            )
            || part(start.ascending != left.ascending, start.ascending == now.ascending)
            || part(
                start.field_descending != left.field_descending,
                start.field_descending == now.field_descending,
            )
            || part(
                start.marked_only != left.marked_only,
                start.marked_only == now.marked_only,
            )
    }
}

/// Whether `r` shows a part of a restored view that the pass before did not leave.
fn shows_restored(r: &RecordState) -> bool {
    r.filters.xport.restored.as_ref().is_some_and(|n| n.shows(r))
}

/// The pass read its rows: a restored view stays noted only where `r` shows it, for the readers after that.
pub fn pass_read(r: &mut RecordState) {
    if !shows_restored(r) {
        r.filters.xport.restored = None;
    }
}

/// Code uses the view of `r` itself, not rows.
pub fn view_used(r: &RecordState) {
    if shows_restored(r) {
        assume(Assumption::XmlportLinkedPassView);
    }
}

/// Code reads the filters of `r` in its current group, those of `field` alone or whether it has any (`only_whether`): assumed when
/// the answer is another one without a group of its own for the link.
pub fn filters_read(r: &RecordState, field: Option<usize>, only_whether: bool) {
    let slots = &r.filters.xport.without;
    let mut here = (slots.iter())
        .filter(|s| s.group == r.filter_group && field.is_none_or(|f| f == s.field))
        .peekable();
    if here.peek().is_none() {
        return;
    }
    let fields: Vec<_> = slots.iter().map(|s| s.field).collect();
    let in_group = |f: &FieldFilter| f.group == r.filter_group;
    let now = r.filters.iter().any(in_group);
    let others = r.filters.iter().any(|f| in_group(f) && !fields.contains(&f.field));
    let without = others || without_link_group(r, &fields).iter().any(in_group);
    if !only_whether || now != without {
        assume(Assumption::XmlportLinkedPassView);
    }
}
