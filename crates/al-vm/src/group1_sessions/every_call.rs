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
//! `records/delete_all_flow.rs`), `set_over_views` and `field_written_over_views` (by `group1_set`), `truncate_refused` (by
//! `group1_use`), `own_table_formula_set` (by `flowfields.rs`), `set_is_measured` (also by `running_export.rs`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::library_kind::LibraryKind;
use al_builtins::value::ReadBy;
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

/// The calls that find or write their row by key, and Init: they never look at the set, whatever it filters (one codeunit
/// runs each over a set on a Code, Text, Guid and two-field key; the cells K_* over a DateTime field and a Min FlowField).
fn keyed(op: Group1Op) -> bool {
    use RecordOp::*;
    match op {
        Group1Op::Record(m) => {
            matches!(
                m,
                Get | GetBySystemId | Insert | Modify | Delete | Rename | Validate | Init
            )
        }
        Group1Op::RecordRef(m) => {
            matches!(
                m,
                "Get" | "GetBySystemId" | "Insert" | "Modify" | "Delete" | "Rename" | "Init"
            )
        }
        Group1Op::Page | Group1Op::RowRead | Group1Op::OwnRead => false,
    }
}

/// `r` holds a row it read, whether the row passes its filters or not. A temporary row has no row version, so there the
/// Get says it, until a `Clear`.
fn holds_read_row(r: &RecordState) -> bool {
    let got = || r.row_origin.is_some_and(|o| o.read_by == ReadBy::Get);
    r.row_id.is_some() || r.temporary && got() && r.load.buffer.as_ref().is_some_and(|b| !b.cleared)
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

/// The calls that write every row they find, so the rows of the set only, whether or not the table's global database trigger
/// runs for each (cells G_View_Del_B, G_View_Mod_B, G_Range_Del_B and G_Range_Mod_B of issue 12500).
pub(super) fn writes_found_rows(op: Group1Op) -> bool {
    use RecordOp::{DeleteAll, ModifyAll};
    matches!(
        op,
        Group1Op::Record(DeleteAll | ModifyAll) | Group1Op::RecordRef("DeleteAll")
    )
}

/// What a caller of [`Session::set_is_measured`] does with the set. Count, Find and the calculation of a FlowField read it.
#[derive(Clone, Copy)]
pub(super) enum SetUse {
    Read,
    Truncate,
    /// An export whose set was written while it runs reads its next row.
    ExportReread,
}

/// `expr` is one value, as text or as SetRange sets it.
fn one_value(expr: &FilterExpr) -> bool {
    match expr {
        FilterExpr::Eq(_) | FilterExpr::RangeSame(_) => true,
        FilterExpr::Range(Some(Value::Integer(a)), Some(Value::Integer(b))) => a == b,
        _ => false,
    }
}

/// `expr` compares text with a pattern or without case.
fn has_pattern(expr: &FilterExpr) -> bool {
    match expr {
        FilterExpr::Or(parts) | FilterExpr::And(parts) => parts.iter().any(has_pattern),
        FilterExpr::Like(..) | FilterExpr::NotLike(..) | FilterExpr::AtSignAlone(_) => true,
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
        let raises = || {
            (!writes_found_rows(op) && self.database_trigger_on(rec, op))
                .then(|| "the write raises a global database trigger".to_string())
        };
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
    /// marked ([`Session::reads_no_part_of_set`]).
    pub(super) fn view_set_use(&self, rec: &Rec, (table, e): (u32, &Entry), op: Group1Op, args: &[Value]) -> Group1Use {
        if self.set_is_measured(rec, &e.filters, SetUse::Read).is_err() {
            return Group1Use::Own;
        }
        let own = group1_signature(&rec.borrow());
        if own == e.signature || self.reads_no_part_of_set(rec, op) {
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
            Group1Op::Record(RecordOp::LoadFields) | Group1Op::RecordRef("LoadFields")
                if Self::row_out_of_own_filters(rec) =>
            {
                return Some("LoadFields of a row outside the filters by a record with filters of its own".to_string());
            }
            _ => {}
        }
        if e.temporary_not_at_clears.is_some() {
            return Some("the filter is the '<>@' a temporary record set".to_string());
        }
        if !keyed(op)
            && let Err(why) = self.set_is_measured(rec, &e.filters, SetUse::Read)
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

    /// Refuses the Truncate of `rec` under the set `e` where BC does not delete rows. A FlowFilter in a set of SetRange stops
    /// BC with a CLR exception (cells X_FlowFilter_A and X_FlowFilter_B), also for the variable that holds the set. No cell
    /// has a set of views with a FlowFilter: the call runs as without the set. Under another set of views without a cell, a
    /// variable that does not hold it would delete every row; the holder reads its own filters.
    pub(super) fn truncate_refused(&self, rec: &Rec, e: &Entry) -> Result<(), Signal> {
        let (temporary, holds) = {
            let r = rec.borrow();
            (r.temporary, group1_signature(&r) == e.signature)
        };
        let Err(why) = self.set_is_measured(rec, &e.filters, SetUse::Truncate) else {
            return Ok(());
        };
        let flow_filter = self.filters_flow_filter(rec, &e.filters);
        let runs = match e.by_view() {
            true => holds || flow_filter,
            false => !flow_filter,
        };
        if temporary || runs {
            return Ok(());
        }
        unsupported(format!(
            "Truncate on a record of a table with a filter in filter group 1 (the global group): {why} (not pinned)"
        ))
    }

    /// One of `filters` is on a FlowFilter field.
    pub(super) fn filters_flow_filter(&self, rec: &Rec, filters: &[FieldFilter]) -> bool {
        let table = rec.borrow().table as usize;
        let schema = self.engine.program.objects[table].table.as_ref();
        (filters.iter()).any(|f| (schema.and_then(|s| s.fields.get(f.field))).is_some_and(|d| d.flow_filter))
    }

    /// `rec` holds no row that passes its filters, and it is not a measured record: one without filters of its own whose
    /// row was read ([`Self::holds_row_outside_set`]), or a database record that holds none.
    fn row_out_of_own_filters(rec: &Rec) -> bool {
        let r = rec.borrow();
        let own = r.filters.iter().any(|f| f.group != 1);
        r.position.is_none() && if holds_read_row(&r) { own } else { r.temporary }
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
    /// under the lookup and the exist set; L_Range_Get5 for a temporary record).
    pub(crate) fn holds_row_outside_set(&self, rec: &Rec) -> bool {
        holds_read_row(&rec.borrow()) && self.carries_group1_set(rec)
    }

    /// `rec` holds the set of its table and `f` is the set's filter on a FlowField, all of it measured: a
    /// by-value copy of `rec` keeps it like one on a stored field (cells C8* under the lookup set, W_* `val` under the Sum,
    /// Count and Exist sets).
    pub(crate) fn holds_flow_filter(&self, rec: &Rec, f: &FieldFilter) -> bool {
        let r = rec.borrow();
        let schema = self.engine.program.objects[r.table as usize].table.as_ref();
        let calc = schema.and_then(|s| s.fields.get(f.field)).and_then(|d| d.calc.as_ref());
        let entry = self.global_group1.filters.by_table.get(&r.table);
        f.group == 1
            && calc.is_some()
            && entry.is_some_and(|e| {
                e.temporary_not_at_clears.is_none()
                    && e.signature == group1_signature(&r)
                    && self.set_is_measured(rec, &e.filters, SetUse::Read).is_ok()
            })
    }

    /// The one gate of the set: whether a set of `filters` is measured for the use `use_`, or why not. Every writer and every
    /// reader of this module asks it; where it says no, the caller gives what the runner gives without the set, or refuses.
    /// The measured cells (issue 12500, local BC; the entry `group-one-set-every-call` says which of them the corpus has):
    ///
    /// | use | field | filter form |
    /// |---|---|---|
    /// | any | stored field or FlowField of another table, types of [`Self::field_rest`] | values, ranges, lists, `<>`, `&` (U_*, S_*, M_*) |
    /// | any | stored Code or Text | also patterns and `@` (M_*) |
    /// | any but Truncate | FlowFilter of [`Session::filter_field_measured`] | the same forms |
    /// | any | count of the own table, beside filters of one value on stored Integer fields only | values, ranges, lists (U_SV_FOwn, S_*_FOwn, T_FOwn) |
    /// | export reread | stored Integer, Decimal and BigInteger only | values, ranges, lists (X_*, XN_*) |
    pub(super) fn set_is_measured(&self, rec: &Rec, filters: &[FieldFilter], use_: SetUse) -> Result<(), String> {
        if let Some(why) = filters
            .iter()
            .find_map(|f| self.field_rest(rec, f.field, Some(&f.expr)))
        {
            return Err(why);
        }
        let Ok(t) = self.table(rec) else {
            return Ok(());
        };
        let own_count = |f: &FieldFilter| self.own_table_method(rec, f.field).is_some();
        let one_integer =
            |f: &FieldFilter| t.fields[f.field].stored && t.fields[f.field].ty == RtType::Integer && one_value(&f.expr);
        if filters.iter().any(own_count) && !filters.iter().all(|f| own_count(f) || one_integer(f)) {
            return Err(
                "a FlowField that counts its own table is filtered beside a filter no test combines".to_string(),
            );
        }
        match use_ {
            SetUse::Truncate if self.filters_flow_filter(rec, filters) => {
                Err("the filter is on a FlowFilter field".to_string())
            }
            SetUse::ExportReread => {
                let reread = |f: &FieldFilter| {
                    let d = &t.fields[f.field];
                    d.stored && matches!(d.ty, RtType::Integer | RtType::Decimal | RtType::BigInteger)
                };
                (filters.iter().all(reread)).then_some(()).ok_or_else(|| {
                    "an export reads on in a set with a filter on a field of a type no test changes".to_string()
                })
            }
            SetUse::Read | SetUse::Truncate => Ok(()),
        }
    }

    /// The method of the FlowField `field` of `rec`'s table, which reads that table itself.
    fn own_table_method(&self, rec: &Rec, field: usize) -> Option<CalcMethod> {
        let table = rec.borrow().table as usize;
        let schema = self.engine.program.objects[table].table.as_ref()?;
        let calc = schema.fields.get(field)?.calc.as_ref()?;
        (calc.table == table).then_some(calc.method)
    }

    /// The rows of [`Self::set_is_measured`] for one field: why a set with the filter `expr` on it is not served. `expr` is
    /// `None` before the call that sets the filter ran.
    fn field_rest(&self, rec: &Rec, field: usize, expr: Option<&FilterExpr>) -> Option<String> {
        if self.filter_field_measured(rec, field) {
            return None;
        }
        let t = self.table(rec).ok()?;
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        let def = t.fields.get(field)?;
        let calc = (schema.and_then(|s| s.fields.get(field))).and_then(|f| f.calc.as_ref());
        let typed = matches!(
            def.ty,
            RtType::Integer
                | RtType::Option(_)
                | RtType::Date
                | RtType::Boolean
                | RtType::Enum(_)
                | RtType::Code(_)
                | RtType::Text(_)
                | RtType::Guid
                | RtType::Decimal
                | RtType::Duration
                | RtType::DateTime
                | RtType::BigInteger
                | RtType::Time
                | RtType::DateFormula
                | RtType::Library(LibraryKind::RecordId)
        );
        let name = &def.name;
        let text = def.stored && matches!(def.ty, RtType::Code(_) | RtType::Text(_));
        if !text && expr.is_some_and(has_pattern) {
            return Some(format!("the filter on the field '{name}' is a pattern"));
        }
        if calc.is_none() {
            return (!(def.stored && typed))
                .then(|| format!("the filter is on the field '{name}', of a type no test filters"));
        }
        if (self.own_table_method(rec, field)).is_some_and(|m| !matches!(m, CalcMethod::Count)) {
            return Some(format!(
                "the filter is on the FlowField '{name}', which reads its own table and does not count"
            ));
        }
        (!typed).then(|| format!("the filter is on the FlowField '{name}' of a type no test filters"))
    }

    /// What the set of `rec`'s table adds to the formula of the FlowField `pos`, which reads that table itself and which the
    /// set filters: the set's filters on stored fields. BC calculates the FlowField under the set (cells U_SV_FOwn and
    /// S_SF_FOwn: FOwn counts two rows of the group under Tag = 1, three without it).
    /// `None`: the set does not filter `pos`, `rec` does not hold it, or it is not measured ([`Self::set_is_measured`]: a
    /// count alone).
    pub(crate) fn own_table_formula_set(&self, rec: &Rec, pos: usize) -> Option<Vec<FieldFilter>> {
        let t = self.table(rec).ok()?;
        let r = rec.borrow();
        let entry = self.global_group1.filters.by_table.get(&r.table)?;
        if entry.signature != group1_signature(&r)
            || !entry.filters.iter().any(|f| f.field == pos)
            || self.set_is_measured(rec, &entry.filters, SetUse::Read).is_err()
        {
            return None;
        }
        let set = r.filters.iter().filter(|f| f.group == 1);
        let stored: Vec<FieldFilter> = set.filter(|f| t.fields[f.field].stored).cloned().collect();
        if !stored.is_empty() {
            assume(Assumption::GroupOneSetEveryCall);
        }
        Some(stored)
    }

    /// The field a SetRange or SetFilter in group 1 changes in the set `entry` where [`Self::field_set_measured`] has no
    /// cell (cells V_FD_* and V_FM_*).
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
            && self.set_is_measured(rec, &e.filters, SetUse::Read).is_ok()
            && (take_back || self.field_rest(rec, field, None).is_none());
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

    /// Why the write over the set `e`, which SetRange or SetFilter made, keeps its refusal: a `<>@` of a temporary record
    /// waits for its clears, an XmlPort writes the table's rows, a page background task's worker runs without the table's
    /// set, or rows were read without the set. The next read would put the old set in place of the filter it wrote.
    fn write_over_set_refused(&self, table: u32, e: &Entry) -> bool {
        let g = &self.global_group1;
        g.kept_aside(table).is_some()
            || g.filters.export_runs(table) && !e.signature.is_empty()
            || e.temporary_not_at_clears.is_some()
            || !e.signature.is_empty() && g.kept_rows()
    }

    /// The call of `w` ran: what it left in group 1 of its variable goes into the set of the table, for every variable, and
    /// replaces the filters of those fields only (cells U_*, X_*). A variable that held the set holds the new one. A SetView
    /// that left no filter changes nothing. The write marks nothing; the calls that read the set do
    /// ([`Session::mark_merged_set`]). While a page background task's worker runs, a write over no set or over a set of views
    /// ([`MadeIn::View`]) makes no set, which is not measured: every variable keeps its own filters.
    pub(super) fn group1_written(&mut self, w: Group1Write) -> Result<(), Signal> {
        let left = group1_signature(&w.target.borrow());
        let g = &self.global_group1;
        let old = g.filters.by_table.get(&w.table);
        let views = old.is_none_or(|e| e.signature.is_empty() || e.by_view());
        if !(left.is_empty() && matches!(w.set, Group1Set::View)) {
            if old.is_some_and(|e| !e.by_view() && self.write_over_set_refused(w.table, e)) {
                return self.group1_refusal(false, Group1Op::Record(w.method));
            }
            if views && g.worker_parked.is_some() {
                return Ok(());
            }
            // Over a set of SetRange BC adds the filters to it (cell V_VD_A). No cell has a merged set that
            // [`Session::set_is_measured`] does not serve: the holder's write leaves the set as it was.
            if !views && w.holds {
                let set = set_after(old, &w.target.borrow(), w.set);
                if signature_of(&set, 1) != left && self.set_is_measured(&w.target, &set, SetUse::Read).is_err() {
                    return Ok(());
                }
            }
            let changed = self.write_group1((w.table, &w.target), w.method, (w.by_record, !w.holds), w.set)?;
            if let Some(e) = self.global_group1.filters.by_table.get_mut(&w.table) {
                e.merged |= changed && !views && !e.filters.is_empty();
                if views {
                    e.made_in = MadeIn::View;
                }
            }
            // A set without a cell: no variable reads one of views, `w.target` included; a variable that did not hold a set
            // of SetRange keeps its refusal where the merged set is not what it holds.
            if let Some(e) = self.global_group1.filters.by_table.get(&w.table)
                && e.signature != left
                && self.set_is_measured(&w.target, &e.filters, SetUse::Read).is_err()
            {
                return match views {
                    true => Ok(()),
                    false => self.group1_refusal(false, Group1Op::Record(w.method)),
                };
            }
        }
        if w.holds || views {
            self.hand_over_set(w.table, &w.target);
        } else {
            w.target.borrow_mut().filters.retain(|f| f.group != 1);
        }
        if group1_signature(&w.target.borrow()) != left
            && let Some(e) = self.global_group1.filters.by_table.get_mut(&w.table)
        {
            e.merged = true;
        }
        Ok(())
    }

    /// The call `op` of `rec` reads a set that a write merged ([`Entry::merged`]): it is marked, unless it cannot read the set.
    pub(super) fn mark_merged_set(&self, rec: &Rec, e: &Entry, op: Group1Op) {
        let no_reader = || e.by_view() && self.set_is_measured(rec, &e.filters, SetUse::Read).is_err();
        if e.merged && !self.reads_no_part_of_set(rec, op) && !no_reader() {
            assume(Assumption::GroupOneSetEveryCall);
        }
    }

    /// The set cannot change what the call `op` of `rec` answers. DeleteAll and ModifyAll of a table with no row have nothing
    /// to filter (every test of one codeunit starts with them).
    fn reads_no_part_of_set(&self, rec: &Rec, op: Group1Op) -> bool {
        let writes = matches!(
            op,
            Group1Op::Record(RecordOp::SetView | RecordOp::SetRecFilter)
                | Group1Op::RecordRef("SetView" | "SetRecFilter")
        );
        writes
            || keyed(op)
            || reads_no_set(op)
            || no_row_no_filter_read(op)
            || writes_found_rows(op) && self.database_table_is_empty(rec)
    }

    /// `rec`, which wrote the set of its table, holds all of it.
    fn hand_over_set(&self, table: u32, rec: &Rec) {
        let entry = self.global_group1.filters.by_table.get(&table);
        let mut r = rec.borrow_mut();
        r.filters.retain(|f| f.group != 1);
        r.filters.extend(entry.iter().flat_map(|e| e.filters.iter().cloned()));
    }

    /// `rec` ran SetRange or SetFilter on `field` over the set of views of its table: the change it makes. A set that has no
    /// cell with the new filter is not made: the filters of `rec` are the set, as if the views had made none, and a temporary
    /// record that could not make one is refused (`alone`: it could). A call that took its last filter back leaves the views.
    pub(super) fn set_over_views(&self, rec: &Rec, table: u32, field: usize, alone: bool) -> Option<Group1Set> {
        let r = rec.borrow();
        let old = self.global_group1.filters.by_table.get(&table);
        let own = || r.filters.iter().filter(|f| f.group == 1);
        let kept = (old.iter().flat_map(|e| &e.filters)).filter(|f| f.field != field);
        let set: Vec<FieldFilter> = kept.chain(own().filter(|f| f.field == field)).cloned().collect();
        if own().next().is_none() || self.set_is_measured(rec, &set, SetUse::Read).is_ok() {
            return Some(Group1Set::Field(field));
        }
        alone.then_some(Group1Set::Setter)
    }

    /// `rec`, which did not hold the set of views of its table ([`MadeIn::View`]) or is temporary, ran SetRange or SetFilter
    /// on `field` in group 1, which replaced the filter of that field (cells O_View_*, S_*, H_*). The set is `rec`'s from now
    /// on. Its readers are marked where the views left a filter on another field; else the table is as it is without the views.
    /// A call that takes a filter back leaves the filters of the other fields (cell T_RecRemove). Where a temporary record took
    /// the last one back, every variable loses its old filter (cell H_Tag_SRclr); where a database record did, which is not
    /// measured, it ends the set, and every variable keeps its own filters.
    pub(super) fn field_written_over_views(&mut self, rec: &Rec, table: u32) {
        let (own, temporary) = {
            let r = rec.borrow();
            (group1_signature(&r), r.temporary)
        };
        let entry = self.global_group1.filters.by_table.get(&table);
        if entry.is_some_and(|e| self.set_is_measured(rec, &e.filters, SetUse::Read).is_err()) {
            return;
        }
        let sets = &mut self.global_group1.filters.by_table;
        if sets.get(&table).is_some_and(Entry::taken_back) {
            if !temporary {
                sets.remove(&table);
            }
        } else if let Some(e) = sets.get_mut(&table)
            && e.signature != own
        {
            e.merged = true;
            self.hand_over_set(table, rec);
        }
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
