//! What the Rec of a Page variable holds before its first run: the values SetRecord handed it and the filters SetTableView
//! gave. The fields that hold another value than before on assumption `page-var-setrecord-after-tableview` are marked on Rec
//! itself (`RecordState::buffer_assumption`), so every read of them flags the test, whatever code reads; the mark ends where
//! another row fills Rec (`records/handed_back.rs`) and when the page opens.

use super::*;
use al_builtins::assumptions::Assumption;
use al_builtins::marks::Transfer;
use al_builtins::value::{BufferAssumption, FieldSet, RecordState};
use al_ir::PageType;

const UNDER: Assumption = Assumption::PageVarSetRecordAfterTableview;

impl Session {
    /// The Rec of a Page variable that never ran holds what SetRecord and SetTableView handed it: its own procedures read the
    /// row SetRecord gave (corpus:"LT BL Unopened CurrPage"/SetRecord_Then_Update_List `[2] []`) and the
    /// filters SetTableView gave, on the blank row (corpus:"LT BL Unopened CurrPage"/SetTableView_Then_Update_Card `[0] [Id: 2]`).
    pub(in crate::pages) fn seed_unopened_rec(&mut self, st: &St) {
        let Some((rec, given)) = self.unopened_rec_and_given(st) else {
            return;
        };
        let same_table = rec.borrow().table == given.borrow().table;
        let view = st.borrow().set_view;
        if !same_table {
            if !view && self.unopened_row_measured(st) {
                self.seed_from_other_table(&rec, &given);
            }
            return;
        }
        let given = given.borrow();
        let mut rec = rec.borrow_mut();
        if view {
            rec.filters = given.filters.clone();
        } else {
            rec.take_buffer(&given, Transfer::PageRun);
            Self::end_mark(&mut rec);
        }
    }

    /// `SetRecord` with a record of another table: the n-th stored field of Rec takes the value of the other table's n-th
    /// stored field, whatever the field numbers, names and the length of a text, and Rec keeps its filters (al-runner issue
    /// 12825). Every other field is blank, as before: BC reads a slot of another type or of the platform there.
    fn seed_from_other_table(&mut self, rec: &Rec, given: &Rec) {
        let (table, other) = (rec.borrow().table as usize, given.borrow().table as usize);
        let mut fields = self.initial_fields(table);
        for (to, from) in self.fields_by_position(table, other) {
            fields[to] = given.borrow().fields[from].clone();
        }
        let mut rec = rec.borrow_mut();
        Self::mark_changed(&mut rec, &fields);
        rec.fields = fields;
        rec.holds_own_insert = false;
        rec.row_id = None;
        rec.value_marks = Default::default();
        if al_builtins::assumptions::inherited_in(
            self.engine.target.as_ref(),
            al_version::other_table_flow_field_read_raises(self.engine.target.as_ref()),
        ) {
            let past_end = self.flow_fields_past_end(table, other);
            BufferAssumption::set_past_end(&mut rec.buffer_assumption, UNDER, past_end);
        }
    }

    /// The FlowFields of `table` that stand after the last field of `other`, counting every field of each table. BC raises on
    /// a read of one from 29.0 (corpus pull request 3207, `LT PVQ Tests` FewerFields_FlowFieldBeyondThem_ByVersion).
    fn flow_fields_past_end(&self, table: usize, other: usize) -> FieldSet {
        let (Some(to), Some(from)) = (&self.engine.tables[table], &self.engine.tables[other]) else {
            return FieldSet::Of(Vec::new());
        };
        let own = |f: &al_data::FieldDef| f.id < 2_000_000_000;
        let end = from.fields.iter().filter(|f| own(f)).count();
        let fields = to.fields.iter().enumerate().filter(|(_, f)| own(f));
        let declared = self.engine.program.objects[table].table.as_ref().expect("table");
        // A field that is not stored is a FlowField or a FlowFilter.
        let past = fields
            .skip(end)
            .filter(|(i, f)| !f.stored && !declared.fields[*i].flow_filter);
        FieldSet::Of(past.map(|(i, _)| i).collect())
    }

    /// A page handed the buffer marked `of_src` to the record `dst`: a field whose read raises there raises on `dst` too.
    pub(in crate::pages) fn carry_past_end(dst: &Rec, of_src: Option<BufferAssumption>) {
        if let Some(mark) = of_src.filter(|m| m.under == UNDER) {
            BufferAssumption::set_past_end(&mut dst.borrow_mut().buffer_assumption, UNDER, mark.past_end);
        }
    }

    /// A read of field `pos` of `rec` that BC ends with its index error.
    pub(crate) fn past_source_end_read(rec: &Rec, pos: usize) -> Result<(), Signal> {
        let raises = (rec.borrow().buffer_assumption.as_ref()).and_then(|m| m.raises(pos));
        let Some(under) = raises else {
            return Ok(());
        };
        al_builtins::assumptions::assume(under);
        let (message, code) = al_ir::INDEX_OUTSIDE_ARRAY;
        Err(crate::transactions::al_error_code(message, code))
    }

    /// The fields of `table` and of `other` (positions in each) that stand at one place among the stored fields with one type,
    /// Option and Enum counted as one.
    fn fields_by_position(&self, table: usize, other: usize) -> Vec<(usize, usize)> {
        use al_builtins::value::RtType;
        let (Some(to), Some(from)) = (&self.engine.tables[table], &self.engine.tables[other]) else {
            return Vec::new();
        };
        let stored = |t: &al_data::TableDef| -> Vec<usize> {
            let own = t.fields.iter().enumerate();
            own.filter(|(_, f)| f.id < 2_000_000_000 && f.stored)
                .map(|(i, _)| i)
                .collect()
        };
        let one_type = |a: &RtType, b: &RtType| {
            let choice = |t: &RtType| matches!(t, RtType::Option(_) | RtType::Enum(_));
            (choice(a) && choice(b)) || std::mem::discriminant(a) == std::mem::discriminant(b)
        };
        let pairs = stored(to).into_iter().zip(stored(from));
        pairs
            .filter(|&(t, f)| one_type(&to.fields[t].ty, &from.fields[f].ty))
            .collect()
    }

    /// `SetRecord` after `SetTableView` on a Page variable that never ran: Rec takes the record's values and keeps its filters,
    /// also those the page's own code set (al-runner issue 12825). Temporary or not, for the record and for Rec, and whatever
    /// OnInit or a page procedure wrote to Rec before.
    pub(in crate::pages) fn seed_unopened_row(&mut self, st: &St) {
        if !self.unopened_row_measured(st) {
            return;
        }
        if let Some((rec, given)) = self.unopened_rec_and_given(st) {
            // The view was of another table too.
            if rec.borrow().table != given.borrow().table {
                return self.seed_from_other_table(&rec, &given);
            }
            let (mut rec, given) = (rec.borrow_mut(), given.borrow());
            Self::mark_changed(&mut rec, &given.fields);
            rec.take_buffer(&given, Transfer::PageRun);
        }
    }

    /// `new` goes into `rec`: the fields it changes hold the assumption's answer, beside those already marked. A field that
    /// keeps its value answers as without the assumption.
    fn mark_changed(rec: &mut RecordState, new: &[Value]) {
        let changed = Self::differing_fields(&rec.fields, new);
        BufferAssumption::mark(&mut rec.buffer_assumption, UNDER, changed);
        BufferAssumption::set_past_end(&mut rec.buffer_assumption, UNDER, FieldSet::Of(Vec::new()));
    }

    fn end_mark(rec: &mut RecordState) {
        rec.buffer_assumption.take_if(|m| m.under == UNDER);
    }

    /// The page opens: what its Rec holds from here on is the open's answer, not that of the variable before its run.
    pub(in crate::pages) fn end_assumed_rec(&self, st: &St) {
        if self.has_source(st) {
            Self::end_mark(&mut self.page_rec(st).borrow_mut());
        }
    }

    /// `GetRecord` of a Page variable that never ran hands back Rec as it stands, also without `SetRecord` or `SetTableView`
    /// before it (al-runner issue 12825). Not where an error cleared the variable, which no cell measures.
    pub(in crate::pages) fn hands_back_unopened_rec(&self, st: &St) -> bool {
        self.never_ran_page_var(st)
            && !st.borrow().cleared_by_error
            && self.unopened_row_measured(st)
            && !self.refused_for_missing_fields(st)
    }

    /// Rec holds a record of another table that gave some field no value, and its table has a Blob. BC raises a conversion or
    /// index exception when most of those fields are read, so GetRecord stays refused there, as it was. Over a table without a
    /// Blob it always answered, and now answers with the fields the record did give.
    fn refused_for_missing_fields(&self, st: &St) -> bool {
        self.unopened_rec_and_given(st).is_some_and(|(rec, given)| {
            let (own, other) = (rec.borrow().table as usize, given.borrow().table as usize);
            let Some(table) = self.engine.tables[own].as_ref().filter(|_| own != other) else {
                return false;
            };
            let fields = || table.fields.iter().filter(|f| f.id < 2_000_000_000);
            let blob = rec.borrow().fields.iter().any(|v| matches!(v, Value::Blob(_)));
            blob && self.fields_by_position(own, other).len() < fields().count()
        })
    }

    /// The page types the probe measured; a page of any other type keeps the blank row.
    fn unopened_row_measured(&self, st: &St) -> bool {
        match self.page_type(st) {
            None
            | Some(
                PageType::Card
                | PageType::List
                | PageType::Document
                | PageType::Worksheet
                | PageType::ListPlus
                | PageType::ConfirmationDialog
                | PageType::StandardDialog
                | PageType::NavigatePage,
            ) => true,
            Some(PageType::Other(t)) => matches!(t.as_str(), "listpart" | "cardpart" | "headlinepart"),
            Some(PageType::PromptDialog) => false,
        }
    }

    /// Rec still holds values it took on the assumption.
    pub(in crate::pages) fn holds_assumed_rec(rec: &Rec) -> bool {
        (rec.borrow().buffer_assumption.as_ref()).is_some_and(|m| m.under == UNDER)
    }

    /// The Rec of a Page variable that never ran and the record it holds for the run, of any table.
    fn unopened_rec_and_given(&self, st: &St) -> Option<(Rec, Rec)> {
        if !self.never_ran_page_var(st) {
            return None;
        }
        let (inst, given, object) = {
            let s = st.borrow();
            (s.instance.clone()?, s.set_record.clone()?, s.object as usize)
        };
        let slot = self.engine.program.objects[object].rec_slot?;
        let Value::Record(rec) = inst.borrow().globals[slot].clone() else {
            return None;
        };
        Some((rec, given))
    }
}
