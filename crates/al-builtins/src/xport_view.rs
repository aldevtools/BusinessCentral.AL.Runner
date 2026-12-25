//! The view a linked nested table element of an XmlPort export starts each pass with ([`ViewStart`]), and the note on a record
//! ([`XportNote`], carried by its `FilterSet` and so by every copy of the record) that tells which readers see that BC gives the
//! element this view back and hides its link. A reader whose answer is the one the record gave without the two rules passes no
//! assumption `xmlport-linked-pass-view` (corpus-pr2678:"LT XTN View Tests"; al-vm `xmlports/pass.rs` sets the notes).

use std::rc::Rc;

use crate::assumptions::{Assumption, assume};
use crate::filter::FieldFilter;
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

/// What a record says about the last pass of the element it belongs to, or was copied from.
#[derive(Default, Clone)]
pub struct XportNote {
    /// The group the link filter would stand in without a group of its own: the readers of that group showed it.
    pub link_in: Option<i32>,
    /// The view this pass started from and the one the record held before, while the pass has not read its rows.
    pub restored: Option<Rc<Restored>>,
}

/// `start` replaced `left` at the start of a pass; `links` are the fields of the link, which each pass sets anew.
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

/// Whether `f` is a filter of the link over the fields `links`, which each pass sets anew.
fn of_link(f: &FieldFilter, links: &[usize]) -> bool {
    f.group == LINK_GROUP && links.contains(&f.field)
}

impl Restored {
    /// The restored view of a pass of the element with `links`, or `None` where it is the one the record holds.
    pub fn over(start: &ViewStart, r: &RecordState, links: Vec<usize>) -> Option<Restored> {
        let now = ViewStart::of(r);
        let left = match &r.filters.xport.restored {
            // The pass before ended without reading a row, on parts of a view that are not decided yet.
            Some(before) if before.shows(r) => {
                if Restored::parts(start, &now, &links).any(|p| p) {
                    assume(Assumption::XmlportLinkedPassView);
                }
                before.left.clone()
            }
            _ => now,
        };
        let differs = Restored::parts(start, &left, &links).any(|p| p);
        differs.then(|| Restored {
            start: start.clone(),
            left,
            links,
        })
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

/// Code or the row read uses the view of `r`.
pub fn view_used(r: &RecordState) {
    if r.filters.xport.restored.as_ref().is_some_and(|n| n.shows(r)) {
        assume(Assumption::XmlportLinkedPassView);
    }
}

/// Code reads the filters of `r` in its current group, those of `field` alone or whether it has any (`only_whether`): assumed when
/// the answer with the link in the group it stood in is another one.
pub fn filters_read(r: &RecordState, field: Option<usize>, only_whether: bool) {
    let Some(link_in) = r.filters.xport.link_in else {
        return;
    };
    let group = r.filter_group;
    let read = |f: &&FieldFilter| field.is_none_or(|p| p == f.field);
    let link = |f: &&FieldFilter| f.group == LINK_GROUP;
    let now: Vec<_> = r.filters.iter().filter(|f| f.group == group).filter(read).collect();
    let links: Vec<_> = r.filters.iter().filter(link).filter(read).collect();
    let mut before: Vec<_> = (now.iter().copied())
        .filter(|f| !link(f) && !(group == link_in && links.iter().any(|l| l.field == f.field)))
        .collect();
    if group == link_in {
        before.extend(&links);
    }
    let kept = match only_whether {
        true => now.is_empty() == before.is_empty(),
        false => {
            now.len() == before.len()
                && before
                    .iter()
                    .all(|b| now.iter().any(|n| n.field == b.field && same(Some(b), Some(n))))
        }
    };
    if !kept {
        assume(Assumption::XmlportLinkedPassView);
    }
}
