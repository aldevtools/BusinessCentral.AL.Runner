//! Filter group 1 is one filter set per session and table (assumption `group-one-filter-forms-other-variable`; corpus PR
//! 2446, merged, and PR 2583, neither in the pinned corpus yet). Every variable of the table reads and writes it: a
//! database or temporary Record, a RecordRef, in any company.
//!
//! SetFilter and SetRange(value) replace one field's filter and keep the others, SetRange(Field) removes it, Reset, Clear
//! and CopyFilters leave the set. A reader's own filters of the other groups apply next to it. Rows outside the set are
//! written; DeleteAll and ModifyAll change only rows inside it; triggers and subscribers see it; Get ignores it; a reader
//! that stands in group 1 shows it in GetFilters, GetFilter and HasFilter. The reader gets the set for the one call
//! ([`Session::with_group1`]). A filter on a field, a reader's order and a call that no cell has keep main's answer.
//! Entry: [`Session::forms_read`] (by `group1_use`) and [`Session::field_set_measured`] (by `group1_set`).

use super::*;

impl Session {
    /// Each filter of the set is on a field of [`Self::filter_field_measured`]; the filter text is the filter engine's. Not
    /// the `<>@` a temporary Record set (AtSignAloneMethods.al:507), whose calls are measured alone.
    pub(super) fn entry_forms_measured(&self, rec: &Rec, e: &Entry) -> bool {
        e.temporary_not_at_clears.is_none() && e.filters.iter().all(|f| self.filter_field_measured(rec, f.field))
    }

    /// The forms the set may have where another variable changes it and where a report's data item or an XmlPort's table
    /// element reads it: those of [`Self::entry_forms_measured`], and the two the cells of the changing set add
    /// ([`Self::value_filter_measured`]).
    pub(super) fn changed_forms_measured(&self, rec: &Rec, e: &Entry) -> bool {
        e.temporary_not_at_clears.is_none()
            && (e.filters.iter())
                .all(|f| self.filter_field_measured(rec, f.field) || self.value_filter_measured(rec, f.field, &f.expr))
    }

    /// The forms the set may have where a page opens over it: those of [`Self::entry_forms_measured`] and the Decimal one of
    /// [`Self::value_filter_measured`] (corpus-pr2583:"REC FG1 R7 Page View Tests"); no cell opens a page over a Text filter.
    pub(super) fn page_forms_measured(&self, rec: &Rec, e: &Entry) -> bool {
        let decimal = |field: usize| {
            self.table(rec)
                .is_ok_and(|t| t.fields.get(field).is_some_and(|d| d.ty == RtType::Decimal))
        };
        self.changed_forms_measured(rec, e)
            && (e.filters.iter()).all(|f| self.filter_field_measured(rec, f.field) || decimal(f.field))
    }

    /// SetRange of one value or of a range from one to another on a stored Decimal field, and of one text that is not empty on
    /// a stored Text field, both outside the primary key (`SetRange(Dec, 3)`, `SetRange(Dec, 1, 3)`, `SetRange(Name, 'N3')`).
    fn value_filter_measured(&self, rec: &Rec, field: usize, expr: &FilterExpr) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let (from, to) = match expr {
            FilterExpr::Eq(v) => (v, v),
            FilterExpr::Range(Some(a), Some(b)) => (a, b),
            _ => return false,
        };
        outside_key(&t, field)
            && t.fields.get(field).is_some_and(|d| {
                d.stored
                    && match d.ty {
                        RtType::Decimal => true,
                        RtType::Text(_) => {
                            let text = al_builtins::native::text_of(from);
                            text.as_deref().is_some_and(|s| !s.is_empty()) && text == al_builtins::native::text_of(to)
                        }
                        _ => false,
                    }
            })
    }

    /// A field the cells filter in group 1 (table 67487 of RECFG1OtherVariable.Codeunit.al and corpus PR 2583), stored or a
    /// FlowFilter: outside the primary key of type Integer, Boolean, Option, Enum, Code or Date; in it of type Integer,
    /// Option or Date (Integer, AllObj, Date; a Code key field is `key_entry`'s).
    fn filter_field_measured(&self, rec: &Rec, field: usize) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let (Some(schema), Some(d)) = (
            self.engine.program.objects[t.object as usize].table.as_ref(),
            t.fields.get(field),
        ) else {
            return false;
        };
        let typed = match d.ty {
            RtType::Integer | RtType::Option(_) | RtType::Date => true,
            RtType::Boolean | RtType::Enum(_) | RtType::Code(_) => outside_key(&t, field),
            _ => false,
        };
        typed && (d.stored || schema.fields.get(field).is_some_and(|s| s.flow_filter))
    }

    /// The forms of a filter that the cells give the set of a table with database events, before a write or inside an event of
    /// it (corpus-pr2953:"LT G1N Multi Filter Tests" and the standalone runs
    /// standalone-g1m-round-2-matrix-6df2867a6857.json, standalone-lg4-round-3-cells-3aca46f5acd6.json and
    /// standalone-lg5-open-range-cells-6330eb921365.json). A range with one end ([`open_range`]) on an Integer, Decimal, Date,
    /// Text or Code field outside the primary key and on a Code field in it. Outside the
    /// primary key: one value to another on an Integer, Decimal, Text or Date field; one value on an Integer, Code, Boolean,
    /// Option or Enum field; one of several values (`A|B`) on an Integer, Code or Option field; `A*` on a Code or Text field;
    /// `<>` one value on an Integer field. In it: one value to another and `<>` one value on a Code field. Not stored: one
    /// value to another on a FlowField that sums and on an Integer FlowFilter field.
    pub(super) fn event_form_measured(&self, t: &TableDef, f: &FieldFilter) -> bool {
        let one = one_value(&f.expr);
        // SetRange from a value to the same one is SetRange of that value.
        let range = !one && matches!(&f.expr, FilterExpr::Range(Some(_), Some(_)));
        let one_of = || matches!(&f.expr, FilterExpr::Or(parts) if parts.iter().all(one_value));
        let prefix = || matches!(&f.expr, FilterExpr::Like(pattern, false) if is_prefix_pattern(pattern));
        let Some(d) = t.fields.get(f.field) else {
            return false;
        };
        if !d.stored {
            let schema = self.engine.program.objects[t.object as usize].table.as_ref();
            let Some(field) = schema.and_then(|s| s.fields.get(f.field)) else {
                return false;
            };
            let sum = (field.calc.as_ref()).is_some_and(|c| matches!(c.method, al_ir::CalcMethod::Sum));
            return range && (sum || field.flow_filter && d.ty == RtType::Integer);
        }
        let open = open_range(&f.expr);
        match (&d.ty, outside_key(t, f.field)) {
            (RtType::Integer, true) => range || open || one || one_of() || matches!(f.expr, FilterExpr::Ne(_)),
            (RtType::Code(_), false) => range || open || matches!(f.expr, FilterExpr::Ne(_)),
            (RtType::Code(_), true) => open || one || one_of() || prefix(),
            (RtType::Text(_), true) => range || open || prefix(),
            (RtType::Decimal | RtType::Date, true) => range || open,
            (RtType::Option(_), true) => one || one_of(),
            (RtType::Boolean | RtType::Enum(_), true) => one,
            _ => false,
        }
    }

    /// SetFilter of `A*` on a Text field, or of an open range on a Text, Decimal or Code key field, of a table with database
    /// events: the forms of [`Self::event_form_measured`] that [`Self::filter_field_measured`] does not have and a variable
    /// that does not hold the set adds with SetFilter (cells `O3_*_gain`).
    fn event_filter_set(&self, rec: &Rec, method: RecordOp, field: usize, args: &[Value]) -> bool {
        let [_, text, values @ ..] = args else {
            return false;
        };
        if method != RecordOp::SetFilter {
            return false;
        }
        let (Some(t), Some(text)) = (self.event_table(rec), al_builtins::native::text_of(text)) else {
            return false;
        };
        let Some(d) = t.fields.get(field).filter(|d| d.stored) else {
            return false;
        };
        let enums = self.enum_members_fn();
        al_builtins::filter::parse_filter_both_at_signs_measured(&text, values, &d.ty, &enums).is_ok_and(|expr| {
            let added = matches!(expr, FilterExpr::Like(..)) || open_range(&expr);
            added && self.event_form_measured(&t, &FieldFilter::new(field, expr, 1))
        })
    }

    /// The table of `rec`, a database record, where the session knows that a write of it raises a database event.
    fn event_table(&self, rec: &Rec) -> Option<std::sync::Arc<TableDef>> {
        let ops = [GlobalOp::Insert, GlobalOp::Modify, GlobalOp::Delete, GlobalOp::Rename];
        (self.table(rec).ok())
            .filter(|t| !rec.borrow().temporary && ops.into_iter().any(|global| self.global_asked_on(t, global)))
    }

    /// Each filter of the set `e` of a table with database events has a form of [`Self::entry_forms_measured`] or of
    /// [`Self::event_form_measured`].
    fn event_set_forms_measured(&self, rec: &Rec, e: &Entry) -> bool {
        e.temporary_not_at_clears.is_none()
            && self.event_table(rec).is_some_and(|t| {
                (e.filters.iter()).all(|f| self.filter_field_measured(rec, f.field) || self.event_form_measured(&t, f))
            })
    }

    /// The field SetFilter or SetRange changes in the table's set, `entry`, from a variable that does not hold the set, or
    /// where a temporary variable starts it: a filter value needs a measured field, SetRange(Field) takes any field's filter
    /// back from a set that exists. Not where a page background task's worker runs.
    pub(super) fn field_set_measured(
        &self,
        rec: &Rec,
        method: RecordOp,
        args: &[Value],
        entry: Option<&Entry>,
    ) -> Option<usize> {
        let field = match args.first() {
            Some(Value::Integer(p)) => usize::try_from(*p).ok()?,
            _ => return None,
        };
        let take_back = method == RecordOp::SetRange && args.len() == 1;
        // A temporary `<>@` is the sequence of AtSignAloneMethods.al:507 alone (`not_at_sign_set`): through a FieldRef
        // or any other temporary call it keeps its refusal.
        let temporary_not_at = rec.borrow().temporary
            && (args.get(1)).is_some_and(|v| al_builtins::native::text_of(v).as_deref() == Some("<>@"));
        // The value filters a database variable sets while another holds the set.
        let value_filter = || match args {
            [_, value] => self.value_filter_measured(rec, field, &FilterExpr::Eq(value.clone())),
            [_, from, to] => {
                let range = FilterExpr::Range(Some(from.clone()), Some(to.clone()));
                self.value_filter_measured(rec, field, &range)
            }
            _ => false,
        };
        let database_range = method == RecordOp::SetRange && !rec.borrow().temporary;
        let measured = self.global_group1.worker_parked.is_none()
            && !temporary_not_at
            && entry.is_none_or(|e| match database_range {
                true => self.changed_forms_measured(rec, e),
                false => self.entry_forms_measured(rec, e),
            } || take_back && self.event_set_forms_measured(rec, e))
            && (take_back && entry.is_some()
                || !take_back
                    && (self.filter_field_measured(rec, field)
                        || database_range && value_filter()
                        || self.event_filter_set(rec, method, field, args)));
        measured.then_some(field)
    }

    /// A call of the cells ([`forms_call`]) on a variable that does not hold the table's set: in primary key order without
    /// marks, a row read with own filters in group 0 only (its group 1 filters are not read; on a table with database events
    /// also in group 2 where [`Session::own_group2_read`] says so, and over the forms of [`Session::event_form_measured`] too),
    /// and a write whose database
    /// trigger, where the session knows one, is measured ([`Session::database_trigger_unmeasured`]). The session knows it
    /// after the first write of the table asked for the setup, in install code too (the rows of the tables a login
    /// subscriber filtered, corpus-pr2655:"LT G2 Install"/OnInstallAppPerCompany); a RecordRef write that is that first
    /// write is not served (al-runner issue 12207).
    pub(super) fn forms_read(&self, rec: &Rec, e: &Entry, op: Group1Op, args: &[Value]) -> bool {
        let r = rec.borrow();
        let events = self.event_table(rec).is_some();
        let group2 = self.own_group2_read(rec, op, events);
        let call = match forms_call(op, (r.temporary, events), args.len()) {
            Some(FormsCall::NoRow) => true,
            Some(FormsCall::Rows) => {
                matches!(r.filter_group, 0 | 1)
                    && (r.filters.iter()).all(|f| matches!(f.group, 0 | 1) || group2 && f.group == 2)
            }
            None => false,
        };
        // The own SetRange of a variable that goes to a page over a Decimal set (corpus-pr2583:"REC FG1 R7 Page View Tests").
        let forms = match op {
            Group1Op::Record(RecordOp::SetRange) => self.page_forms_measured(rec, e),
            _ => self.entry_forms_measured(rec, e),
        } || self.event_set_forms_measured(rec, e);
        // A RecordRef writes a row only where the database trigger of the write is on
        // (corpus-pr2953:"LT G1M Event Set Tests"/SetReplaced_OneRowWrites).
        let ref_write = matches!(op, Group1Op::RecordRef("Insert" | "Modify" | "Delete"));
        call && primary_order(&r)
            && forms
            && (!ref_write || !r.temporary && self.database_trigger_on(rec, op))
            && !Self::write_trigger(op).is_some_and(|g| self.database_trigger_unmeasured(rec, g, &e.filters))
    }

    /// The cells have `op` on a variable with own filters in group 2, where the table has database `events`: Count, Get, Init and
    /// the writes. A DeleteAll or ModifyAll that is the first write of the table asks for the setup itself, so it starts
    /// and [`Session::with_group1`] looks at the answer (cells `First_*` of the standalone run
    /// standalone-g1m-round-2-matrix-6df2867a6857.json).
    fn own_group2_read(&self, rec: &Rec, op: Group1Op, events: bool) -> bool {
        use RecordOp::*;
        let (read, bulk) = match op {
            Group1Op::Record(m) => (matches!(m, Count | Get | Init), matches!(m, DeleteAll | ModifyAll)),
            Group1Op::RecordRef(m) => (m == "Count", false),
            _ => (false, false),
        };
        let write = Self::write_trigger(op);
        let may_ask = |g| !rec.borrow().temporary && self.table(rec).is_ok_and(|t| !self.global_known_off(&t, g));
        events && (read || write.is_some()) || bulk && write.is_some_and(may_ask)
    }

    /// `rec` has own filters in group 2 and the session knows no database event of its table.
    pub(super) fn group2_without_event(&self, rec: &Rec) -> bool {
        rec.borrow().filters.iter().any(|f| f.group == 2) && self.event_table(rec).is_none()
    }

    /// The session knows that the write `op` runs a trigger of `Global Triggers`.
    fn database_trigger_on(&self, rec: &Rec, op: Group1Op) -> bool {
        Self::write_trigger(op).is_some_and(|global| self.table(rec).is_ok_and(|t| self.global_asked_on(&t, global)))
    }

    /// The write of `global` runs a trigger of `Global Triggers` in a shape no cell has. The cells write database rows
    /// with the database events alone on: each event's RecordRef holds the set next to the writer's own filters, and the
    /// write does to the table what it does with the events off (corpus-pr2953:"LT G1M Event Set Tests"). Not held: a
    /// temporary variable, a global table trigger of the mask, and a set, `filters`, with a filter that is none of
    /// [`Self::event_form_measured`].
    pub(super) fn database_trigger_unmeasured(&self, rec: &Rec, global: GlobalOp, filters: &[FieldFilter]) -> bool {
        self.table(rec).is_ok_and(|t| {
            self.global_asked_on(&t, global)
                && (rec.borrow().temporary
                    || self.global_table_trigger_on(&t, global)
                    || !filters.iter().all(|f| self.event_form_measured(&t, f)))
        })
    }

    /// The global database trigger the write `op` can raise; `None` for a call that writes no row.
    pub(super) fn write_trigger(op: Group1Op) -> Option<GlobalOp> {
        Some(match op {
            Group1Op::Record(RecordOp::Delete | RecordOp::DeleteAll) | Group1Op::RecordRef("Delete" | "DeleteAll") => {
                GlobalOp::Delete
            }
            Group1Op::Record(RecordOp::Insert) | Group1Op::RecordRef("Insert") => GlobalOp::Insert,
            Group1Op::Record(RecordOp::Modify | RecordOp::ModifyAll) | Group1Op::RecordRef("Modify") => {
                GlobalOp::Modify
            }
            Group1Op::Record(RecordOp::Rename) => GlobalOp::Rename,
            _ => return None,
        })
    }
}

/// `SetRange(F, A)`, `SetRange(F, A, A)` or `SetFilter(F, 'A')` of a value that is not an empty text.
fn one_value(expr: &FilterExpr) -> bool {
    let value = match expr {
        FilterExpr::Eq(v) => v,
        FilterExpr::Range(Some(a), Some(b)) if matches!(ops::compare(a, b), Ok(std::cmp::Ordering::Equal)) => a,
        _ => return false,
    };
    al_builtins::native::text_of(value).is_none_or(|s| !s.is_empty())
}

/// A range with one end: `>=v`, `>v`, `<=v`, `<v`, `v..` or `..v`.
fn open_range(expr: &FilterExpr) -> bool {
    use FilterExpr::*;
    matches!(
        expr,
        Ge(_) | Gt(_) | Le(_) | Lt(_) | Range(Some(_), None) | Range(None, Some(_))
    )
}

/// `A*`: letters and digits, then one `*` and nothing else.
fn is_prefix_pattern(pattern: &str) -> bool {
    pattern
        .strip_suffix('*')
        .is_some_and(|p| !p.is_empty() && p.chars().all(char::is_alphanumeric))
}

/// What a measured call does ([`forms_call`]).
enum FormsCall {
    /// It reads or changes the variable's filters only: measured in every filter group.
    NoRow,
    /// It reads or writes rows, or ends the variable's view: measured in groups 0 and 1.
    Rows,
}

/// The calls the cells have over a set another variable holds (RECFG1OtherVariable.Codeunit.al `FormCell`, reads 1 to 16, and
/// corpus PR 2583; with `events`, on a table with database events, also corpus PR 2953), with `args` arguments.
fn forms_call(op: Group1Op, (temporary, events): (bool, bool), args: usize) -> Option<FormsCall> {
    use FormsCall::*;
    use RecordOp::*;
    match op {
        Group1Op::Record(m) => match (m, args) {
            (GetFilters | HasFilter, 0) | (CopyFilters, 1) | (SetRange, 1..=3) | (SetFilter, 2..) => Some(NoRow),
            (Count | IsEmpty | FindFirst | FindSet | Next, 0) | (DeleteAll, 0..=1) | (Get, 1) => Some(Rows),
            _ if temporary => None,
            (Copy | GetFilter | ChangeCompany | Rename, 1) | (ChangeCompany | FindLast | Init | Clear | Reset, 0) => {
                Some(Rows)
            }
            (Insert, 0..=2) | (Modify | Delete, 0..=1) | (ModifyAll, 2..=3) => Some(Rows),
            // The values of a primary key of more fields.
            (Get | Rename, 2..) if events => Some(Rows),
            _ => None,
        },
        Group1Op::RecordRef(m) => match (m, args) {
            ("GetFilters" | "HasFilter", 0) | ("Field", 1) => Some(NoRow),
            // The record of a database event is asked for IsTemporary after an earlier subscriber changed the set.
            ("CurrentKeyIndex" | "Ascending" | "IsTemporary", 0) if events => Some(NoRow),
            ("Count" | "IsEmpty" | "FindFirst" | "FindSet" | "Next" | "DeleteAll" | "Reset" | "Close", 0) => Some(Rows),
            // Only with the database trigger on ([`Session::forms_read`]).
            ("Insert" | "Modify" | "Delete", 0) => Some(Rows),
            _ => None,
        },
        Group1Op::Page | Group1Op::RowRead | Group1Op::OwnRead => None,
    }
}
