//! Every call under a table's filter group 1 set that no older rule of `group1_use` serves (assumption
//! `group-one-set-every-call`, al-runner issue 12500).
//!
//! The set is a property of the table in the session. A Record or RecordRef call of a variable that does not hold it
//! behaves as if the variable carried the set in its own filter group 1: [`Session::every_call`] hands it over for the one
//! call. The set is never kept on the variable. Keyed access (Get, GetBySystemId, a write by primary key) reads no filter,
//! so the set changes nothing there. A call that sets filters while its variable stands in group 1 changes the set
//! ([`Session::view_changes_set`]). [`Session::rest`] names the one condition of each call that stays refused.
//!
//! The older rules of `group1_use` run first because their calls are pinned: a pass through them is clean, one through this
//! module is flagged. The bump that pins the cells of issue 12500 can delete those lists.
//! Entry points: `every_call` (by `group1_use`), `field_set_by_any` (by `group1_set`), `view_changes_set` (by
//! `with_group1`), `holds_row_outside_set` (by `partial.rs` `load_fields_row`), `group1_set_reads_other_tables` (by
//! `records/delete_all_flow.rs`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::LibraryValue;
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

/// The calls beside SetRange and SetFilter that set filters in the group the variable stands in.
fn sets_view(op: Group1Op) -> bool {
    matches!(
        op,
        Group1Op::Record(RecordOp::SetView | RecordOp::SetRecFilter) | Group1Op::RecordRef("SetView" | "SetRecFilter")
    )
}

/// The source record of a Copy or CopyFilters.
fn copy_source(op: Group1Op, args: &[Value]) -> Option<Rec> {
    match (op, args.first()) {
        (Group1Op::Record(RecordOp::Copy | RecordOp::CopyFilters), Some(Value::Record(r))) => Some(r.clone()),
        (Group1Op::RecordRef("Copy"), Some(Value::Library(_, lib))) => match &*lib.borrow() {
            LibraryValue::RecordRef(r) => Some(r.clone()),
            _ => None,
        },
        _ => None,
    }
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
            sets_view: sets_view(op) && rec.borrow().filter_group == 1,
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
            _ => {}
        }
        if let Some(why) = self.unmeasured_call(rec, e, op, args) {
            return Some(why.to_string());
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
        if copy_source(op, args).is_some_and(|s| !group1_signature(&s.borrow()).is_empty()) {
            return Some("the source of the copy holds filters in filter group 1 of its own".to_string());
        }
        let group = rec.borrow().filter_group;
        let filtered = |field: &Value| matches!(field, Value::Integer(p) if e.filters.iter().any(|f| usize::try_from(*p) == Ok(f.field)));
        if matches!(op, Group1Op::Record(RecordOp::CopyFilter)) && group == 1 && args.first().is_some_and(filtered) {
            return Some("CopyFilter in filter group 1 of a field the filter is on".to_string());
        }
        // What it copies would be a filter of the target table's set, which no cell measured.
        let into_group1 = |target: &Value| matches!(target, Value::Record(t) if t.borrow().filter_group == 1);
        if matches!(op, Group1Op::Record(RecordOp::CopyFilter)) && args.get(1).is_some_and(into_group1) {
            return Some("CopyFilter into a record that stands in filter group 1".to_string());
        }
        None
    }

    /// The calls no cell has, each with its condition.
    fn unmeasured_call(&self, rec: &Rec, e: &Entry, op: Group1Op, args: &[Value]) -> Option<&'static str> {
        // The cell's source holds a filter in group 0 (cell TransferFields: `O.SetRange(Id, 2, 4)`).
        let filtered_source =
            || matches!(args.first(), Some(Value::Record(s)) if s.borrow().filters.iter().any(|f| f.group != 0));
        match op {
            Group1Op::Record(RecordOp::Consistent) | Group1Op::RecordRef("Consistent") => Some("Consistent"),
            Group1Op::Record(RecordOp::DeleteLink) | Group1Op::RecordRef("DeleteLink") => Some("DeleteLink"),
            Group1Op::Record(RecordOp::CopyLinks) | Group1Op::RecordRef("CopyLinks") => Some("CopyLinks"),
            Group1Op::Record(RecordOp::TransferFields) if filtered_source() => {
                Some("TransferFields from a record that holds filters in a group other than 0")
            }
            Group1Op::Record(RecordOp::Next) | Group1Op::RecordRef("Next") if Self::reads_on_from_before(rec, e) => {
                Some("Next from a row the variable did not read under the filter")
            }
            Group1Op::Record(RecordOp::LoadFields) | Group1Op::RecordRef("LoadFields")
                if Self::row_out_of_own_filters(rec) =>
            {
                Some("LoadFields of a row outside the filters by a temporary record or one with filters of its own")
            }
            // The calls of cells T_RRNone and T_GetTable.
            Group1Op::RecordRef("GetTable" | "GetFilters" | "Count" | "FindSet" | "Next" | "Field") => None,
            Group1Op::RecordRef(_) if rec.borrow().temporary => Some("the RecordRef is temporary"),
            _ => None,
        }
    }

    /// A Next of `rec` would step on from a row it got before the set `e` was made, or from another variable. A database
    /// record that holds no row reads as after no read (cell NextNoFind).
    fn reads_on_from_before(rec: &Rec, e: &Entry) -> bool {
        let r = rec.borrow();
        (r.temporary || r.position.is_some() || r.row_id.is_some()) && !e.read_a_row(rec)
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

    /// After a call that sets filters on `rec` in group 1: each field it filtered replaces that field's filter in the set of
    /// `table`, for every variable; the other fields' filters stay. A call that left no filter changes nothing.
    pub(super) fn view_changes_set(&mut self, rec: &Rec, table: u32) -> Result<(), Signal> {
        let own = group1_signature(&rec.borrow());
        let held = self.global_group1.filters.by_table.get(&table);
        if own.is_empty() || held.is_none_or(|e| e.signature == own) {
            return Ok(());
        }
        self.note_group1(table, rec, true, Group1Set::View)?;
        self.group1_changed_in_export(table, RecordOp::SetView)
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
