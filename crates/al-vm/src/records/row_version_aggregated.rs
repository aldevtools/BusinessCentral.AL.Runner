//! The tables whose row version a FlowField or a CalcSums can aggregate (`Session::row_version_aggregated`).
//!
//! A send gives a row of such a table the value `row_version_send.rs` notes, and a Record field read shows it, but a FlowField
//! or CalcSums over the row version reads the stored value (no cell measures what they show after a send, issue 9859; the
//! sum, max and lookup of the two reads would differ). Main answered both with the stored value, so a table with such a reader
//! keeps main's numbering: a send that would note a value of it gives the open transaction main's numbering first
//! (`take_main_numbering`), and a moved Modify of it notes no value (`note_moved_bump`). Found once per engine, from the first send that notes a value, from the lowered program:
//! the FlowFields of the heads whose source field or condition is a row version, and the `Record.CalcSums` calls of every
//! routine whose table the scan decides (a field list that is not a field of the call counts for that table).
//! A call whose table the scan cannot decide (a `FieldRef.CalcSum`, a CalcSums of a record whose declared type does not say
//! its table) is checked when it runs (`calc_sums_reads_moved`): on a table that keeps no main's numbering, when it sums or
//! filters the row version while the table holds an unsent row or a row the open transaction moved, it takes main's numbering
//! first; a sum of the row version over a row an earlier transaction moved is refused. So one such call in the program (NP
//! Retail's RPDataJoinBufferMgt.Codeunit.al:179) does not take every table's sends.

use super::*;
use al_builtins::value::RtType;
use al_data::AccessContext;
use al_ir::{Arg, Const, Expr, Place, Routine};
use std::collections::BTreeSet;

/// The tables (object indexes) whose row version some FlowField or decided CalcSums aggregates.
type Aggregated = BTreeSet<usize>;

impl Session {
    /// Whether a FlowField or a CalcSums of the program can aggregate the row version of table object `table`.
    pub(super) fn row_version_aggregated(&self, table: u32) -> bool {
        let found = self.engine.derived(|| self.scan_aggregated());
        found.contains(&(table as usize))
    }

    /// A CalcSums or `FieldRef.CalcSum` of fields `positions` of the record `r` of table `t`, read through `cx` (`calc_sums`, the
    /// one owner both reach), on a table that keeps no main's numbering (`row_version_aggregated`), that sums or filters its row
    /// version. What BC's SQL aggregate shows after a send is not measured (issue 9859), so the call sees main's stored values:
    /// when the open transaction holds an unsent row of `t` or noted a value of one of its rows, it takes main's numbering
    /// first, as a CalcSums that is the first send does (`read_send`), and is refused when that numbering is refused. A sum of
    /// the row version over a row of `t` that an earlier transaction's send gave another value than its stored one cannot go
    /// back: refused (main sums the stored value it refuses to show, `kept_read`). A filter alone compares the shown values.
    pub(crate) fn calc_sums_reads_moved(
        &mut self,
        cx: &AccessContext,
        t: &TableDef,
        r: &RecordState,
        positions: &[usize],
    ) -> Result<(), Signal> {
        let reads = positions
            .iter()
            .copied()
            .chain(r.filters.iter().map(|f| f.field))
            .any(|p| self.shows_row_version(t, p));
        if r.temporary || !reads || self.row_version_aggregated(t.object) {
            return Ok(());
        }
        let commits = self.commits;
        let unsent = self
            .tx
            .open
            .row_versions
            .pending_inserts
            .iter()
            .any(|p| p.table == t.object && !p.rows.is_empty());
        let open_moved = self.moved_rows(t.object).any(|x| x.commits == commits);
        if (unsent || open_moved) && !self.take_main_numbering() {
            return unsupported(format!(
                "a CalcSums or FieldRef.CalcSum that sums or filters SystemRowVersion of {}, after a read showed a row version a send gave that main refused to show: main's numbering would show that row another value",
                t.name
            ));
        }
        // A filter on the row version compares the shown values (`observed_filters`, through `split_filters`), as a find's does;
        // only a sum of the row version itself reads the stored value main refuses to show of a moved row (`kept_read`).
        if !positions.iter().any(|&p| self.shows_row_version(t, p)) {
            return Ok(());
        }
        let Some(version) = crate::hostvalues::position_of(t, crate::hostvalues::SYSTEM_ROW_VERSION) else {
            return Ok(());
        };
        let moved: BTreeSet<i64> = self.moved_rows(t.object).map(|x| x.provisional).collect();
        if !moved.is_empty()
            && self
                .all_rows(cx, t)?
                .iter()
                .any(|row| matches!(row.get(version), Some(Value::BigInteger(v)) if moved.contains(v)))
        {
            return unsupported(format!(
                "a CalcSums or FieldRef.CalcSum that sums SystemRowVersion of {} while it holds a row an earlier transaction's send gave another row version than the stored one: what BC's sum shows then is not measured (issue 9859)",
                t.name
            ));
        }
        Ok(())
    }

    fn scan_aggregated(&self) -> Aggregated {
        let engine = &self.engine;
        let mut found = Aggregated::new();
        for t in engine.program.objects.heads().iter().filter_map(|h| h.table.as_ref()) {
            for c in t.fields.iter().filter_map(|f| f.calc.as_ref()) {
                let source = engine.tables.get(c.table).and_then(|t| t.as_deref());
                let fields = c.field.into_iter().chain(c.conds.iter().map(|w| w.field));
                if source.is_some_and(|s| fields.into_iter().any(|p| self.shows_row_version(s, p))) {
                    found.insert(c.table);
                }
            }
        }
        for (o, object) in engine.program.objects.iter().enumerate() {
            for r in &object.routines {
                r.body.read(|stmts| {
                    al_ir::types::for_each_expr_post(stmts, &mut |e| {
                        if let Expr::Builtin { id, receiver, args, .. } = e {
                            let table = receiver.as_deref().and_then(|a| match a {
                                Arg::Ref(p) | Arg::Value(Expr::Load(p)) => record_table(engine, o, r, p),
                                Arg::Value(_) => None,
                            });
                            self.note_calc_sums(id.name(), table, args, &mut found);
                        }
                    });
                });
            }
        }
        found
    }

    /// Notes the call `name` of a record of table `table` (none: the scan cannot say; checked at run time,
    /// `calc_sums_reads_moved`) with `args` when it is a CalcSums.
    fn note_calc_sums(&self, name: &str, table: Option<usize>, args: &[Arg], found: &mut Aggregated) {
        match (name.split('#').next(), table) {
            (Some("Record.CalcSums"), Some(t)) => {
                let reads = |a: &Arg| match (a, self.engine.tables.get(t).and_then(|t| t.as_deref())) {
                    (Arg::Value(Expr::Const(Const::FieldPos(p))), Some(def)) => {
                        self.shows_row_version(def, *p as usize)
                    }
                    _ => true,
                };
                if args.iter().any(reads) {
                    found.insert(t);
                }
            }
            _ => {}
        }
    }
}

/// The table (object index) of the record `p` of routine `r` of object `o` holds, when its declared type says it.
fn record_table(engine: &crate::Engine, o: usize, r: &Routine, p: &Place) -> Option<usize> {
    match place_type(engine, o, r, p)? {
        RtType::Record(t, _) => Some(t as usize),
        _ => None,
    }
}

fn place_type(engine: &crate::Engine, o: usize, r: &Routine, p: &Place) -> Option<RtType> {
    match p {
        Place::Local(i) => r.locals.get(*i).map(|s| s.ty.clone()),
        Place::Global(g) => engine.program.objects.get(o)?.globals.get(*g).map(|s| s.ty.clone()),
        Place::Index(base, _) => match place_type(engine, o, r, base)? {
            RtType::Array(_, elem) => Some(*elem),
            _ => None,
        },
        _ => None,
    }
}
