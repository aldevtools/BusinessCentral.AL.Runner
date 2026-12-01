//! The tables whose row version a FlowField or a CalcSums can aggregate (`Session::row_version_aggregated`).
//!
//! A send gives a row of such a table the value `row_version_send.rs` notes, and a Record field read shows it, but a FlowField
//! or CalcSums over the row version reads the stored value (no cell measures what they show after a send, issue 9859; the
//! sum, max and lookup of the two reads would differ). Main answered both with the stored value, so a table with such a reader
//! keeps main's numbering: a send that would note a value of it gives the open transaction main's numbering first
//! (`take_main_numbering`), and a moved Modify of it notes no value (`note_moved_bump`). Found once per engine, from the first send that notes a value, from the lowered program:
//! the FlowFields of the heads whose source field or condition is a row version, and the `CalcSums` calls of every routine;
//! a call whose table or field list the scan cannot decide (a field list that is not a field of the call, a RecordRef or a
//! FieldRef) counts for every table.

use super::*;
use al_builtins::value::RtType;
use al_ir::{Arg, Const, Expr, Place, Routine};
use std::collections::BTreeSet;

/// The tables (object indexes) whose row version some FlowField or CalcSums aggregates; `all`: a call the scan could not
/// decide.
#[derive(Default)]
struct Aggregated {
    all: bool,
    tables: BTreeSet<usize>,
}

impl Session {
    /// Whether a FlowField or a CalcSums of the program can aggregate the row version of table object `table`.
    pub(super) fn row_version_aggregated(&self, table: u32) -> bool {
        let found = self.engine.derived(|| self.scan_aggregated());
        found.all || found.tables.contains(&(table as usize))
    }

    fn scan_aggregated(&self) -> Aggregated {
        let engine = &self.engine;
        let mut found = Aggregated::default();
        for t in engine.program.objects.heads().iter().filter_map(|h| h.table.as_ref()) {
            for c in t.fields.iter().filter_map(|f| f.calc.as_ref()) {
                let source = engine.tables.get(c.table).and_then(|t| t.as_deref());
                let fields = c.field.into_iter().chain(c.conds.iter().map(|w| w.field));
                if source.is_some_and(|s| fields.into_iter().any(|p| self.shows_row_version(s, p))) {
                    found.tables.insert(c.table);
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

    /// Notes the call `name` of a record of table `table` (none: the scan cannot say) with `args` when it is a CalcSums.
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
                    found.tables.insert(t);
                }
            }
            (Some("Record.CalcSums" | "FieldRef.CalcSum"), _) => found.all = true,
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
