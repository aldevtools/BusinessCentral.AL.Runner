//! Filter group 1 is one filter set per table, shared by all variables (assumption
//! `group-one-filter-forms-other-variable`; corpus PR 2446, merged, and PR 2583, neither in the pinned corpus yet):
//! what a variable that does not hold the set reads of it, and what a second variable's SetFilter or SetRange changes.
//!
//! SetFilter and SetRange(value) by any Record variable replace that field's filter and keep the others, SetRange(Field)
//! removes it, Reset and Clear leave it ([`Session::merge_field`]). A variable whose own group 1 filters are not the
//! table's reads the table's, never its own. Rows outside the set are written; DeleteAll and ModifyAll change only rows
//! inside it; triggers and subscribers see it; Get ignores it; a reader that stands in group 1 shows it in GetFilters,
//! GetFilter and HasFilter. The reader gets the table's filters for the one call ([`Session::with_group1`]). Every other
//! entry form, reader state and call keeps main's answer (`group1_use`).
//! Entry: [`Session::forms_read`] (by `group1_use`), [`Session::field_set_measured`] and [`Session::merge_field`] (by
//! `set_global_group_filter`).

use super::*;

impl Session {
    /// The entry forms measured: set by a Record variable outside the install session places of [`Group1InstallShape`],
    /// each filter on a field of [`Self::filter_field_measured`]. The filter text is the filter engine's; the gate reads
    /// the field, not the text. An entry with no filter is one whose last filter was taken back.
    pub(super) fn entry_forms_measured(&self, rec: &Rec, e: &Entry) -> bool {
        // An entry set in the measured places of an app's install session ([`Group1InstallShape`]) keeps main's answer:
        // the probes set their entries in the test session, and install code runs before every test.
        e.setter == Some(VarKind::Record)
            && e.ends == Ends::Never
            && e.filters.iter().all(|f| self.filter_field_measured(rec, f.field))
    }

    /// A field a measured entry filters (table 67487 of RECFG1OtherVariable.Codeunit.al and corpus PR 2583): of type
    /// Integer, Boolean, Option, Enum, Code or Date, stored or a FlowFilter field, outside the primary key or the one
    /// Integer field that is the whole primary key (a Code key field is `key_entry`'s).
    fn filter_field_measured(&self, rec: &Rec, field: usize) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let Some(schema) = self.engine.program.objects[t.object as usize].table.as_ref() else {
            return false;
        };
        let only_integer_key = t.keys.first().is_some_and(|pk| pk[..] == [field])
            && t.fields.get(field).is_some_and(|d| d.ty == RtType::Integer);
        t.fields.get(field).is_some_and(|d| {
            matches!(
                d.ty,
                RtType::Integer
                    | RtType::Boolean
                    | RtType::Option(_)
                    | RtType::Enum(_)
                    | RtType::Code(_)
                    | RtType::Date
            ) && (d.stored || schema.fields.get(field).is_some_and(|s| s.flow_filter))
        }) && (outside_key(&t, field) || only_integer_key)
    }

    /// SetFilter or SetRange in filter group 1 on a database Record that does not hold the table's set, over an entry of
    /// [`Self::entry_forms_measured`]: SetRange(Field) takes the field's filter back (any field, filtered or not); a
    /// filter value needs a measured field. In the test session only: not where an install session or a worker runs.
    pub(super) fn field_set_measured(&self, rec: &Rec, method: RecordOp, args: &[Value], e: &Entry) -> Option<usize> {
        let field = match args.first() {
            Some(Value::Integer(p)) => usize::try_from(*p).ok()?,
            _ => return None,
        };
        let take_back = method == RecordOp::SetRange && args.len() == 1;
        let measured = self.is_al_record_call(method, rec)
            && matches!(self.global_group1.shape, Group1InstallShape::Off)
            && self.global_group1.worker_parked.is_none()
            && self.entry_forms_measured(rec, e)
            && (take_back || self.filter_field_measured(rec, field));
        measured.then_some(field)
    }

    /// A call of the probes (assumption `group-one-filter-forms-other-variable`) on a variable that does not hold the
    /// table's set, while an entry in a form of [`Self::entry_forms_measured`] is in group 1: the reader's own filters
    /// are in groups 0 and 1 (its group 1 filters are not read), its order is the measured one
    /// ([`reader_order_measured`]), and no database trigger runs for a write.
    pub(super) fn forms_read(&self, rec: &Rec, e: &Entry, op: Group1Op, args: &[Value]) -> bool {
        let (reader, group, own_groups, stale, order) = {
            let r = rec.borrow();
            (
                VarKind::of(matches!(op, Group1Op::Record(_)), r.temporary),
                r.filter_group,
                r.filters.iter().all(|f| f.group == 0 || f.group == 1),
                !group1_signature(&r).is_empty(),
                reader_order_measured(&r),
            )
        };
        // A stale holder was measured as a database Record only.
        let holder = !stale || reader == Some(VarKind::Record);
        // CopyFilters from a record that holds no group 1 filter (`Source` of the `copyfilters` cell).
        let source_measured = match (op, args) {
            (Group1Op::Record(RecordOp::CopyFilters), [Value::Record(src)]) => {
                group1_signature(&src.borrow()).is_empty()
            }
            (Group1Op::Record(RecordOp::CopyFilters), _) => false,
            _ => true,
        };
        own_groups
            && holder
            && order
            && source_measured
            && reader.is_some_and(|r| forms_call(r, op, group, args.len()))
            && self.entry_forms_measured(rec, e)
            && self.database_triggers_off(rec, op)
    }

    /// The write `op` runs no database trigger (global triggers are not measured over a group 1 set).
    fn database_triggers_off(&self, rec: &Rec, op: Group1Op) -> bool {
        let global = match op {
            Group1Op::Record(RecordOp::Delete | RecordOp::DeleteAll) => GlobalOp::Delete,
            Group1Op::Record(RecordOp::Insert) => GlobalOp::Insert,
            Group1Op::Record(RecordOp::Modify | RecordOp::ModifyAll) => GlobalOp::Modify,
            Group1Op::Record(RecordOp::Rename) => GlobalOp::Rename,
            _ => return true,
        };
        self.table(rec).is_ok_and(|t| self.global_known_off(&t, global))
    }

    /// Another variable's SetFilter or SetRange on `field`, already applied to `rec`: the table's set takes `rec`'s group 1
    /// filters of that field and keeps the others. An entry that loses its last filter stays, so that a variable that
    /// still holds an old filter goes on reading the table's set.
    pub(super) fn merge_field(&mut self, rec: &Rec, table: u32, field: usize) {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GroupOneFilterFormsOtherVariable);
        let new: Vec<FieldFilter> = (rec.borrow().filters.iter())
            .filter(|f| f.group == 1 && f.field == field)
            .cloned()
            .collect();
        let Some(mut filters) = self
            .global_group1
            .filters
            .by_table
            .get(&table)
            .map(|e| e.filters.clone())
        else {
            return;
        };
        filters.retain(|f| f.field != field);
        filters.extend(new);
        let worker = self.worker_reads(rec, &filters, Some(VarKind::Record));
        if let Some(e) = self.global_group1.filters.by_table.get_mut(&table) {
            e.signature = signature_of(&filters);
            e.filters = filters;
            e.worker = worker;
            e.find_set_readers.clear();
            e.stale_holders = true;
        }
    }
}

/// The calls the probes measured over a set another variable holds, by the kind of variable that reads; `group`: the
/// reader's current filter group; `args`: the number of arguments (RECFG1OtherVariable.Codeunit.al `FormCell`, reads 1 to
/// 16, and corpus PR 2583).
fn forms_call(reader: VarKind, op: Group1Op, group: i32, args: usize) -> bool {
    use RecordOp::*;
    use VarKind::*;
    match (reader, op, group, args) {
        // The view readers, in group 0 and by a reader that stands in group 1.
        (Record, Group1Op::Record(Count | IsEmpty | FindFirst | FindLast | FindSet | Next), 0 | 1, 0) => true,
        // Init, Clear and Reset leave the set, also by a reader that stands in group 1.
        (Record, Group1Op::Record(Init | Clear | Reset), 0 | 1, 0) => true,
        // The writes, with and without their trigger arguments. Rename: a one-field primary key.
        (Record, Group1Op::Record(Insert), 0 | 1, 0..=2) => true,
        (Record, Group1Op::Record(Modify | Delete | DeleteAll), 0 | 1, 0..=1) => true,
        (Record, Group1Op::Record(ModifyAll), 0 | 1, 2..=3) => true,
        (Record, Group1Op::Record(Rename), 0 | 1, 1) => true,
        // Get does not read the set.
        (Record, Group1Op::Record(Get), 0 | 1, 1) => true,
        // CopyFilters replaces the target's filters and filter group, whatever group the target stands in (corpus PR 2583).
        (Record, Group1Op::Record(CopyFilters), 0..=2, 1) => true,
        // GetFilters, GetFilter and HasFilter show the reader's current group: in group 1 the set, else its own.
        (Record, Group1Op::Record(GetFilters | HasFilter), 0..=2, 0) => true,
        (Record, Group1Op::Record(GetFilter), 0 | 1, 1) => true,
        // The reader's own filter in group 0. The call writes the reader's filter and reads no row.
        (Record, Group1Op::Record(SetRange), 0, 1..=3) | (Record, Group1Op::Record(SetFilter), 0, 2..) => true,
        // Read 16: a temporary Record's Count and FindSet loop.
        (TemporaryRecord, Group1Op::Record(Count | FindSet | Next), 0, 0) => true,
        // Read 15: a RecordRef's Count, its GetFilters in group 1, and Close.
        (RecordRef, Group1Op::RecordRef("Count" | "Close"), 0, 0) => true,
        (RecordRef, Group1Op::RecordRef("GetFilters"), 1, 0) => true,
        _ => false,
    }
}
