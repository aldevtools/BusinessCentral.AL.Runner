//! A list or card handed a record whose OnOpenPage then moves Rec (al-runner issues 6924 and 11561).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// The record page `st` opens on, of the `record` it is handed: SetRecord hands a Card neither the filters of its record
    /// nor its SetCurrentKey on a declared key (cells {S,ST,TT}*_rf1_* and *_rk2_* of corpus PR 2701: OnOpenPage counts every
    /// row and FindLast follows the primary key), so the page takes a copy without them. Another sorting is not measured and
    /// stays ([`Self::sorted_by_declared_key`]). For another page type, a record of Page.Run and a view of SetTableView the
    /// record stays as it is.
    ///
    /// A read of Rec's view then marks the assumption (`RecordState::view_assumptions`; the reads outside record methods through
    /// [`Self::mark_handed_view_read`]), and so does a row the filters would hide ([`Self::mark_row_the_view_hid`]).
    pub(super) fn card_record_without_its_view(&self, st: &St, record: Option<Rec>) -> Option<Rec> {
        if !self.is_card(st) || !self.has_source(st) {
            return record;
        }
        let r = record?;
        let by_set_record = {
            let s = st.borrow();
            !s.set_view
                && !s.variable_runs.record_of_lookup_ok
                && s.set_record.as_ref().is_some_and(|given| Rc::ptr_eq(given, &r))
        };
        let rec = self.page_rec(st);
        let marks = &mut rec.borrow_mut().view_assumptions;
        let sorted = Self::sorted_by_declared_key(&r.borrow());
        if !by_set_record || (r.borrow().filters.is_empty() && !sorted) {
            marks.remove(&Assumption::CardOpensOnHandedRecord);
            return Some(r);
        }
        marks.insert(Assumption::CardOpensOnHandedRecord);
        let mut row = r.borrow().clone();
        row.filters.clear();
        if sorted {
            row.key = 0;
        }
        Some(Rc::new(RefCell::new(row)))
    }

    /// Whether `r` runs ascending in a declared key other than its primary key: SetCurrentKey alone, as cells *_rk2_* of corpus
    /// PR 2701 measure it. Not an order of fields without a key, Ascending(false) or SetAscending(Field, false).
    fn sorted_by_declared_key(r: &RecordState) -> bool {
        r.key != 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0
    }

    /// After OnOpenPage: a Card whose Rec took no filters of the record it was handed shows the row of that record although
    /// the filters hide it, which marks the assumption.
    fn mark_row_the_view_hid(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let given = st.borrow().set_record.clone();
        let Some(given) = given.filter(|_| Self::took_no_view(&rec)) else {
            return Ok(());
        };
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().fields = given.borrow().fields.clone();
        probe.borrow_mut().filters = given.borrow().filters.clone();
        let Some(row) = self.stored_row(&probe)? else {
            return Ok(());
        };
        let table = self.table(&probe)?;
        if !self.row_passes(&probe, &table, &row)? {
            assume(Assumption::CardOpensOnHandedRecord);
        }
        Ok(())
    }

    /// Whether `r` has no filter and the order of its primary key.
    pub(in crate::pages) fn has_no_view(r: &RecordState) -> bool {
        r.filters.is_empty() && r.key == 0 && r.ascending && r.adhoc.is_none() && r.field_descending == 0
    }

    /// Whether `rec`, the Rec of a page, did not take the whole view of the record it was handed
    /// ([`Self::card_record_without_its_view`]).
    pub(in crate::pages) fn took_no_view(rec: &Rec) -> bool {
        rec.borrow()
            .view_assumptions
            .contains(&Assumption::CardOpensOnHandedRecord)
    }

    /// A TestPage's filter call and the filter values of a new row (`filter_stamps`) read Rec's filters without a record
    /// method: they mark a Card's Rec that did not take the whole view of the record it was handed
    /// ([`Self::card_record_without_its_view`]).
    pub(in crate::pages) fn mark_handed_view_read(rec: &Rec) {
        if Self::took_no_view(rec) {
            assume(Assumption::CardOpensOnHandedRecord);
        }
    }

    /// Rec as it stands when OnOpenPage starts (a page with a source table).
    pub(super) fn rec_before_open(&mut self, st: &St) -> Option<Rec> {
        self.has_source(st)
            .then(|| Rc::new(RefCell::new(self.page_rec(st).borrow().clone())))
    }

    /// After OnOpenPage of a page: Rec as it stood before, and whether OnOpenPage left it on another primary key.
    pub(super) fn note_rec_before_open(&mut self, st: &St, before: Option<Rec>) -> Result<(), Signal> {
        let moved = match &before {
            Some(before) => !Self::same_key(&self.row_key(before)?, &self.row_key(&self.page_rec(st))?),
            None => false,
        };
        let mut s = st.borrow_mut();
        s.rec_before_onopenpage = before;
        s.rec_moved_from_before_onopenpage = moved;
        Ok(())
    }

    /// A list run with Page.Run(Id, Rec), whose OnOpenPage moved Rec (Get, directly or through a table procedure that hands Rec to a
    /// codeunit), opens on the row OnOpenPage left Rec on, as a list opened without a record does (`rec_moved_by_onopenpage`),
    /// and on the nearest row of the view when that row is outside the view (corpus
    /// corpus:"LT OG Get Chain Tests"/Og_List_PageRun_Mode1 `open log F:;O:C;R:C;R:D;R:C;R:B;R:A;R:C;R:C;C:C;`,
    /// Og_List_PageRunNoBD_Mode1 No. B..D, Og_List_PageRunNoAB_Mode1 `B` for C outside A..B, Og_List_PageRunNameNotBravo_Mode1 `D`
    /// for C outside Name <> bravo, the same with Mode2 and for the extended and the sorted list). Not
    /// run modally, not in lookup mode, without OnNextRecord, over a database table; anything else keeps the open it had.
    pub(super) fn handed_rec_list_opens_on_moved_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let shape = {
            let s = st.borrow();
            s.rec_moved_from_before_onopenpage && !s.modal && !s.lookup && s.host.is_none()
        };
        if !shape || !self.is_list(st) || self.declares(st, "onnextrecord") || rec.borrow().temporary {
            return Ok(false);
        }
        if self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        // In a key other than the primary key (the sorted list, `SourceTableView = sorting(Name) order(descending)`) the row of
        // Rec's primary key is read first, as for a list opened without a record (Og_ViewList_PageRun_Mode1
        // `F:;O:C;R:C;R:C;R:D;R:C;R:B;R:A;R:C;R:C;R:C;C:C;`).
        self.read_rec_in_its_key(st)?;
        Ok(true)
    }

    /// A card given a record or a view opens from the row Rec stood on when OnOpenPage started (K), whatever OnOpenPage did
    /// to Rec: on K's row where the view OnOpenPage left shows it, else `=><` from K (`Some(true)`: the caller finds from Rec).
    /// Only where the source has a row with K's primary key, in the view or not; else OnOpenPage's Rec stays (`None`). A view
    /// gives no row, so K is blank then. Run modally over any source, or with Page.Run over a stored one: cells
    /// {S,ST,TT}{0,1}{L,F,N}_* of corpus PR 2701. `=><` starts from K's own values over a stored source (S0N_kf_mm) and from the
    /// row's over a temporary one (ST0N_kf_mm). A Run over a temporary source that shows the form a RunModal left follows
    /// the same rule on Business Central (ST0L_v_mr, TT1L_rf1_mr) and is not served: it refuses where the rule would change
    /// the row, as every such Run did before. Lookup mode, a part, a trapped page, an action's run, marks and the find and
    /// next triggers are not measured and keep the open they had.
    pub(super) fn card_opens_from_row_before_open(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        self.mark_row_the_view_hid(st)?;
        let rec = self.page_rec(st);
        let (before, moved, served) = {
            let s = st.borrow();
            let served = s.modal || !rec.borrow().temporary;
            let run = s.host.is_none() && !s.lookup && !s.caught_by_trap;
            let run = run && (served || s.variable_runs.run_shows_kept_form);
            let before = s.rec_before_onopenpage.clone().filter(|_| run);
            (before, s.rec_moved_from_before_onopenpage, served)
        };
        let Some(before) = before else {
            return Ok(None);
        };
        let card = matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Card)
        );
        // Unmoved and in the primary key the open reads the same row without this rule.
        let same_as_main = !moved && rec.borrow().key == 0;
        if !card
            || same_as_main
            || rec.borrow().marked_only
            || self.pages.lenient_bind
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
        {
            return Ok(None);
        }
        let from = Rc::new(RefCell::new(rec.borrow().clone()));
        from.borrow_mut().fields = before.borrow().fields.clone();
        let Some(row) = self.stored_row(&from)? else {
            return Ok(None);
        };
        let table = self.table(&rec)?;
        let shown = self.row_passes(&rec, &table, &row)?;
        if !moved && shown {
            return Ok(None);
        }
        if !served {
            return al_builtins::native::unsupported(crate::pages::platform_close::OTHER_KIND_RUN);
        }
        let own_values = !shown && !rec.borrow().temporary;
        let mut fields = from.borrow().fields.clone();
        if !own_values {
            for (field, value) in row.into_iter().enumerate() {
                fields[field] = value;
            }
        }
        if !shown && self.finds_row_of_rec(&rec, &fields)? {
            return Ok(None);
        }
        assume(Assumption::CardOpensOnHandedRecord);
        rec.borrow_mut().fields = fields;
        Ok(Some(!shown))
    }

    /// Whether `=><` from `fields` in the view of `rec` finds the row `rec` stands on. The open main had shows that row, so
    /// [`Self::card_opens_from_row_before_open`] then keeps it, without the assumption: an OnOpenPage that filters the handed
    /// row away and reads another one (corpus:"TPARPR Tests"/PageRunTargetMovingItsRecAndTheCallersRecord and
    /// PageRunModalTargetMovingItsRecAndTheCallersRecord run it; they do not read the row shown).
    fn finds_row_of_rec(&mut self, rec: &Rec, fields: &[Value]) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        {
            let mut p = probe.borrow_mut();
            p.fields.clone_from_slice(fields);
            p.view_assumptions.remove(&Assumption::CardOpensOnHandedRecord);
        }
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=><".to_string().into())])?;
        Ok(matches!(found, Value::Boolean(true)) && Self::same_key(&self.row_key(&probe)?, &self.row_key(rec)?))
    }
}
