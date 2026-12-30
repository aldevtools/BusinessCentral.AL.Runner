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
use al_data::Store;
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

/// The calls that find or write their row by key: they never look at the set (one codeunit runs each over a set on a Code,
/// Text, Guid and two-field key).
fn keyed(op: Group1Op) -> bool {
    use RecordOp::*;
    match op {
        Group1Op::Record(m) => matches!(m, Get | GetBySystemId | Insert | Modify | Delete | Rename | Validate),
        Group1Op::RecordRef(m) => matches!(m, "Get" | "GetBySystemId" | "Insert" | "Modify" | "Delete" | "Rename"),
        Group1Op::Page | Group1Op::RowRead | Group1Op::OwnRead => false,
    }
}

/// The other calls that read no row and give no filter back, so a set of views ([`Session::view_set_use`]) cannot change
/// their answer: the table's definition, the state of the variable, and the filters it sets on itself.
fn no_row_no_filter_read(op: Group1Op) -> bool {
    use RecordOp::*;
    match op {
        Group1Op::Record(m) => {
            is_definition_read(m)
                || matches!(m, Copy | CopyFilters | Clear | Reset | SetRange | SetFilter)
                || matches!(m, SetCurrentKey | CurrentKey | Ascending | SetAscending | GetAscending)
                || matches!(
                    m,
                    SetLoadFields | AddLoadFields | SetAutoCalcFields | LockTable | ReadIsolation
                )
                || matches!(
                    m,
                    IsTemporary | CurrentCompany | ReadPermission | WritePermission | RecordId
                )
        }
        Group1Op::RecordRef(m) => {
            matches!(
                m,
                "Number" | "Name" | "Caption" | "FieldCount" | "KeyCount" | "CurrentKeyIndex"
            ) || matches!(
                m,
                "FieldExist" | "FieldIndex" | "KeyIndex" | "Field" | "Reset" | "Close"
            ) || matches!(m, "IsTemporary" | "ReadPermission" | "SecurityFiltering" | "RecordId")
        }
        Group1Op::Page | Group1Op::RowRead | Group1Op::OwnRead => false,
    }
}

/// The filter forms of the cells on the field types [`Session::set_field_rest`] names by form: one value, a range from one
/// to another, a list of those, and `<>@` where `at_sign` says so. No empty text.
fn form_measured(expr: &FilterExpr, at_sign: bool) -> bool {
    let value = |v: &Value| al_builtins::native::text_of(v).is_none_or(|s| !s.is_empty());
    match expr {
        FilterExpr::Eq(v) | FilterExpr::RangeSame(v) => value(v),
        FilterExpr::Range(Some(a), Some(b)) => value(a) && value(b),
        FilterExpr::Or(parts) => parts.iter().all(|p| form_measured(p, false)),
        FilterExpr::AtSignAlone(true) => at_sign,
        _ => false,
    }
}

/// `expr` filters one value: SetRange with one value and SetRecFilter write a range with two equal ends.
fn one_value(expr: &FilterExpr) -> bool {
    match expr {
        FilterExpr::Eq(_) | FilterExpr::RangeSame(_) => true,
        FilterExpr::Range(Some(a), Some(b)) => al_builtins::value_codec::same_stored(a, b),
        _ => false,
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
        let raises =
            || (self.database_trigger_on(rec, op)).then(|| "the write raises a global database trigger".to_string());
        if let Some(condition) = self.rest(rec, e, op, args).or_else(raises) {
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

    /// What the call `op` reads where SetView, SetRecFilter or CopyFilter made the set `e` ([`MadeIn::View`]): the set where a
    /// rule serves the call, else the variable's own filters. It refuses nothing, and a call the set cannot change is not
    /// marked. DeleteAll and ModifyAll are always filtered, also where the write raises a global database trigger; on a table
    /// with no row they have nothing to filter and are not marked (every test of one codeunit starts with them).
    pub(super) fn view_set_use(&self, rec: &Rec, (table, e): (u32, &Entry), op: Group1Op, args: &[Value]) -> Group1Use {
        let own = group1_signature(&rec.borrow());
        let writes = matches!(
            op,
            Group1Op::Record(RecordOp::SetView | RecordOp::SetRecFilter)
                | Group1Op::RecordRef("SetView" | "SetRecFilter")
        );
        let blind = keyed(op) || reads_no_set(op) || no_row_no_filter_read(op);
        let every_row = matches!(
            op,
            Group1Op::Record(RecordOp::DeleteAll | RecordOp::ModifyAll) | Group1Op::RecordRef("DeleteAll")
        );
        if own == e.signature || writes || blind || every_row && self.database_table_is_empty(rec) {
            return Group1Use::Own;
        }
        if e.taken_back() {
            assume(Assumption::GroupOneSetEveryCall);
            drop_old_group1(rec);
            return Group1Use::Own;
        }
        if self.rest(rec, e, op, args).is_some() {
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

    /// `rec` is a database record, and its table has no row.
    pub(super) fn database_table_is_empty(&self, rec: &Rec) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let cx = self.cx_for(rec, &t);
        !rec.borrow().temporary && cx.is_ok_and(|cx| self.store.count(&cx, &t, &[]).ok() == Some(0))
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
        // A keyed call reads no filter, whatever the set filters.
        if !keyed(op)
            && let Some(why) = (e.filters.iter()).find_map(|f| self.set_field_rest(rec, f.field, Some(&f.expr)))
        {
            return Some(why);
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

    /// `rec` holds the set of its table and `f` is the set's filter on a FlowField [`Self::set_field_rest`] serves: a
    /// by-value copy of `rec` keeps it like one on a stored field (cells C8* under the lookup set, W_* `val` under the Sum,
    /// Count and Exist sets).
    pub(crate) fn holds_flow_filter(&self, rec: &Rec, f: &FieldFilter) -> bool {
        let r = rec.borrow();
        let schema = self.engine.program.objects[r.table as usize].table.as_ref();
        let calc = schema.and_then(|s| s.fields.get(f.field)).and_then(|d| d.calc.as_ref());
        let entry = self.global_group1.filters.by_table.get(&r.table);
        f.group == 1
            && calc.is_some()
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
        let calc = (schema.and_then(|s| s.fields.get(field))).and_then(|f| f.calc.as_ref());
        let typed = matches!(
            def.ty,
            RtType::Integer | RtType::Option(_) | RtType::Date | RtType::Boolean | RtType::Enum(_) | RtType::Code(_)
        );
        let form = |at_sign: bool| expr.is_some_and(|x| form_measured(x, at_sign));
        let name = &def.name;
        let Some(c) = calc else {
            let served = def.stored
                && match def.ty {
                    RtType::Decimal | RtType::Duration => outside_key(&t, field) && form(false),
                    RtType::Text(_) if outside_key(&t, field) => form(true),
                    RtType::Code(_) | RtType::Text(_) | RtType::Guid => expr.is_some_and(one_value) && form(false),
                    _ => false,
                };
            return (!served)
                .then(|| format!("the filter is on the field '{name}', of a type, form or in a key no test filters"));
        };
        if c.table == t.object as usize {
            return Some(format!(
                "the filter is on the FlowField '{name}', which reads its own table"
            ));
        }
        match c.method {
            CalcMethod::Lookup if matches!(def.ty, RtType::Text(_) | RtType::Decimal) && form(false) => None,
            CalcMethod::Lookup | CalcMethod::Exist | CalcMethod::Sum | CalcMethod::Count if typed => None,
            CalcMethod::Lookup | CalcMethod::Exist | CalcMethod::Sum | CalcMethod::Count => Some(format!(
                "the filter is on the FlowField '{name}' of a type or form no test filters"
            )),
            _ => Some(format!(
                "the filter is on the FlowField '{name}', whose method no test filters"
            )),
        }
    }

    /// The filter a SetRange or SetFilter with `args` puts on field `field`; `None`: a text that is no filter.
    fn filter_of(&self, rec: &Rec, method: RecordOp, field: usize, args: &[Value]) -> Option<FilterExpr> {
        match (method, args) {
            (RecordOp::SetRange, [_, v]) => Some(FilterExpr::Eq(v.clone())),
            (RecordOp::SetRange, [_, a, b]) => Some(FilterExpr::Range(Some(a.clone()), Some(b.clone()))),
            (RecordOp::SetFilter, [_, text, values @ ..]) => {
                let t = self.table(rec).ok()?;
                let text = al_builtins::native::text_of(text)?;
                let ty = &t.fields.get(field)?.ty;
                al_builtins::filter::parse_filter_with(&text, values, ty, &self.enum_members_fn()).ok()
            }
            _ => None,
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
            && (take_back || {
                let filter = self.filter_of(rec, method, field, args);
                self.set_field_rest(rec, field, filter.as_ref()).is_none()
            });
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

    /// The write `w` goes into the set of its table: every filter of the set and every one the call set is one a rule serves,
    /// no `<>@` of a temporary record waits for its clears, no XmlPort writes the table's rows, no page background task's
    /// worker runs without the table's set, and no rows were read without a set another call made.
    fn write_served(&self, w: &Group1Write) -> bool {
        let g = &self.global_group1;
        let served = |f: &FieldFilter| self.set_field_rest(&w.target, f.field, Some(&f.expr)).is_none();
        g.kept_aside(w.table).is_none()
            && !g.filters.export_runs(w.table)
            && g.filters.by_table.get(&w.table).is_none_or(|e| {
                e.temporary_not_at_clears.is_none()
                    && (e.by_view() || e.signature.is_empty() || !g.kept_rows())
                    && e.filters.iter().all(served)
            })
            && (w.target.borrow().filters.iter())
                .filter(|f| f.group == 1 && !matches!(w.set, Group1Set::Field(field) if field != f.field))
                .all(served)
    }

    /// The call of `w` ran: what it left in group 1 of its variable goes into the set of the table, for every variable. A
    /// variable that held the set holds the new one. A SetView that left no filter changes nothing. A write no rule serves
    /// ([`Self::write_served`]) stays with its variable; it is refused where the call ran with the set of another one.
    /// A set only such calls made ([`MadeIn::View`]) marks the calls it changes, not the write.
    pub(super) fn group1_written(&mut self, w: Group1Write) -> Result<(), Signal> {
        let view = matches!(w.set, Group1Set::View);
        let old = self.global_group1.filters.by_table.get(&w.table);
        let views = old.is_none_or(|e| e.signature.is_empty() || e.by_view());
        if !self.write_served(&w) {
            return match view && !w.holds && !views {
                true => self.group1_refusal(false, Group1Op::Record(w.method)),
                false => Ok(()),
            };
        }
        let left = group1_signature(&w.target.borrow());
        let mut changed = false;
        if !(left.is_empty() && view) {
            changed = self.write_group1((w.table, &w.target), w.method, (w.by_record, !w.holds), w.set)?;
        }
        let entry = self.global_group1.filters.by_table.get_mut(&w.table);
        if let Some(e) = entry {
            if views {
                e.made_in = MadeIn::View;
            } else if changed && !e.filters.is_empty() {
                e.marks = e.marks.with(Assumption::GroupOneSetEveryCall);
            }
        }
        let entry = (self.global_group1.filters.by_table.get(&w.table)).filter(|_| w.holds || views);
        let mut r = w.target.borrow_mut();
        r.filters.retain(|f| f.group != 1);
        r.filters.extend(entry.iter().flat_map(|e| e.filters.iter().cloned()));
        if changed && !views || group1_signature(&r) != left {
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
