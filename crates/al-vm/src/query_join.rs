//! The joins of a query and the filters on the joined rows. Entry point: `Session::joined_rows`.
//!
//! The rule (corpus PR 3045, assumption `query-outer-join-column-filter`): every join runs first, in declaration order. Then
//! one pass filters the finished rows (`Session::judge`). Grouping, the filters on totals, the order and the row limit
//! follow (`queries.rs`).
//!
//! The pinned corpus covers a narrower rule alone: a static ColumnFilter on the child of an outer join makes it an inner join
//! (`ir::QueryItem::inner_by_column_filter`), every filter judges a missing row with the defaults, and nothing links to a
//! missing row. Each joined row carries which of the two rules gives it (`GivenBy`), so one run of the joins gives the result
//! and the rows only the pinned rule gives. A result is marked only where they differ. A shape or a type the probe does not
//! measure keeps the pinned rule's answer.

use std::cmp::Ordering;
use std::collections::HashMap;
use std::sync::Arc;

use crate::Session;
use crate::queries::{JoinedRow, Plan};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr, all_match_on};
use al_builtins::library_kind::LibraryKind;
use al_builtins::native::{Signal, unsupported};
use al_builtins::ops;
use al_builtins::query_column_filter::ColumnFilterState;
use al_builtins::query_run::QueryRow;
use al_builtins::value::{QueryState, RtType, Value};
use al_data::TableDef;
use al_ir as ir;

/// The row of a dataitem with no match under an outer join.
const NO_MATCH: Vec<Value> = Vec::new();

/// What a query variable sets for a read of its rows.
pub(crate) struct RowSettings {
    /// `QueryState::filters`.
    pub(crate) filters: Vec<(usize, ColumnFilterState)>,
    /// `QueryState::cleared`: columns whose static ColumnFilter only the pinned rule still applies (`RowFilter::removed`).
    pub(crate) cleared: Vec<usize>,
    /// The row limit; 0 for none.
    top: usize,
}

impl RowSettings {
    pub(crate) fn of(def: &ir::Query, q: &QueryState) -> RowSettings {
        RowSettings {
            filters: q.filters.clone(),
            cleared: q.cleared.clone(),
            top: usize::try_from(q.top.unwrap_or(def.top)).unwrap_or(0),
        }
    }

    /// The first row within the row limit where `rows` and `pinned`, the result of the pinned rule, differ.
    pub(crate) fn first_difference(&self, rows: &[QueryRow], pinned: &[QueryRow]) -> Option<usize> {
        let limit = if self.top > 0 { self.top } else { usize::MAX };
        let (ours, theirs) = (rows.len().min(limit), pinned.len().min(limit));
        let same = |(a, b): (&QueryRow, &QueryRow)| format!("{:?}", a.columns) == format!("{:?}", b.columns);
        (rows[..ours].iter().zip(&pinned[..theirs]))
            .position(|pair| !same(pair))
            .or((ours != theirs).then_some(ours.min(theirs)))
    }
}

/// The rows of a query, and the first of them that differs from the result of the pinned rule.
pub(crate) struct QueryRows {
    pub(crate) rows: Vec<QueryRow>,
    pub(crate) differs_from: Option<usize>,
}

/// The joined rows that pass the filters, one row of each dataitem's table.
pub(crate) struct JoinedRows {
    pub(crate) rows: Vec<JoinedRow>,
    pub(crate) pinned: PinnedRows,
}

/// The joined rows the pinned rule gives.
pub(crate) enum PinnedRows {
    Same,
    Other(Vec<JoinedRow>),
    /// It refuses the shape of the joins.
    Refused,
}

/// Which of the two rules of the file header gives a joined row.
#[derive(Clone, Copy, PartialEq)]
struct GivenBy {
    measured: bool,
    pinned: bool,
}

impl GivenBy {
    const BOTH: GivenBy = GivenBy {
        measured: true,
        pinned: true,
    };

    fn any(self) -> bool {
        self.measured || self.pinned
    }

    fn and(self, other: GivenBy) -> GivenBy {
        GivenBy {
            measured: self.measured && other.measured,
            pinned: self.pinned && other.pinned,
        }
    }

    fn or(self, other: GivenBy) -> GivenBy {
        GivenBy {
            measured: self.measured || other.measured,
            pinned: self.pinned || other.pinned,
        }
    }
}

/// A filter on a stored field that decides whether a joined row stays.
pub(crate) struct RowFilter {
    pub(crate) item: usize,
    pub(crate) filter: FieldFilter,
    /// A DataItemTableFilter, not a filter on a column.
    pub(crate) table: bool,
    /// The scan of the dataitem applies it to the rows that exist (`Plan::scan`).
    pub(crate) at_scan: bool,
    /// The probe measures what it does to a missing row of this field type.
    pub(crate) measured: bool,
    /// A `SetRange(Column)` without a value took it away: only the pinned rule still applies it.
    pub(crate) removed: bool,
}

// The value read from a missing row, by a filter or by a link (corpus PR 3045, assumption `query-outer-join-column-filter`):
// below the first dataitem the field holds its type's default. A missing row of the first dataitem holds no value, so no
// filter and no link matches it.

/// Whether a missing row of dataitem `item` reads as the type's default.
fn holds_default(item: usize) -> bool {
    item != 0
}

/// Whether the probe measures a filter on a field of type `ty` against a missing row of dataitem `item`: these types, and
/// only Code for a DataItemTableFilter (`table`) below the first dataitem. Of Decimal and Date only column filters are
/// measured.
pub(crate) fn missing_row_measured(ty: &RtType, item: usize, table: bool) -> bool {
    match ty {
        RtType::Code(_) => true,
        RtType::Text(_) | RtType::Integer | RtType::Boolean | RtType::Option(_) | RtType::Enum(_) => {
            !table || !holds_default(item)
        }
        RtType::Decimal | RtType::Date => !table,
        _ => false,
    }
}

/// Refuses the joins the pinned rule does not cover.
fn pinned_shape(def: &ir::Query) -> Result<(), Signal> {
    let Some(level) = def.items.iter().position(|i| i.right_outer) else {
        return Ok(());
    };
    if def.items[level].parent != Some(level - 1) || level + 1 != def.items.len() {
        return unsupported(
            "a right or full outer join that is not the innermost of a chain of dataitems (not pinned)",
        );
    }
    if !def.items[level].link_items.is_empty() {
        return unsupported("a right or full outer join whose link reads a dataitem further out (not pinned)");
    }
    Ok(())
}

/// One run of the joins.
struct JoinRun {
    out: Vec<(JoinedRow, GivenBy)>,
    /// Per dataitem, the rows some row above links to, by primary key. Only for right and full outer joins.
    linked: Vec<HashMap<String, GivenBy>>,
    /// A row only the measured rule gives met a link the probe does not measure: the query keeps the pinned rule's rows.
    /// Not for a shape the pinned rule refuses, where that link refuses.
    unmeasured: bool,
}

/// The link of a dataitem to the rows chosen above it.
struct Link {
    filters: Vec<FieldFilter>,
    /// It reads a missing row, or is below one.
    from_missing: bool,
    /// It reads the missing first dataitem.
    from_first: bool,
    /// The probe measures it: a cross join, or a link `Session::missing_link_measured` allows.
    measured: bool,
}

impl Link {
    /// Whether the linked fields of `row` equal the link's values. `trim`: trailing blanks of a Text are ignored, which the
    /// measured rule does (corpus PR 3045); the pinned rule returns such a row from a right or full outer join a second time,
    /// as an unlinked one.
    fn equals(&self, row: &[Value], trim: bool) -> bool {
        self.filters.iter().all(|f| {
            let FilterExpr::Eq(v) = &f.expr else { return false };
            match (v, &row[f.field]) {
                (Value::Text(a), Value::Text(b)) if trim => {
                    a.as_str().trim_end_matches(' ') == b.as_str().trim_end_matches(' ')
                }
                (a, b) => ops::compare(a, b).ok() == Some(Ordering::Equal),
            }
        })
    }
}

impl Session {
    /// Settles the joins of `plan`, whose filters are complete: which rule applies, and which inner joins are outer joins under
    /// it. A filter over a FlowField is measured by neither the probe nor beside it, so such a query keeps the pinned rule.
    pub(crate) fn settle_joins(&mut self, def: &ir::Query, plan: &mut Plan) -> Result<(), Signal> {
        plan.kept_outer = vec![false; def.items.len()];
        if !plan.post.is_empty() {
            plan.pinned_joins = true;
            for f in &mut plan.row_filters {
                (f.measured, f.removed) = (false, false);
            }
            return pinned_shape(def);
        }
        if let Err(refused) = pinned_shape(def) {
            if !plan.group_values.is_empty() || plan.row_filters.iter().any(|f| !f.measured) {
                return Err(refused);
            }
            plan.beyond_pinned = true;
        }
        let has_right = def.items.iter().any(|i| i.right_outer);
        for (i, item) in def.items.iter().enumerate() {
            if !item.inner_by_column_filter || item.left_outer || plan.group_values.filters_item(i) {
                continue;
            }
            // Whether the links below are measured depends on which dataitems have no row: `join_from` decides it on the rows.
            let mut stays_outer = true;
            for f in plan.row_filters.iter().filter(|f| f.item == i && !f.removed) {
                // Without a right or full outer join, a missing row the filter drops cannot change anything: the join stays
                // inner and the scan keeps the filter.
                stays_outer &= f.measured && (has_right || self.default_passes(item.table, f)?);
            }
            plan.kept_outer[i] = stays_outer;
        }
        Ok(())
    }

    /// Whether the probe measures the link of the dataitem at `level` where `missing` says which dataitems above it have no
    /// row. One rule for every measured type: a part that reads a row compares its value, a part that reads a missing
    /// dataitem compares the type default, and every part must match (corpus PR 3045, "LT OL Link Tests", "LT SK Tests").
    /// Not measured: parts of two types, a part that skips more than one missing dataitem, the missing first dataitem for
    /// types other than Code and Integer (it matches nothing), and the session types under a right outer join.
    fn missing_link_measured(&self, def: &ir::Query, level: usize, missing: impl Fn(usize) -> bool) -> bool {
        use RtType::{
            BigInteger, Boolean, Code, Date, DateTime, Decimal, Duration, Enum, Guid, Integer, Library, Option, Text,
            Time,
        };
        let item = &def.items[level];
        let field = |i: usize, f: usize| {
            let table = self.engine.tables[def.items[i].table].as_ref().expect("table");
            &table.fields[f].ty
        };
        let right_join = def.items[..=level].iter().any(|i| i.right_outer && !i.left_outer);
        let mut first_part = None;
        item.link.iter().enumerate().all(|(k, (own, theirs))| {
            let Some(linked) = item.link_items.get(k).copied().or(item.parent) else {
                return true;
            };
            let (own, source) = (field(level, *own), field(linked, *theirs));
            let kind = std::mem::discriminant(own);
            if kind != std::mem::discriminant(source)
                || *first_part.get_or_insert(kind) != kind
                || (linked + 1..level).filter(|&i| missing(i)).count() > 1
            {
                return false;
            }
            if missing(linked) && !holds_default(linked) {
                return matches!(own, Integer | Code(_));
            }
            match own {
                Integer | Code(_) | Text(_) | Boolean | Option(_) | Enum(_) | Date | Decimal | Guid | BigInteger => {
                    true
                }
                DateTime | Time | Duration | Library(LibraryKind::RecordId) => !right_join,
                _ => false,
            }
        })
    }

    /// Joins the dataitems and filters the joined rows.
    pub(crate) fn joined_rows(&mut self, def: &ir::Query, plan: &Plan) -> Result<JoinedRows, Signal> {
        let mut run = JoinRun {
            out: Vec::new(),
            linked: vec![HashMap::new(); def.items.len()],
            unmeasured: false,
        };
        let by = GivenBy {
            measured: true,
            pinned: !plan.beyond_pinned,
        };
        self.join_from(def, plan, 0, &mut Vec::new(), by, &mut run)?;
        // The rows a right or full outer join adds: those no row above links to, with the dataitems above missing
        // (corpus:"LT P71 Join None"/Join_Right_NoFilter, Join_Full_NoFilter; corpus:"LT P71 Shape Loc From Item":
        // Shape_Full_ZoneN, with the dataitem below an inner join). They go through the joins below like any other row, so the
        // levels run in declaration order.
        for level in (0..def.items.len()).filter(|&i| def.items[i].right_outer) {
            let t: Arc<TableDef> = self.engine.tables[def.items[level].table].clone().expect("table");
            for row in self.scanned(plan, level, &t, &plan.scan[level])? {
                let mut added = by;
                if let Some(linked) = run.linked[level].get(&row_id(&t, &row)) {
                    added.measured &= !linked.measured;
                    added.pinned &= !linked.pinned;
                }
                let mut chosen = vec![NO_MATCH; level];
                chosen.push(row);
                self.join_from(def, plan, level + 1, &mut chosen, added, &mut run)?;
            }
        }
        if run.unmeasured {
            let pinned = run.out.into_iter().filter(|(_, by)| by.pinned);
            return Ok(JoinedRows {
                rows: pinned.map(|(row, _)| row).collect(),
                pinned: PinnedRows::Same,
            });
        }
        let pinned = if plan.beyond_pinned {
            PinnedRows::Refused
        } else if run.out.iter().all(|(_, by)| *by == GivenBy::BOTH) {
            PinnedRows::Same
        } else {
            let pinned = run.out.iter().filter(|(_, by)| by.pinned);
            PinnedRows::Other(pinned.map(|(row, _)| row.clone()).collect())
        };
        let measured = run.out.into_iter().filter(|(_, by)| by.measured);
        Ok(JoinedRows {
            rows: measured.map(|(row, _)| row).collect(),
            pinned,
        })
    }

    /// Joins the dataitems from `level` on to the rows in `chosen`, which the rules `by` give.
    fn join_from(
        &mut self,
        def: &ir::Query,
        plan: &Plan,
        level: usize,
        chosen: &mut JoinedRow,
        by: GivenBy,
        run: &mut JoinRun,
    ) -> Result<(), Signal> {
        if !by.any() {
            return Ok(());
        }
        let Some(item) = def.items.get(level) else {
            let by = self.judge(def, plan, chosen, by)?;
            if by.any() {
                run.out.push((chosen.clone(), by));
            }
            return Ok(());
        };
        let t: Arc<TableDef> = self.engine.tables[item.table].clone().expect("table");
        let link = self.link(def, level, &t, chosen)?;
        let mut rows = Vec::new();
        let links_missing = by.measured && !plan.pinned_joins && (link.measured || plan.beyond_pinned);
        let matches_nothing = link.from_first && link.measured;
        if !link.from_missing || (links_missing && !matches_nothing) {
            let mut filters = plan.scan[level].clone();
            filters.extend(link.filters.iter().cloned());
            rows = self.scanned(plan, level, &t, &filters)?;
        }
        if link.from_missing && !link.measured && !rows.is_empty() {
            return unsupported(
                "a link that reads a dataitem without a row, where a row holds the default value (not measured)",
            );
        }
        // The pinned rule does not give this row, or would drop it here.
        let head_only = by.measured && (!by.pinned || (plan.kept_outer[level] && !item.left_outer));
        run.unmeasured |= link.from_missing && !link.measured && head_only && !plan.beyond_pinned;
        let matched = by.and(GivenBy {
            measured: true,
            pinned: !link.from_missing,
        });
        // corpus:"QJ Query Join Tests"/LeftOuterJoin_KeepsUnmatchedParent_WithDefaultChildColumns: the unmatched parent is
        // kept, the child's columns hold their defaults (`NO_MATCH` stands for the row).
        let mut unmatched = GivenBy {
            measured: false,
            pinned: false,
        };
        if item.parent.is_some() {
            unmatched.measured = by.measured
                && rows.is_empty()
                && (item.left_outer
                    || (plan.kept_outer[level] && !self.child_failed_the_scan(plan, level, &t, &link)?));
            unmatched.pinned = by.pinned && item.left_outer && (rows.is_empty() || link.from_missing);
        }
        if item.right_outer {
            for row in &rows {
                let found = matched.and(GivenBy {
                    measured: link.equals(row, !plan.pinned_joins),
                    pinned: link.equals(row, false),
                });
                if found.any() {
                    let linked = run.linked[level].entry(row_id(&t, row)).or_insert(found);
                    *linked = linked.or(found);
                }
            }
        }
        for row in rows {
            chosen.push(row);
            self.join_from(def, plan, level + 1, chosen, matched, run)?;
            chosen.pop();
        }
        chosen.push(NO_MATCH);
        self.join_from(def, plan, level + 1, chosen, unmatched, run)?;
        chosen.pop();
        Ok(())
    }

    /// The link of the dataitem at `level` as filters on its table `t`. It may read the parent's row or an item further out
    /// (corpus branch al-runtime-rs-staging, the file header of corpus:"PX Query Probe"), and every equality holds
    /// (corpus:"QDTF Multi Link Tests"). Parts of one DataItemLink may name different dataitems
    /// (corpus:"LT P100 Mixed Link"/P100_Inner, P100_GrandOnly, P100_InnerColumnFilterOnA, P100_InnerColumnFilterOnC).
    /// A missing row reads as the header of `holds_default` says. A link that reads only dataitems with a row, under a missing
    /// parent, joins by their values (corpus PR 3045).
    fn link(&mut self, def: &ir::Query, level: usize, t: &TableDef, chosen: &JoinedRow) -> Result<Link, Signal> {
        let item = &def.items[level];
        let mut link = Link {
            filters: Vec::new(),
            from_missing: false,
            from_first: false,
            measured: !item.link.is_empty() || !(item.left_outer || item.inner_by_column_filter),
        };
        let Some(parent) = item.parent else {
            return Ok(link);
        };
        link.from_missing = chosen[parent].is_empty() || item.link_items.iter().any(|&a| chosen[a].is_empty());
        if link.from_missing {
            link.measured &= self.missing_link_measured(def, level, |i| chosen[i].is_empty());
        }
        for (k, (own, theirs)) in item.link.iter().enumerate() {
            let linked = item.link_items.get(k).copied().unwrap_or(parent);
            let own_ty = &t.fields[*own].ty;
            let source = self.engine.tables[def.items[linked].table].clone().expect("table");
            let source_ty = &source.fields[*theirs].ty;
            link.from_first |= chosen[linked].is_empty() && !holds_default(linked);
            // The default also finds the rows that make an unmeasured link from the first dataitem refuse.
            let value = match chosen[linked].get(*theirs) {
                Some(v) => v.clone(),
                None => self.default_value(source_ty),
            };
            link.filters.push(FieldFilter {
                equal_ends: None,
                lang: al_builtins::filter::filter_language(),
                field: *own,
                expr: FilterExpr::Eq(ops::convert(value, own_ty)?),
                group: 0,
            });
        }
        Ok(link)
    }

    /// The rows of the table `t` of the dataitem at `level` that pass `filters`.
    fn scanned(
        &mut self,
        plan: &Plan,
        level: usize,
        t: &TableDef,
        filters: &[FieldFilter],
    ) -> Result<Vec<Vec<Value>>, Signal> {
        let cx = self.cx.clone();
        self.refuse_filter_over_rolled(&cx, t, filters)?;
        let mut rows = Vec::new();
        self.each_row(&cx, t, filters, |row| {
            if plan.keys.as_ref().is_some_and(|k| !k.admits(level, row)) {
                return Ok(());
            }
            // A query over a Time a database column holds past the day: its value and order are not probed (`sqltime`).
            if row.iter().any(crate::sqltime::is_rolled) {
                return unsupported("a query over a Time stored as 23:59:59.999 (not probed)");
            }
            rows.push(row.to_vec());
            Ok(())
        })?;
        Ok(rows)
    }

    /// Whether a linked row exists that a filter of the scan rejected: then the row above has a match, and goes with it. The
    /// values of that row are not read.
    fn child_failed_the_scan(&mut self, plan: &Plan, level: usize, t: &TableDef, link: &Link) -> Result<bool, Signal> {
        if plan.scan[level].is_empty() || (link.from_missing && (!link.measured || link.from_first)) {
            return Ok(false);
        }
        let cx = self.cx.clone();
        self.refuse_filter_over_rolled(&cx, t, &link.filters)?;
        let mut found = false;
        self.each_row(&cx, t, &link.filters, |_| {
            found = true;
            Ok(())
        })?;
        Ok(found)
    }

    /// The one filter pass over a finished joined row. A row that exists meets the filter with its value. A missing row never
    /// passes a DataItemTableFilter or a filter on the first dataitem; any other filter judges it with the type's default. Under
    /// the pinned rule every filter does. Returns which of the rules `by` keep the row.
    fn judge(&mut self, def: &ir::Query, plan: &Plan, joined: &JoinedRow, mut by: GivenBy) -> Result<GivenBy, Signal> {
        for f in &plan.row_filters {
            let row = &joined[f.item];
            let missing = row.is_empty();
            let passes = if missing {
                self.default_passes(def.items[f.item].table, f)?
            } else if f.at_scan {
                true
            } else {
                if let Some(why) = row[f.filter.field].unknown() {
                    return unsupported(why.to_string());
                }
                f.filter.expr.matches(&row[f.filter.field])?
            };
            let never = missing && f.measured && (f.table || !holds_default(f.item));
            by = by.and(GivenBy {
                measured: f.removed || (passes && !never),
                pinned: passes,
            });
            if !by.any() {
                break;
            }
        }
        Ok(by)
    }

    /// Whether the default value passes `f`, checked the way `f` checks a row of `table`.
    fn default_passes(&mut self, table: usize, f: &RowFilter) -> Result<bool, Signal> {
        let row = self.filled(table, &NO_MATCH);
        if f.at_scan {
            return all_match_on(std::slice::from_ref(&f.filter), &row, true);
        }
        if let Some(why) = row[f.filter.field].unknown() {
            return unsupported(why.to_string());
        }
        f.filter.expr.matches(&row[f.filter.field])
    }
}

/// The primary key of a row as a set key.
fn row_id(t: &TableDef, row: &[Value]) -> String {
    format!("{:?}", t.primary_key(row))
}

/// Marks a result that differs from the one of the pinned rule (`QueryRows::differs_from`).
pub(crate) fn assume_outer_join_rule() {
    assume(Assumption::QueryOuterJoinColumnFilter);
}
