//! What the Rec of a Page variable holds before its first run: the values SetRecord handed it and the filters SetTableView
//! gave. Owns the reads of it that pass the assumption `page-var-setrecord-after-tableview`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::BuiltinId;
use al_builtins::marks::Transfer;
use al_ir::{Expr, PageType, Place};

/// The `CurrPage` methods that read or store the page's row.
const CURR_PAGE_READS_ROW: [BuiltinId; 3] = [
    BuiltinId::must("Page.SaveRecord#1"),
    BuiltinId::must("Page.SetSelectionFilter#1"),
    BuiltinId::must("Page.Update#1"),
];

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
            rec.take_buffer(&given, Transfer::PageRun);
            st.borrow_mut().rec_row_assumed = false;
        }
    }

    /// `SetRecord` with a record of another table: Rec takes its values by position in the table, whatever the field numbers and
    /// the length of a text, a position the other table lacks is blank, and Rec keeps its filters (al-runner issue 12825).
    /// Where a position has another type, or the other table has more fields, Rec is the blank row, as before.
    fn seed_from_other_table(&mut self, st: &St, rec: &Rec, given: &Rec) {
        let (table, other) = (rec.borrow().table as usize, given.borrow().table as usize);
        let mut fields = self.initial_fields(table);
        let engine = self.engine.clone();
        let (Some(to), Some(from)) = (&engine.tables[table], &engine.tables[other]) else {
            return;
        };
        let own = |t: &al_data::TableDef| t.fields.iter().filter(|f| f.id < 2_000_000_000).count();
        let n = own(from);
        let same_type = |i: usize| {
            std::mem::discriminant(&from.fields[i].ty) == std::mem::discriminant(&to.fields[i].ty)
                && from.fields[i].stored
                && to.fields[i].stored
        };
        let served = n <= own(to) && (0..n).all(same_type);
        let mut rec = rec.borrow_mut();
        if served {
            let given = given.borrow();
            for i in 0..n {
                fields[i] = given.fields[i].clone();
            }
        }
        rec.fields = fields;
        rec.holds_own_insert = false;
        rec.row_id = None;
        rec.value_marks = Default::default();
        st.borrow_mut().rec_row_assumed = served;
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
            rec.borrow_mut().take_buffer(&given.borrow(), Transfer::PageRun);
            st.borrow_mut().rec_row_assumed = true;
        }
    }

    /// `GetRecord` of a Page variable that never ran hands back Rec as it stands, also without `SetRecord` or `SetTableView`
    /// before it (al-runner issue 12825). Not where an error cleared the variable, which no cell measures.
    pub(in crate::pages) fn hands_back_unopened_rec(&self, st: &St) -> bool {
        self.never_ran_page_var(st) && !st.borrow().cleared_by_error && self.unopened_row_measured(st)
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

    /// Before the run Rec still holds values it took on the assumption, or what page code made of them.
    pub(in crate::pages) fn holds_assumed_rec(&self, st: &St) -> bool {
        st.borrow().rec_row_assumed && self.never_ran_page_var(st)
    }

    /// Flags a call of routine `routine` of `object` (the page or one of its extensions) that can read that Rec.
    #[inline(never)]
    pub(crate) fn note_assumed_rec_call(&self, st: &St, object: usize, routine: usize) {
        if self.holds_assumed_rec(st) && self.can_read_rec(st, object, routine, &mut Vec::new()) {
            assume(Assumption::PageVarSetRecordAfterTableview);
        }
    }

    /// Whether the routine names Rec other than as the target of an assignment, calls a `CurrPage` method that reads the row, or
    /// calls a routine of the page or of its extensions that does. Code of another object reaches Rec only through an argument,
    /// which names it here, or through a call on the Page variable, which comes here itself.
    fn can_read_rec(&self, st: &St, object: usize, routine: usize, seen: &mut Vec<(usize, usize)>) -> bool {
        if seen.contains(&(object, routine)) {
            return false;
        }
        seen.push((object, routine));
        let page = st.borrow().object as usize;
        let rec = self.engine.program.objects[page].rec_slot;
        fn root(p: &Place) -> &Place {
            match p {
                Place::Index(inner, _) | Place::Field(inner, _) | Place::RecGlobal(inner, ..) => root(inner),
                p => p,
            }
        }
        let is_rec = |p: &Place| match root(p) {
            Place::Global(n) => object == page && Some(*n) == rec,
            Place::BaseGlobal(n) => Some(*n) == rec,
            _ => false,
        };
        let of_page = |o: usize| o == page || st.borrow().ext_instances.iter().any(|(e, _)| *e == o);
        let mut reads = false;
        let mut calls = Vec::new();
        let body = self.engine.program.objects[object].routines[routine].body.stmts();
        al_ir::types::for_each_expr_post(body, &mut |e| {
            match e {
                Expr::Load(p) => reads |= is_rec(p),
                Expr::Call { object, routine, .. } if of_page(*object) => calls.push((*object, *routine)),
                Expr::Builtin { id, .. } => reads |= CURR_PAGE_READS_ROW.contains(id),
                _ => {}
            }
            al_ir::types::expr_refs(e, &mut |p| reads |= is_rec(p));
        });
        reads || calls.into_iter().any(|(o, r)| self.can_read_rec(st, o, r, seen))
    }

    /// The Rec of a Page variable that never ran and the record it holds for the run, of any table.
    fn unopened_rec_and_given(&mut self, st: &St) -> Option<(Rec, Rec)> {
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
