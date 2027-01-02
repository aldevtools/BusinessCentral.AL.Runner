//! A list or card handed a record whose OnOpenPage then moves Rec (al-runner issues 6924 and 11561).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// Rec's primary key when OnOpenPage started, and the copy of its values where [`Session::rec_before_open`] keeps one.
pub(super) type RecBeforeOpen = (Vec<Value>, Option<Rec>);

impl Session {
    /// The record page `st` opens on, of the `record` it is handed: SetRecord hands a Card the field values of its record and
    /// nothing of its view, so the page takes a copy without filters (of any group), key, order and direction (cells
    /// S*_{fi,fo,k,kfi,kfo,ak,dk,d,da,g2,gf}_* of corpus PR 2701). For another page type, a record of Page.Run and a view of
    /// SetTableView the record stays as it is.
    ///
    /// A read of Rec's view then marks the assumption (`RecordState::view_assumptions`; the reads outside record methods through
    /// [`Self::mark_handed_view_read`]), and so does a row the filters would hide ([`Self::mark_row_the_view_hid`]).
    pub(super) fn record_without_its_view(&mut self, st: &St, record: Option<Rec>) -> Result<Option<Rec>, Signal> {
        if !self.has_source(st) {
            return Ok(record);
        }
        if !self.is_card(st) {
            return record.map(|r| self.list_record_the_filters_hide(st, r)).transpose();
        }
        let Some(r) = record else { return Ok(None) };
        let by_set_record = Self::given_by_set_record(st).is_some_and(|given| Rc::ptr_eq(&given, &r));
        let rec = self.page_rec(st);
        let marks = &mut rec.borrow_mut().view_assumptions;
        if !by_set_record || Self::has_no_view(&r.borrow()) {
            marks.remove(&Assumption::CardOpensOnHandedRecord);
            return Ok(Some(r));
        }
        marks.insert(Assumption::CardOpensOnHandedRecord);
        let mut row = r.borrow().working_copy();
        row.filters.clear();
        row.key = 0;
        row.adhoc = None;
        row.ascending = true;
        row.field_descending = 0;
        Ok(Some(Rc::new(RefCell::new(row))))
    }

    /// The record `r` that SetRecord gave a modal List, Worksheet or StandardDialog: the page takes none of its filters either (cells
    /// None_VR0 and None_VR1 of the matrix `record-after-close`, corpus PR 2804), so it shows the row where they hide it. Where they
    /// do not, the page still keeps them here and shows no row beside the filtered ones, unlike BC.
    fn list_record_the_filters_hide(&mut self, st: &St, r: Rec) -> Result<Rec, Signal> {
        let measured = {
            let s = st.borrow();
            let page_type = self.engine.object_facts[s.object as usize].page_type_lower();
            s.modal_run == ModalRun::Variable && matches!(page_type, "list" | "worksheet" | "standarddialog")
        };
        let given = Self::given_by_set_record(st).is_some_and(|given| Rc::ptr_eq(&given, &r));
        if !measured || !given || r.borrow().filters.is_empty() {
            return Ok(r);
        }
        let probe = Rc::new(RefCell::new(r.borrow().working_copy()));
        self.ret_used = true;
        let shown = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?;
        if matches!(shown, Value::Boolean(true)) || self.stored_row(&r)?.is_none() {
            return Ok(r);
        }
        let mut row = r.borrow().working_copy();
        row.filters.clear();
        assume(Assumption::ModalBuiltinOkCancelShapes);
        Ok(Rc::new(RefCell::new(row)))
    }

    /// The record SetRecord gave the Page variable that runs page `st`, also where a TestPage's Trap() took the page from the
    /// variable. `None` where SetTableView gave the view, and for the row a LookupOK left the variable.
    pub(in crate::pages) fn given_by_set_record(st: &St) -> Option<Rec> {
        let s = st.borrow();
        if s.caught_by_trap {
            return s
                .trapped_set_record
                .clone()
                .filter(|(_, alone)| *alone)
                .map(|(record, _)| record);
        }
        let view_or_kept = s.set_view || s.variable_runs.record_of_lookup_ok;
        s.set_record.clone().filter(|_| !view_or_kept)
    }

    /// Before OnOpenPage: Rec notes the fields the record of SetRecord filters, for [`Self::set_record_filters_overwritten`].
    pub(super) fn note_set_record_filters(&self, st: &St) {
        if let Some(given) = Self::given_by_set_record(st).filter(|_| self.has_source(st)) {
            let rec = self.page_rec(st);
            let given = given.borrow().filters.clone();
            rec.borrow_mut().filters.note_set_record(&given);
        }
    }

    /// Whether code wrote a filter on a field the record of SetRecord filters since page `st` opened. No cell measures the
    /// record such a page hands back: which filters came with the record cannot be told any more.
    pub(in crate::pages) fn set_record_filters_overwritten(&self, st: &St) -> bool {
        Self::given_by_set_record(st).is_some_and(|given| !given.borrow().filters.is_empty())
            && !self.page_rec(st).borrow().filters.keeps_set_record_fields()
    }

    /// After OnOpenPage: a Card whose Rec took no filters of the record it was handed shows the row of that record although
    /// the filters hide it, which marks the assumption.
    fn mark_row_the_view_hid(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let Some(given) = Self::given_by_set_record(st).filter(|_| Self::took_no_view(&rec)) else {
            return Ok(());
        };
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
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
    /// ([`Self::record_without_its_view`]).
    pub(in crate::pages) fn took_no_view(rec: &Rec) -> bool {
        rec.borrow()
            .view_assumptions
            .contains(&Assumption::CardOpensOnHandedRecord)
    }

    /// A TestPage's filter call and the filter values of a new row (`filter_stamps`) read Rec's filters without a record
    /// method: they mark a Card's Rec that did not take the whole view of the record it was handed
    /// ([`Self::record_without_its_view`]).
    pub(in crate::pages) fn mark_handed_view_read(rec: &Rec) {
        if Self::took_no_view(rec) {
            assume(Assumption::CardOpensOnHandedRecord);
        }
    }

    /// Rec's primary key when OnOpenPage starts (a page with a source table), and for a Card that no TestPage opened Rec's values
    /// too ([`Self::card_opens_from_row_before_open`]). The copy has no temporary table and exists for no other page: it would
    /// count as one more holder of the page's rows (`TempId::sharers`) and Blobs.
    pub(super) fn rec_before_open(&mut self, st: &St) -> Result<Option<RecBeforeOpen>, Signal> {
        if !self.has_source(st) {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let opened_by_code = {
            let s = st.borrow();
            s.host.is_none() && !s.opened_by_test
        };
        let values = (opened_by_code && self.is_card(st)).then(|| {
            let mut copy = rec.borrow().working_copy();
            copy.temp_id = None;
            Rc::new(RefCell::new(copy))
        });
        Ok(Some((key, values)))
    }

    /// After OnOpenPage of a page: Rec as it stood before, and whether OnOpenPage left it on another primary key.
    pub(super) fn note_rec_before_open(&mut self, st: &St, before: Option<RecBeforeOpen>) -> Result<(), Signal> {
        let (key, values) = before.unzip();
        let moved = match key {
            Some(key) => !Self::same_key(&key, &self.row_key(&self.page_rec(st))?),
            None => false,
        };
        let mut s = st.borrow_mut();
        s.rec_before_onopenpage = values.flatten();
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

    /// The row rule of a Card that Page.Run, RunModal or a Page variable opens: it opens from the row Rec stood on when
    /// OnOpenPage started (K), whatever OnOpenPage did to Rec: on K's row where the view OnOpenPage left shows it (`Some(false)`),
    /// else `=><` from K (`Some(true)`: the caller finds from Rec). Only where the source has a row with K's primary key, in the
    /// view or not; else OnOpenPage's Rec stays (`None`). A view gives no row, and neither does a run without a record
    /// (`with_record` false), so K is blank then. Handed a record or not, in lookup mode or not, trapped or not, with OnFindRecord and
    /// OnNextRecord or without, run modally over any source or with Run over a stored one: cells
    /// {S,ST}_{M,R,T,LM,LR,LT,FM,FR,NM,NR,BM,BR,LFM,PR,PM}_* of corpus PR 2701. `=><` starts from K's own values over a
    /// stored source (S0N_kf_mm) and from the row's over a temporary one (ST0N_kf_mm). `TestPage.OpenEdit` and `OpenView` do not
    /// follow the rule (S_{OE,OV}_L_0).
    ///
    /// A Run over a temporary source that shows the form a RunModal left follows the same rule on Business Central (ST0L_v_mr,
    /// TT1L_rf1_mr) and is not served: it refuses where OnOpenPage moved Rec, or where Rec is in another key than the primary
    /// key and the view hides K's row, as every such Run did before.
    ///
    /// Not measured, so they keep the open they had: another opener ([`Self::card_run_by_al_code`]), and without a record
    /// - a K that is not blank: OnInit or a procedure of the page placed Rec, or a RunModal of the same variable came before
    ///   and Rec still stands on the row it showed last;
    /// - a page with OnFindRecord whose view hides K's row, or shows it and the trigger answers no to `=` for it. The trigger has
    ///   been asked `=` by then: that call is one more than before this rule. A yes is not asked again (`with_record` false and
    ///   `Some(false)`).
    pub(super) fn card_opens_from_row_before_open(
        &mut self,
        st: &St,
        with_record: bool,
    ) -> Result<Option<bool>, Signal> {
        if with_record {
            self.mark_row_the_view_hid(st)?;
        }
        let rec = self.page_rec(st);
        let (before, moved, served) = {
            let s = st.borrow();
            let served = Self::runs_row_rule(&s, &rec);
            let run = self.card_run_by_al_code(st) && (served || s.variable_runs.run_shows_kept_form);
            let before = s.rec_before_onopenpage.clone().filter(|_| run);
            (before, s.rec_moved_from_before_onopenpage, served)
        };
        let Some(before) = before else {
            return Ok(None);
        };
        // Unmoved, the open reads the same row without this rule, except for a handed record in another key than the primary one.
        let same_as_main = !moved && (!with_record || rec.borrow().key == 0);
        if same_as_main {
            return Ok(None);
        }
        let table = self.table(&rec)?;
        if !with_record && !Self::key_is_blank(&before, &table)? {
            // OnInit, a procedure or an earlier RunModal of the variable placed Rec: not measured.
            return Ok(None);
        }
        let from = Rc::new(RefCell::new(rec.borrow().working_copy()));
        from.borrow_mut().fields = before.borrow().fields.clone();
        let Some(row) = self.stored_row(&from)? else {
            return Ok(None);
        };
        let shown = self.row_passes(&rec, &table, &row)?;
        let asks_find = self.declares(st, "onfindrecord");
        let find_past_hidden_without_record = asks_find && !shown && !with_record; // Not measured.
        if (!moved && shown) || find_past_hidden_without_record {
            return Ok(None);
        }
        if !served {
            return al_builtins::native::unsupported(crate::pages::platform_close::OTHER_KIND_RUN);
        }
        if shown || rec.borrow().temporary {
            Self::take_row(&from, row);
        }
        if !asks_find && self.opens_on_same_row(&from, &rec)? {
            return Ok(None);
        }
        let left_by_onopenpage = rec.borrow().working_copy();
        rec.borrow_mut().fields = from.borrow().fields.clone();
        if asks_find && !with_record && !self.nav_find(st, "=")? {
            *rec.borrow_mut() = left_by_onopenpage;
            return Ok(None);
        }
        assume(Assumption::CardOpensOnHandedRecord);
        Ok(Some(!shown))
    }

    /// Whether `st` is a Card that Page.Run, RunModal or a Page variable opens, the pages of
    /// [`Self::card_opens_from_row_before_open`]: no part, no TestPage's open, no action's run, no lookup of a field with a
    /// TableRelation, no DrillDownPageId (except where a Trap() took the page), and MarkedOnly off after OnOpenPage.
    fn card_run_by_al_code(&self, st: &St) -> bool {
        let s = st.borrow();
        self.is_card(st)
            && s.host.is_none()
            && !s.opened_by_test
            && !self.pages.lenient_bind
            && matches!(
                s.lookup_kind,
                LookupKind::None | LookupKind::Variable | LookupKind::StaticRunModal
            )
            && (s.modal || s.page_run.is_some() || s.caught_by_trap)
            && !self.page_rec(st).borrow().marked_only
    }

    /// Whether the run of page state `s` follows the row rule over `rec`: any modal run, and a Run over a stored source.
    fn runs_row_rule(s: &PageState, rec: &Rec) -> bool {
        s.modal || !rec.borrow().temporary
    }

    /// Whether Card `st`, whose OnFindRecord has no row for `=`, is asked `=><` next because the view hides the stored row Rec
    /// stands on: opened by AL code, run modally over any source or with Run over a stored one (cells S_{FM,FR,LFM,BM,BR}_*_{v,vo} and
    /// ST_{FM,LFM,BM}_*_v of corpus PR 2701, which show the row and not the calls: that `=` is asked first is not measured).
    pub(super) fn card_asks_past_hidden_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        if !self.card_run_by_al_code(st) || !Self::runs_row_rule(&st.borrow(), &rec) {
            return Ok(false);
        }
        let Some(row) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        let table = self.table(&rec)?;
        let hidden = !self.row_passes(&rec, &table, &row)?;
        if hidden {
            assume(Assumption::CardOpensOnHandedRecord);
        }
        Ok(hidden)
    }

    /// Whether Card `st`, opened without a record and with a blank Rec before OnOpenPage, keeps the row OnOpenPage left Rec on
    /// with OnNextRecord or in lookup mode, as it does without them: where [`Self::card_opens_from_row_before_open`] has no row
    /// (cells ST_NR_*, ST_LR_{N,L}_0 and S_{PR,PM}_L_1 of corpus PR 2701).
    pub(super) fn card_keeps_row_of_onopenpage(&mut self, st: &St) -> Result<bool, Signal> {
        let before = st.borrow().rec_before_onopenpage.clone();
        let Some(before) = before.filter(|_| self.card_run_by_al_code(st)) else {
            return Ok(false);
        };
        let table = self.table(&before)?;
        let blank = Self::key_is_blank(&before, &table)?;
        if blank {
            assume(Assumption::CardOpensOnHandedRecord);
        }
        Ok(blank)
    }

    fn take_row(rec: &Rec, row: Vec<Value>) {
        let fields = &mut rec.borrow_mut().fields;
        for (field, value) in row.into_iter().enumerate() {
            fields[field] = value;
        }
    }

    /// Whether `=><` from `from` lands on the row the open main had shows, which starts from the row OnOpenPage left `rec` on.
    /// [`Self::card_opens_from_row_before_open`] then keeps that open, without the assumption
    /// (corpus:"TPARPR Tests"/PageRunTargetMovingItsRecAndTheCallersRecord and
    /// PageRunModalTargetMovingItsRecAndTheCallersRecord).
    fn opens_on_same_row(&mut self, from: &Rec, rec: &Rec) -> Result<bool, Signal> {
        let main = Rc::new(RefCell::new(rec.borrow().working_copy()));
        if let Some(row) = self.stored_row(rec)? {
            Self::take_row(&main, row);
        }
        let mut landed = Vec::new();
        for start in [from, &main] {
            let probe = Rc::new(RefCell::new(start.borrow().working_copy()));
            probe
                .borrow_mut()
                .view_assumptions
                .remove(&Assumption::CardOpensOnHandedRecord);
            let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=><".to_string().into())])?;
            if !matches!(found, Value::Boolean(true)) {
                return Ok(false);
            }
            landed.push(self.row_key(&probe)?);
        }
        Ok(Self::same_key(&landed[0], &landed[1]))
    }
}
