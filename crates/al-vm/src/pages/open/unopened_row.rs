//! What the Rec of a Page variable holds before its first run: the values SetRecord handed it and the filters SetTableView
//! gave. The fields that hold another value than before on assumption `page-var-setrecord-after-tableview` are marked on Rec
//! itself (`RecordState::buffer_assumption`), so every read of them flags the test, whatever code reads; the mark ends where
//! another row fills Rec (`records/handed_back.rs`) and when the page opens.

use super::*;
use al_builtins::assumptions::Assumption;
use al_builtins::marks::Transfer;
use al_builtins::record_fields::Fields;
use al_builtins::value::{BufferAssumption, FieldSet, RecordState};
use al_ir::PageType;

const UNDER: Assumption = Assumption::PageVarSetRecordAfterTableview;

/// The record the last SetRecord before the first run handed the page's Rec.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub(in crate::pages) enum UnopenedFill {
    /// A record of its own table, or none.
    #[default]
    OwnTable,
    /// A record of another table, whose values Rec took.
    OtherTable,
    /// A record of another table, which Rec did not take (`slots_measured`, or two fields at one place differ in type): Rec is
    /// not BC's.
    NotTaken,
}

/// What `CurrPage.Update` saved under the assumption before the first run. No later SetRecord ends it: no cell measures a save
/// after an insert, or an insert after a modify.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub(in crate::pages) enum UnopenedSave {
    #[default]
    None,
    Modified,
    Inserted,
}

/// What the calls before the first run did to the page's Rec.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub(in crate::pages) struct Unopened {
    pub(in crate::pages) fill: UnopenedFill,
    pub(in crate::pages) saved: UnopenedSave,
}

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
                self.seed_from_other_table(st, &rec, &given);
            }
            return;
        }
        let given = given.borrow();
        let mut rec = rec.borrow_mut();
        if view {
            rec.filters = given.filters.clone();
        } else {
            st.borrow_mut().unopened.fill = UnopenedFill::OwnTable;
            rec.take_buffer(&given, Transfer::PageRun);
            Self::end_mark(&mut rec);
        }
    }

    /// `SetRecord` with a record of another table: slot n of Rec (`slots`) takes the value of the other table's slot n, whatever
    /// the field numbers, names and the length of a text, and Rec keeps its filters (al-runner issue 12825). A slot the other
    /// table does not have holds the field's own initial value; a FlowField there raises from the 29 series on
    /// (`past_source_end`). Between a stored and a not stored slot the 27 and 28 series copy, the 29 series gives the field's
    /// initial value. BC converts a value between two types or raises on the read, so Rec takes nothing with a pair of two types.
    fn seed_from_other_table(&mut self, st: &St, rec: &Rec, given: &Rec) {
        let (table, other) = (rec.borrow().table as usize, given.borrow().table as usize);
        let strict = al_builtins::assumptions::inherited_in(
            self.engine.target.as_ref(),
            al_version::other_table_slots_strict(self.engine.target.as_ref()),
        );
        let written = self.holds_written_value(given);
        let (to, from) = (self.slots(table), self.slots(other));
        let stored =
            |table: usize, pos: usize| self.engine.tables[table].as_ref().is_some_and(|t| t.fields[pos].stored);
        let copied: Vec<(usize, usize)> = (to.iter().copied().zip(from.iter().copied()))
            .filter(|&(t, f)| !strict || stored(table, t) == stored(other, f))
            .collect();
        let one_type = copied
            .iter()
            .all(|&(t, f)| self.slots_of_one_type((table, t), (other, f)));
        let declared = self.engine.program.objects[table].table.as_ref().expect("table");
        let flow_past_end: Vec<usize> = (to.iter().copied().skip(from.len()))
            .filter(|&t| !stored(table, t) && !declared.fields[t].flow_filter)
            .collect();
        // A record nobody wrote is measured only over a blank Rec whose slots all exist there. Where `strict` is off
        // nothing is past the end of a written record, but a FlowField there still keeps a blank one from counting.
        let blank_over_blank =
            flow_past_end.is_empty() && Self::same_values(&rec.borrow().fields, &self.initial_fields(table));
        let past_end = if strict { flow_past_end } else { Vec::new() };
        if !(one_type && self.slots_measured(table, given) && (written || blank_over_blank)) {
            st.borrow_mut().unopened.fill = UnopenedFill::NotTaken;
            // An earlier record that Rec took on the assumption leaves too: Rec is as if SetRecord had never filled it.
            if Self::holds_assumed_rec(rec) {
                let mut rec = rec.borrow_mut();
                let own = Self::own_values(st, &rec);
                Self::hold_fields(&mut rec, own);
                Self::end_mark(&mut rec);
            }
            return;
        }
        // A record nobody wrote hands over no value: Rec stays a blank record of its own table, which `CurrPage.Update` saves
        // once the page writes a field (al-runner issue 12825).
        let copied = if written { copied } else { Vec::new() };
        st.borrow_mut().unopened.fill = if written {
            UnopenedFill::OtherTable
        } else {
            UnopenedFill::OwnTable
        };
        let mut fields = self.initial_fields(table);
        for (to, from) in copied {
            fields[to] = given.borrow().fields[from].clone();
        }
        let mut rec = rec.borrow_mut();
        Self::keep_own_values(st, &rec);
        Self::mark_changed(&mut rec, &fields);
        Self::hold_fields(&mut rec, fields);
        BufferAssumption::set_past_end(&mut rec.buffer_assumption, UNDER, FieldSet::Of(past_end));
    }

    /// `rec` holds `fields`, which are no row of its table.
    fn hold_fields(rec: &mut RecordState, fields: impl Into<Fields>) {
        rec.fields = fields.into();
        rec.holds_own_insert = false;
        rec.row_id = None;
        rec.value_marks = Default::default();
    }

    /// The values of `rec` without those a record taken on the assumption gave: blank, or what the page's own code wrote
    /// before or after it.
    fn own_values(st: &St, rec: &RecordState) -> Vec<Value> {
        match &st.borrow().unopened_own {
            Some(own) => Self::fields_page_code_wrote(rec, own),
            None => rec.fields.to_vec(),
        }
    }

    /// Notes the own values of `rec` before it takes another record on the assumption.
    fn keep_own_values(st: &St, rec: &RecordState) {
        let own = Self::own_values(st, rec);
        st.borrow_mut().unopened_own = Some(own);
    }

    /// Whether the cells measured the slots of `given` and of the page's table: neither table has FlowFields and FlowFilters
    /// together, whose order among the slots is unknown, and no FlowFilter of `given` holds a filter.
    fn slots_measured(&self, table: usize, given: &Rec) -> bool {
        let given = given.borrow();
        let fields = |table: usize| {
            let declared = self.engine.program.objects[table].table.as_ref();
            declared.expect("table").fields.as_slice()
        };
        let one_kind = |table: usize| {
            let stored = self.engine.tables[table].as_ref().expect("table");
            let is_filter = |pos: &usize| fields(table)[*pos].flow_filter;
            let unstored = self.slots(table).into_iter().filter(|&pos| !stored.fields[pos].stored);
            let (filters, flow_fields): (Vec<_>, Vec<_>) = unstored.partition(is_filter);
            filters.is_empty() || flow_fields.is_empty()
        };
        let other = given.table as usize;
        let filtered = (given.filters.iter()).any(|f| fields(other).get(f.field).is_some_and(|f| f.flow_filter));
        one_kind(table) && one_kind(other) && !filtered
    }

    /// Whether code gave `rec` a value: a field written, a row inserted or read, or another record copied in. A value that
    /// differs from the initial one counts too, whoever wrote it.
    fn holds_written_value(&mut self, rec: &Rec) -> bool {
        let r = rec.borrow();
        r.assigned
            || r.inserted
            || r.fields_from_other
            || r.copied_in
            || r.row_id.is_some()
            || !Self::same_values(&r.fields, &self.initial_fields(r.table as usize))
    }

    /// `SetTableView` with a record of another table raises, and its filters stay on a Rec that had none (al-runner issue
    /// 12825). Only where the page's table has a field of the same number and type for each; else Rec's filters stand as they were.
    pub(in crate::pages) fn keep_view_of_other_table(&self, rec: &Rec, given: &Rec) {
        let (table, other) = (rec.borrow().table as usize, given.borrow().table as usize);
        let own_field = |pos: usize| {
            let id = self.engine.tables[other].as_ref()?.fields[pos].id;
            let own = self.engine.tables[table].as_ref()?.fields.iter();
            let to = own.map(|f| f.id).position(|own_id| own_id == id)?;
            self.slots_of_one_type((table, to), (other, pos)).then_some(to)
        };
        let filters: Option<Vec<_>> = (given.borrow().filters.iter())
            .map(|f| {
                let mut f = f.clone();
                f.field = own_field(f.field)?;
                Some(f)
            })
            .collect();
        let mut rec = rec.borrow_mut();
        if let Some(filters) = filters.filter(|_| rec.filters.is_empty()) {
            rec.filters = filters.into();
        }
    }

    /// The slots of a table's record buffer, as positions of its fields: the stored fields in order, then the FlowFields and
    /// FlowFilters in order. The platform's own fields are none.
    fn slots(&self, table: usize) -> Vec<usize> {
        let fields = self.engine.tables[table]
            .iter()
            .flat_map(|t| t.fields.iter().enumerate());
        let (mut stored, others): (Vec<_>, Vec<_>) = fields
            .filter(|(_, f)| f.id < 2_000_000_000)
            .partition(|(_, f)| f.stored);
        stored.extend(others);
        stored.into_iter().map(|(pos, _)| pos).collect()
    }

    /// Whether two fields, each as its table and position, have one type: Option and Enum count as one.
    fn slots_of_one_type(&self, a: (usize, usize), b: (usize, usize)) -> bool {
        use al_builtins::value::RtType;
        let ty = |(table, pos): (usize, usize)| self.engine.tables[table].as_ref().map(|t| &t.fields[pos].ty);
        let (Some(a), Some(b)) = (ty(a), ty(b)) else {
            return false;
        };
        let choice = |t: &RtType| matches!(t, RtType::Option(_) | RtType::Enum(_));
        (choice(a) && choice(b)) || std::mem::discriminant(a) == std::mem::discriminant(b)
    }

    /// GetRecord or `:=` put the buffer marked `of_src` into `dst`: a field whose read raises there raises on `dst` too.
    pub(crate) fn carry_past_end(dst: &mut RecordState, of_src: Option<BufferAssumption>) {
        if let Some(mark) = of_src.filter(|m| m.under == UNDER) {
            BufferAssumption::set_past_end(&mut dst.buffer_assumption, UNDER, mark.past_end);
        }
    }

    /// A read or write of field `pos` of `rec` that BC ends with its index error. A write to another field does not end it.
    pub(crate) fn past_source_end(rec: &Rec, pos: usize) -> Result<(), Signal> {
        let raises = (rec.borrow().buffer_assumption.as_ref()).and_then(|m| m.raises(pos));
        let Some(under) = raises else {
            return Ok(());
        };
        al_builtins::assumptions::assume(under);
        let (message, code) = al_ir::INDEX_OUTSIDE_ARRAY;
        Err(crate::transactions::al_error_code(message, code))
    }

    /// Code wrote field `pos` of `rec`: it holds that value and no longer the one SetRecord gave.
    pub(crate) fn end_field_mark(rec: &mut RecordState, pos: usize) {
        if let Some(mark) = rec.buffer_assumption.as_mut().filter(|m| m.under == UNDER) {
            mark.fields.remove(pos);
        }
    }

    /// The values of `rec` without those SetRecord gave, which are `initial` instead: what the page's own code wrote.
    pub(in crate::pages) fn fields_page_code_wrote(rec: &RecordState, initial: &[Value]) -> Vec<Value> {
        let given = |pos| (rec.buffer_assumption.as_ref()).is_some_and(|m| m.under == UNDER && m.fields.contains(pos));
        let values = rec.fields.iter().zip(initial).enumerate();
        values
            .map(|(pos, (v, blank))| if given(pos) { blank } else { v }.clone())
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
                return self.seed_from_other_table(st, &rec, &given);
            }
            st.borrow_mut().unopened.fill = UnopenedFill::OwnTable;
            let (mut rec, given) = (rec.borrow_mut(), given.borrow());
            Self::keep_own_values(st, &rec);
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
            && self.unopened_row_measured(st)
            && !st.borrow().cleared_by_error
            && st.borrow().unopened.fill != UnopenedFill::NotTaken
    }

    /// Builds the page for the first SetTableView or GetRecord on a Page variable that never ran. On a Card an OnInit that
    /// raises leaves the page unbuilt, so the next of these two calls runs it again
    /// (corpus-pr3256:"LT NVV Tests"/OnInitRaises_GetRecordTwice, corpus-pr3256:"LT NVV Tests"/OnInitRaises_SetTableViewThenGetRecord).
    /// After any other call, and on any other page type, the page stays as the raise left it.
    pub(in crate::pages) fn construct_unopened(&mut self, st: &St) -> Result<(), Signal> {
        let card = self.is_unopened_card(st);
        let built = self.construct_page(st).map(|_| ());
        if card && built.is_err() {
            let mut s = st.borrow_mut();
            (s.instance, s.inited) = (None, false);
            s.ext_instances.clear();
        }
        built
    }

    /// A Page variable that never ran, of a Card: the only page type of the cells for an OnInit that `SetTableView` runs, an
    /// OnInit that raises, and `SetTableView` with a record of another table (corpus-pr3256:"LT NVV Tests"/OnInit_AtSetTableView).
    pub(in crate::pages) fn is_unopened_card(&self, st: &St) -> bool {
        self.never_ran_page_var(st) && matches!(self.page_type(st), None | Some(PageType::Card))
    }

    /// Whether `SetTableView` with a record of table `other` raises on a Page variable that never ran. The error names both
    /// tables, and no cell has one with a Caption (corpus-pr3256:"LT NVV Tests"/OtherTableView_TheCall).
    pub(in crate::pages) fn unopened_view_raises(&self, st: &St, other: &Rec) -> bool {
        let other = other.borrow().table as usize;
        self.is_unopened_card(st)
            && (self.page_source_table(st))
                .is_some_and(|own| own != other && !self.has_caption(own) && !self.has_caption(other))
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
