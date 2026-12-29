//! The joins of a query and the filters on the joined rows. Entry points: `Session::joined_rows`, `Session::query_rows_read`.
//!
//! The rule (corpus PR 3045, assumption `query-outer-join-column-filter`): every join runs first, in declaration order. Then
//! one pass filters the finished rows (`Session::row_stays`). Grouping, the filters on totals, the order and the row limit
//! follow (`queries.rs`). `JoinRule::Pinned` is the rule the pinned corpus covers alone. It stays until the probe is pinned:
//! a result is marked only where the two rules differ, and a shape or a type the probe does not measure keeps its answer.

use std::collections::HashSet;
use std::sync::Arc;

use crate::Session;
use crate::queries::{JoinedRow, Plan};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr, all_match_on};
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
    /// `QueryState::cleared`: `JoinRule::Measured` reads these columns without their static ColumnFilter.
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
}

/// The rows of a query, and the first of them that differs from the result of `JoinRule::Pinned`.
pub(crate) struct QueryRows {
    pub(crate) rows: Vec<QueryRow>,
    pub(crate) differs_from: Option<usize>,
}

#[derive(Clone, Copy, PartialEq, Default)]
pub(crate) enum JoinRule {
    /// The rule of the file header.
    #[default]
    Measured,
    /// A static ColumnFilter on the child of an outer join makes it an inner join (`ir::QueryItem::left_outer`), every filter
    /// judges a missing row with the defaults, and nothing links to a missing row.
    Pinned,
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
}

/// Whether the probe measures a filter on a field of type `ty` against a missing row: a DataItemTableFilter on Code, a
/// ColumnFilter or run-time filter on these six types.
pub(crate) fn missing_row_measured(ty: &RtType, table: bool) -> bool {
    match ty {
        RtType::Code(_) => true,
        RtType::Text(_) | RtType::Integer | RtType::Boolean | RtType::Option(_) | RtType::Enum(_) => !table,
        _ => false,
    }
}

/// Refuses the joins `JoinRule::Pinned` does not cover.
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
#[derive(Default)]
struct JoinRun {
    out: Vec<JoinedRow>,
    /// Per dataitem, the rows some row above links to, by primary key. Only for right and full outer joins.
    linked: Vec<HashSet<String>>,
    /// `JoinRule::Pinned` may give another result.
    diverged: bool,
}

/// The link of a dataitem to the rows chosen above it.
struct Link {
    filters: Vec<FieldFilter>,
    /// It reads a missing row, or is below one.
    from_missing: bool,
    /// The probe measures it: an Integer field of a missing dataitem below the first, or a cross join.
    measured: bool,
}

impl Session {
    /// The rows of query `def` read from the store, by the measured rule.
    pub(crate) fn query_rows_read(&mut self, def: &ir::Query, settings: &RowSettings) -> Result<QueryRows, Signal> {
        let (rows, diverged) = self.rows_by_rule(def, settings, JoinRule::Measured)?;
        let differs_from = if diverged {
            self.first_difference(def, settings, &rows)
        } else {
            None
        };
        Ok(QueryRows { rows, differs_from })
    }

    /// The first row within the row limit where `rows` and the result of `JoinRule::Pinned` differ.
    fn first_difference(&mut self, def: &ir::Query, settings: &RowSettings, rows: &[QueryRow]) -> Option<usize> {
        let Ok((pinned, _)) = self.rows_by_rule(def, settings, JoinRule::Pinned) else {
            return Some(0);
        };
        let limit = if settings.top > 0 { settings.top } else { usize::MAX };
        let shown = |rows: &[QueryRow]| rows.len().min(limit);
        let (ours, theirs) = (shown(rows), shown(&pinned));
        let same = |(a, b): (&QueryRow, &QueryRow)| format!("{:?}", a.columns) == format!("{:?}", b.columns);
        (rows[..ours].iter().zip(&pinned[..theirs]))
            .position(|pair| !same(pair))
            .or((ours != theirs).then_some(ours.min(theirs)))
    }

    /// Settles the joins of `plan`, whose filters are complete: which rule applies, and which inner joins are outer joins under
    /// it. A filter over a FlowField is measured by neither the probe nor beside it, so such a query keeps the pinned rule.
    pub(crate) fn settle_joins(&mut self, def: &ir::Query, plan: &mut Plan) -> Result<(), Signal> {
        plan.kept_outer = vec![false; def.items.len()];
        if !plan.post.is_empty() {
            plan.rule = JoinRule::Pinned;
        }
        if plan.rule == JoinRule::Pinned {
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
            let mut stays_outer = true;
            for f in plan.row_filters.iter().filter(|f| f.item == i) {
                // Without a right or full outer join, a missing row the filter drops cannot change anything: the join stays
                // inner and the scan keeps the filter.
                stays_outer &= f.measured && (has_right || self.default_passes(item.table, f)?);
            }
            plan.kept_outer[i] = stays_outer;
        }
        Ok(())
    }

    /// The joined rows that pass the filters, one row of each dataitem's table, and whether `JoinRule::Pinned` may give another
    /// result.
    pub(crate) fn joined_rows(&mut self, def: &ir::Query, plan: &Plan) -> Result<(Vec<JoinedRow>, bool), Signal> {
        let mut run = JoinRun {
            linked: vec![HashSet::new(); def.items.len()],
            diverged: plan.beyond_pinned,
            ..JoinRun::default()
        };
        self.join_from(def, plan, 0, &mut Vec::new(), &mut run)?;
        // The rows a right or full outer join adds: those no row above links to, with the dataitems above missing
        // (corpus:"LT P71 Join None"/Join_Right_NoFilter, Join_Full_NoFilter; corpus:"LT P71 Shape Loc From Item":
        // Shape_Full_ZoneN, with the dataitem below an inner join). They go through the joins below like any other row, so the
        // levels run in declaration order.
        for level in (0..def.items.len()).filter(|&i| def.items[i].right_outer) {
            let t: Arc<TableDef> = self.engine.tables[def.items[level].table].clone().expect("table");
            for row in self.scanned(plan, level, &t, &plan.scan[level])? {
                if run.linked[level].contains(&row_id(&t, &row)) {
                    continue;
                }
                let mut chosen = vec![NO_MATCH; level];
                chosen.push(row);
                self.join_from(def, plan, level + 1, &mut chosen, &mut run)?;
            }
        }
        Ok((run.out, run.diverged))
    }

    /// Joins the dataitems from `level` on to the rows in `chosen`.
    fn join_from(
        &mut self,
        def: &ir::Query,
        plan: &Plan,
        level: usize,
        chosen: &mut JoinedRow,
        run: &mut JoinRun,
    ) -> Result<(), Signal> {
        let Some(item) = def.items.get(level) else {
            if self.row_stays(def, plan, chosen, run)? {
                run.out.push(chosen.clone());
            }
            return Ok(());
        };
        let t: Arc<TableDef> = self.engine.tables[item.table].clone().expect("table");
        let link = self.link(def, level, &t, chosen)?;
        let mut rows = Vec::new();
        let links_missing = plan.rule == JoinRule::Measured && (link.measured || plan.beyond_pinned);
        if !link.from_missing || links_missing {
            let mut filters = plan.scan[level].clone();
            filters.extend(link.filters.iter().cloned());
            rows = self.scanned(plan, level, &t, &filters)?;
        }
        if link.from_missing && !rows.is_empty() {
            if !link.measured {
                return unsupported(
                    "a link that reads a dataitem without a row, where a row holds the default value (not measured)",
                );
            }
            run.diverged = true;
        }
        if item.right_outer {
            run.linked[level].extend(rows.iter().map(|r| row_id(&t, r)));
        }
        if rows.is_empty() && item.parent.is_some() {
            // corpus:"QJ Query Join Tests"/LeftOuterJoin_KeepsUnmatchedParent_WithDefaultChildColumns: the unmatched parent is
            // kept, the child's columns hold their defaults (`NO_MATCH` stands for the row).
            if item.left_outer {
                rows.push(NO_MATCH);
            } else if plan.kept_outer[level] && !self.child_failed_the_scan(plan, level, &t, &link)? {
                run.diverged = true;
                rows.push(NO_MATCH);
            }
        }
        for row in rows {
            chosen.push(row);
            self.join_from(def, plan, level + 1, chosen, run)?;
            chosen.pop();
        }
        Ok(())
    }

    /// The link of the dataitem at `level` as filters on its table `t`. It may read the parent's row or an item further out
    /// (corpus branch al-runtime-rs-staging, the file header of corpus:"PX Query Probe"), and every equality holds
    /// (corpus:"QDTF Multi Link Tests"). Parts of one DataItemLink may name different dataitems
    /// (corpus:"LT P100 Mixed Link"/P100_Inner, P100_GrandOnly, P100_InnerColumnFilterOnA, P100_InnerColumnFilterOnC).
    /// A field of a missing row reads as its type's default.
    fn link(&mut self, def: &ir::Query, level: usize, t: &TableDef, chosen: &JoinedRow) -> Result<Link, Signal> {
        let item = &def.items[level];
        let mut link = Link {
            filters: Vec::new(),
            from_missing: false,
            measured: !item.link.is_empty() || !(item.left_outer || item.inner_by_column_filter),
        };
        let Some(parent) = item.parent else {
            return Ok(link);
        };
        link.from_missing = chosen[parent].is_empty() || item.link_items.iter().any(|&a| chosen[a].is_empty());
        for (k, (own, theirs)) in item.link.iter().enumerate() {
            let linked = item.link_items.get(k).copied().unwrap_or(parent);
            let own_ty = &t.fields[*own].ty;
            let value = match chosen[linked].get(*theirs) {
                Some(v) => v.clone(),
                None => {
                    let source = self.engine.tables[def.items[linked].table].clone().expect("table");
                    let ty = &source.fields[*theirs].ty;
                    link.measured &= linked != 0 && matches!((own_ty, ty), (RtType::Integer, RtType::Integer));
                    self.default_value(ty)
                }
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
        if plan.scan[level].is_empty() || (link.from_missing && !link.measured) {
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
    /// passes a DataItemTableFilter or a filter on the first dataitem; any other filter judges it with the type's default.
    fn row_stays(
        &mut self,
        def: &ir::Query,
        plan: &Plan,
        joined: &JoinedRow,
        run: &mut JoinRun,
    ) -> Result<bool, Signal> {
        for f in &plan.row_filters {
            let row = &joined[f.item];
            if row.is_empty() {
                let never = plan.rule == JoinRule::Measured && f.measured && (f.table || f.item == 0);
                if never {
                    run.diverged = true;
                    return Ok(false);
                }
                if !self.default_passes(def.items[f.item].table, f)? {
                    return Ok(false);
                }
            } else if !f.at_scan {
                if let Some(why) = row[f.filter.field].unknown() {
                    return unsupported(why.to_string());
                }
                if !f.filter.expr.matches(&row[f.filter.field])? {
                    return Ok(false);
                }
            }
        }
        Ok(true)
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

/// Marks a result that differs from the pinned rule's (`QueryRows::differs_from`).
pub(crate) fn assume_outer_join_rule() {
    assume(Assumption::QueryOuterJoinColumnFilter);
}
