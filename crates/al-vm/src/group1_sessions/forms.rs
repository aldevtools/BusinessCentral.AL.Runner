//! A group 1 entry in one of the filter forms of corpus PR 2446 (merged, not in the pinned corpus yet; assumption
//! `group-one-filter-forms-other-variable`): what another variable of the table reads of it, and how it takes it back.
//!
//! The probe (tests/al-language/datatypes/record/filtergroup/RECFG1OtherVariable.Codeunit.al, the 15 tests
//! `Group1_*_OtherVariableReads` of codeunit 97452, table 67487) sets the entry with a Record variable of a procedure that
//! has returned (`FormSetGroup1`), in 15 filter forms, and reads through a new variable 16 ways (`FormCell`). Business
//! Central holds the filter for the table: every variable, RecordRef and temporary record reads its rows through it
//! together with its own filters; Init, Clear and Reset leave it; Get, Insert and Modify do not read it; GetFilters shows
//! it in group 1 only; a filter on a FlowFilter field hides no row. The reader gets the entry's filters for the one call
//! ([`Session::with_group1`]); they are never copied into the variable. Every other entry form, reader state and call
//! keeps main's answer (`group1_use`). Corpus PR 2583 (`Group1_BooleanSetRange_ReaderOwnFiltersAndTakeBack`) adds the
//! reader's own SetFilter and SetRange in group 0, its GetFilter there, and the take-back of a field without a filter.
//! Entry: [`Session::forms_read`] (by `group1_use`), [`Session::entry_forms_measured`] and
//! [`Session::take_back_field`] (by `set_global_group_filter`).

use super::*;

impl Session {
    /// The entry forms corpus PR 2446 measured (RECFG1OtherVariable.Codeunit.al `FormSetGroup1`, table 67487): set by a
    /// Record variable outside the install session places of [`Group1InstallShape`]; one filter or more, each on a field
    /// outside the primary key, of type Integer, Boolean, Option, Enum, Code or Date, stored or a FlowFilter field. The
    /// filter text is the filter engine's (SetRange of one value and from..to, SetFilter with `|`, `<>..&<>..` and a
    /// wildcard are the measured ones); the gate reads the field, not the text.
    pub(super) fn entry_forms_measured(&self, rec: &Rec, e: &Entry) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let Some(schema) = self.engine.program.objects[t.object as usize].table.as_ref() else {
            return false;
        };
        // An entry set in the measured places of an app's install session ([`Group1InstallShape`]) keeps main's answer:
        // the probe sets its entries in the test session, and install code runs before every test.
        e.setter == Some(VarKind::Record)
            && e.ends == Ends::Never
            && !e.filters.is_empty()
            && e.filters.iter().all(|f| {
                let measured_type = t.fields.get(f.field).is_some_and(|d| {
                    matches!(
                        d.ty,
                        RtType::Integer
                            | RtType::Boolean
                            | RtType::Option(_)
                            | RtType::Enum(_)
                            | RtType::Code(_)
                            | RtType::Date
                    ) && (d.stored || schema.fields.get(f.field).is_some_and(|s| s.flow_filter))
                });
                measured_type && outside_key(&t, f.field)
            })
    }

    /// A call of corpus PR 2446 (assumption `group-one-filter-forms-other-variable`) on a variable that holds no group 1
    /// filter, while an entry in a form of [`Self::entry_forms_measured`] is in group 1: the reader's
    /// own filters are all in group 0 (`setrange tag 1..3`, `copyfilters`), its order is the measured one
    /// ([`reader_order_measured`]), and a write runs no code ([`Self::shared_write_runs_no_code`]).
    pub(super) fn forms_read(&self, rec: &Rec, e: &Entry, op: Group1Op, args: &[Value]) -> bool {
        let (reader, group, own_in_group_0, order) = {
            let r = rec.borrow();
            (
                VarKind::of(matches!(op, Group1Op::Record(_)), r.temporary),
                r.filter_group,
                r.filters.iter().all(|f| f.group == 0),
                reader_order_measured(&r),
            )
        };
        // CopyFilters from a record that holds no group 1 filter (`Source` of the `copyfilters` cell).
        let source_measured = match (op, args) {
            (Group1Op::Record(RecordOp::CopyFilters), [Value::Record(src)]) => {
                group1_signature(&src.borrow()).is_empty()
            }
            (Group1Op::Record(RecordOp::CopyFilters), _) => false,
            _ => true,
        };
        own_in_group_0
            && order
            && source_measured
            && reader.is_some_and(|r| forms_call(r, op, group, args.len()))
            && self.entry_forms_measured(rec, e)
            && self.shared_write_runs_no_code(rec, op)
    }

    /// SetRange(Field) in group 1 by a Record variable that holds no group 1 filter (`FormTakeBack`): the entry loses the
    /// filter of that field and keeps the others (a field without a filter there: corpus PR 2583); an entry that loses its
    /// last filter stays as taken back, as after [`Group1Set::ClearByAnother`].
    pub(super) fn take_back_field(&mut self, table: u32, field: usize) {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GroupOneFilterFormsOtherVariable);
        if let Some(e) = self.global_group1.filters.by_table.get_mut(&table) {
            e.filters.retain(|f| f.field != field);
            e.signature = signature_of(&e.filters);
            e.find_set_readers.clear();
        }
    }
}

/// The calls corpus PR 2446 measured (RECFG1OtherVariable.Codeunit.al `FormCell`, reads 1 to 16) after a Record setter, by
/// the kind of variable that reads; `group`: the reader's current filter group; `args`: the number of arguments.
fn forms_call(reader: VarKind, op: Group1Op, group: i32, args: usize) -> bool {
    use RecordOp::*;
    use VarKind::*;
    match (reader, op, group, args) {
        // Reads 1 to 4, 6 to 8, 10 to 13: the view readers Count, IsEmpty, FindFirst, FindLast, FindSet with its Next and
        // DeleteAll; Init, Clear and Reset, which leave the entry; Insert and Modify, which do not read it; GetFilters.
        (
            Record,
            Group1Op::Record(
                Count | IsEmpty | FindFirst | FindLast | FindSet | Next | DeleteAll | Init | Clear | Reset | Insert
                | Modify | GetFilters,
            ),
            0,
            0,
        ) => true,
        // Reads 5 and 11: Get does not read the entry. Read 14: CopyFilters.
        (Record, Group1Op::Record(Get | CopyFilters), 0, 1) => true,
        // Read 13: GetFilters and GetFilter(Field) in group 1 show the entry. In group 0 GetFilter reads the reader's own
        // filters (corpus PR 2583).
        (Record, Group1Op::Record(GetFilters), 1, 0) | (Record, Group1Op::Record(GetFilter), 0 | 1, 1) => true,
        // Reads 9 and 14 and corpus PR 2583: the reader's own filter in group 0. The call writes the reader's filter and
        // reads no row.
        (Record, Group1Op::Record(SetRange), 0, 1..=3) | (Record, Group1Op::Record(SetFilter), 0, 2..) => true,
        // Read 16: a temporary Record's Count and FindSet loop.
        (TemporaryRecord, Group1Op::Record(Count | FindSet | Next), 0, 0) => true,
        // Read 15: a RecordRef's Count, its GetFilters in group 1, and Close.
        (RecordRef, Group1Op::RecordRef("Count" | "Close"), 0, 0) => true,
        (RecordRef, Group1Op::RecordRef("GetFilters"), 1, 0) => true,
        _ => false,
    }
}
