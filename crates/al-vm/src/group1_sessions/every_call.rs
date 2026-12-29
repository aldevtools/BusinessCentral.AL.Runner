//! Every call under a table's filter group 1 set that no older rule of `group1_use` serves (assumption
//! `group-one-set-every-call`, al-runner issue 12500).
//!
//! The set is a property of the table in the session. A Record or RecordRef call of a variable that does not hold it
//! behaves as if the variable carried the set in its own filter group 1: [`Session::every_call`] hands it over for the one
//! call. The set is never kept on the variable. Keyed access (Get, GetBySystemId, a write by primary key) reads no filter,
//! so the set changes nothing there. A call that sets a filter of a variable that stands in group 1 writes the set,
//! whichever variable it is ([`Session::group1_write`]). [`Session::rest`] names the one condition of each call that stays
//! refused.
//!
//! The older rules of `group1_use` run first because their calls are pinned: a pass through them is clean, one through this
//! module is flagged. The bump that pins the cells of issue 12500 can delete those lists.
//! Entry points: `every_call` (by `group1_use`), `field_set_by_any` (by `group1_set`), `group1_write` (by the two callers of
//! `with_group1`), `group1_written` (by `with_group1`), `holds_row_outside_set` (by `partial.rs` `load_fields_row`), `group1_set_reads_other_tables` (by
//! `records/delete_all_flow.rs`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_ir::CalcMethod;

/// The calls that hand the variable to another one or to another table, or run code on it without reading its view: they
/// run on the variable as it is, and what they fill reads the set by itself.
fn reads_no_set(op: Group1Op) -> bool {
    use RecordOp::*;
    match op {
        Group1Op::Record(m) => matches!(m, Validate | TestField | FieldError | TransferFields | Init),
        Group1Op::RecordRef(m) => matches!(m, "Open" | "GetTable" | "SetTable" | "Duplicate" | "Copy" | "Init"),
        Group1Op::Page | Group1Op::RowRead | Group1Op::OwnRead => false,
    }
}

/// A call beside SetRange and SetFilter that sets a filter in filter group 1, noted before it runs
/// ([`Session::group1_write`]).
pub(crate) struct Group1Write {
    /// The variable whose filters the call sets, on table `table`; it stands in group 1.
    target: Rec,
    table: u32,
    method: RecordOp,
    set: Group1Set,
    /// `target` is a Record variable of AL code.
    by_record: bool,
    /// `target` holds the set, or its table has none.
    holds: bool,
}

impl Session {
    /// The call `op` of a variable that does not hold the set `e` of its table, with the set on the variable for the call.
    pub(super) fn every_call(
        &self,
        rec: &Rec,
        (table, e): (u32, &Entry),
        op: Group1Op,
        args: &[Value],
        step: LoopStep,
    ) -> Result<Group1Use, Signal> {
        if let Some(condition) = self.rest(rec, e, op, args) {
            return unsupported(format!(
                "{} on a record of a table with a filter in filter group 1 (the global group) that another record set: \
                 {condition} (not pinned)",
                op.name()
            ));
        }
        self.serve_refused_call(op)?;
        assume(Assumption::GroupOneSetEveryCall);
        if reads_no_set(op) {
            drop_old_group1(rec);
            return Ok(Group1Use::Own);
        }
        Ok(Group1Use::Shared {
            table,
            filters: e.filters.clone(),
            step,
            asks: Self::write_trigger(op),
        })
    }

    /// The one condition that keeps `op` refused; `None`: it is served.
    fn rest(&self, rec: &Rec, e: &Entry, op: Group1Op, args: &[Value]) -> Option<String> {
        match op {
            Group1Op::Page | Group1Op::RowRead | Group1Op::OwnRead => {
                return Some("the runtime reads the rows itself, not a call of AL code".to_string());
            }
            Group1Op::Record(RecordOp::Truncate) | Group1Op::RecordRef("Truncate") => {
                return Some("Truncate under such a filter".to_string());
            }
            Group1Op::Record(RecordOp::LoadFields) | Group1Op::RecordRef("LoadFields")
                if Self::row_out_of_own_filters(rec) =>
            {
                return Some(
                    "LoadFields of a row outside the filters by a temporary record or one with filters of its own"
                        .to_string(),
                );
            }
            _ => {}
        }
        if e.temporary_not_at_clears.is_some() {
            return Some("the filter is the '<>@' a temporary record set".to_string());
        }
        if let Some(why) = e
            .filters
            .iter()
            .find_map(|f| self.set_field_rest(rec, f.field, Some(&f.expr)))
        {
            return Some(why);
        }
        if self.database_trigger_on(rec, op) {
            return Some("the write raises a global database trigger".to_string());
        }
        let group = rec.borrow().filter_group;
        let filtered = |field: &Value| matches!(field, Value::Integer(p) if e.filters.iter().any(|f| usize::try_from(*p) == Ok(f.field)));
        if matches!(op, Group1Op::Record(RecordOp::CopyFilter)) && group == 1 && args.first().is_some_and(filtered) {
            return Some("CopyFilter in filter group 1 of a field the filter is on".to_string());
        }
        None
    }

    /// `rec` holds no row that passes its filters, and it is not the measured record: a database record with no filter of
    /// its own ([`Self::holds_row_outside_set`]).
    fn row_out_of_own_filters(rec: &Rec) -> bool {
        let r = rec.borrow();
        let own = r.filters.iter().any(|f| f.group != 1);
        r.position.is_none() && (r.temporary || r.row_id.is_some() && own)
    }

    /// The call that runs has the set of its table on `rec` ([`Session::with_group1`]), which does not hold it.
    pub(crate) fn carries_group1_set(&self, rec: &Rec) -> bool {
        self.global_group1.sharing && {
            let r = rec.borrow();
            let entry = self.global_group1.filters.by_table.get(&r.table);
            entry.is_some_and(|e| !e.signature.is_empty() && e.signature == group1_signature(&r))
        }
    }

    /// `rec` carries the set and holds a row a Get read outside it: a fetched row for `LoadFields` (cell LoadFieldsCall
    /// under the lookup and the exist set).
    pub(crate) fn holds_row_outside_set(&self, rec: &Rec) -> bool {
        rec.borrow().row_id.is_some() && self.carries_group1_set(rec)
    }

    /// `rec` holds the set of its table and `f` is the set's filter on a Lookup FlowField: a by-value copy of `rec` keeps it
    /// like one on a stored field (cells C8* under the lookup set; no cell hands over the holder of another FlowField set).
    pub(crate) fn holds_lookup_filter(&self, rec: &Rec, f: &FieldFilter) -> bool {
        let r = rec.borrow();
        let schema = self.engine.program.objects[r.table as usize].table.as_ref();
        let calc = schema
            .and_then(|s| s.fields.get(f.field))
            .and_then(|d| d.calc.as_ref());
        let entry = self.global_group1.filters.by_table.get(&r.table);
        f.group == 1
            && calc.is_some_and(|c| c.method == CalcMethod::Lookup)
            && entry.is_some_and(|e| e.temporary_not_at_clears.is_none() && e.signature == group1_signature(&r))
            && self.set_field_rest(rec, f.field, Some(&f.expr)).is_none()
    }

    /// Why a set with a filter on field `field` is not served: `None` for a stored field or a FlowFilter of a form the
    /// other rules of the set serve, and for a Lookup or Exist FlowField of one of those types.
    fn set_field_rest(&self, rec: &Rec, field: usize, expr: Option<&FilterExpr>) -> Option<String> {
        if self.filter_field_measured(rec, field) || expr.is_some_and(|x| self.value_filter_measured(rec, field, x)) {
            return None;
        }
        let t = self.table(rec).ok()?;
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        let def = t.fields.get(field)?;
        let method = schema
            .and_then(|s| s.fields.get(field))
            .and_then(|f| f.calc.as_ref())
            .map(|c| c.method);
        let typed = matches!(
            def.ty,
            RtType::Integer | RtType::Option(_) | RtType::Date | RtType::Boolean | RtType::Enum(_) | RtType::Code(_)
        );
        match method {
            Some(CalcMethod::Lookup | CalcMethod::Exist) if typed => None,
            Some(CalcMethod::Lookup | CalcMethod::Exist) => Some(format!(
                "the filter is on the FlowField '{}' of a type no test filters",
                def.name
            )),
            Some(_) => Some(format!(
                "the filter is on the FlowField '{}', whose method is neither Lookup nor Exist",
                def.name
            )),
            None => Some(format!(
                "the filter is on the field '{}', of a type or in a key no test filters",
                def.name
            )),
        }
    }

    /// The field a SetRange or SetFilter in group 1 changes in the set `entry` where [`Self::field_set_measured`] has no
    /// cell: a FlowField in the set, or as the field that is set.
    pub(super) fn field_set_by_any(
        &self,
        rec: &Rec,
        method: RecordOp,
        args: &[Value],
        entry: Option<&Entry>,
    ) -> Option<usize> {
        let e = entry?;
        let Some(Value::Integer(p)) = args.first() else {
            return None;
        };
        let field = usize::try_from(*p).ok()?;
        let take_back = method == RecordOp::SetRange && args.len() == 1;
        let served = self.global_group1.worker_parked.is_none()
            && e.temporary_not_at_clears.is_none()
            && (e.filters.iter()).all(|f| self.set_field_rest(rec, f.field, Some(&f.expr)).is_none())
            && (take_back || self.set_field_rest(rec, field, None).is_none());
        served.then(|| {
            assume(Assumption::GroupOneSetEveryCall);
            field
        })
    }

    /// What the call `op` of `rec` writes to filter group 1; `None`: nothing, or it is a SetRange or SetFilter
    /// ([`Session::set_global_group_filter`]). SetView and SetRecFilter write the fields they filter, CopyFilter writes the
    /// one field of its target (cells C5* and C6*: by the holder, by another variable and with no set yet).
    pub(crate) fn group1_write(&self, rec: &Rec, op: Group1Op, args: &[Value]) -> Option<Group1Write> {
        use RecordOp::{CopyFilter, SetRecFilter, SetView};
        let (target, method, set, by_record) = match (op, args) {
            (Group1Op::Record(CopyFilter), [_, Value::Record(target), Value::Integer(to)]) => {
                (target, CopyFilter, Group1Set::Field(usize::try_from(*to).ok()?), true)
            }
            (Group1Op::Record(m @ (SetView | SetRecFilter)), _) => {
                (rec, m, Group1Set::View, self.is_al_record_call(m, rec))
            }
            (Group1Op::RecordRef("SetView"), _) => (rec, SetView, Group1Set::View, false),
            (Group1Op::RecordRef("SetRecFilter"), _) => (rec, SetRecFilter, Group1Set::View, false),
            _ => return None,
        };
        let r = target.borrow();
        if r.filter_group != 1 {
            return None;
        }
        let entry = self.global_group1.filters.by_table.get(&r.table);
        let holds = entry.is_none_or(|e| e.signature.is_empty() || e.signature == group1_signature(&r));
        Some(Group1Write {
            target: target.clone(),
            table: r.table,
            method,
            set,
            by_record,
            holds,
        })
    }

    /// The call of `w` ran: what it left in group 1 of its variable goes into the set of the table, for every variable. A
    /// variable that held the set holds the new one. A SetView that left no filter changes nothing.
    pub(super) fn group1_written(&mut self, w: Group1Write) -> Result<(), Signal> {
        let left = group1_signature(&w.target.borrow());
        let mut changed = false;
        if !(left.is_empty() && matches!(w.set, Group1Set::View)) {
            self.global_group1.note_worker_session(w.table);
            self.global_group1.note_worker_filter(w.table);
            changed = self.write_group1((w.table, &w.target), w.method, (w.by_record, !w.holds), w.set)?;
        }
        let entry = self.global_group1.filters.by_table.get(&w.table).filter(|_| w.holds);
        let mut r = w.target.borrow_mut();
        r.filters.retain(|f| f.group != 1);
        r.filters.extend(entry.iter().flat_map(|e| e.filters.iter().cloned()));
        if changed || group1_signature(&r) != left {
            assume(Assumption::GroupOneSetEveryCall);
        }
        Ok(())
    }

    /// A `DeleteAll(true)` of `rec` on table `t`, which has no OnDelete trigger, runs as `DeleteAll()` (cell DeleteAll under
    /// the lookup and the exist set, database and temporary): `rec` carries the set, and every FlowField it filters reads
    /// another table, so no delete changes which rows the later ones find.
    pub(crate) fn group1_set_reads_other_tables(&self, t: &TableDef, rec: &Rec) -> bool {
        let table = t.object as usize;
        let schema = self.engine.program.objects[table].table.as_ref();
        let reads_itself = |f: &FieldFilter| {
            let calc = schema.and_then(|s| s.fields.get(f.field)).and_then(|d| d.calc.as_ref());
            calc.is_some_and(|c| c.table == table)
        };
        let served = self.carries_group1_set(rec) && !rec.borrow().filters.iter().any(reads_itself);
        if served {
            assume(Assumption::GroupOneSetEveryCall);
        }
        served
    }
}
