//! The first row of the table that the modal Card and ListPlus with OnAfterGetRecord only read besides the rows of their view
//! (al-runner issue 6924). `get_record_only_table_top` is the one owner of that read; `gone_row_before_action` and
//! `refresh_from_gone_row` are the action from a row that is no longer stored, on every page type. The page facts are
//! `get_record_only_cell`; the cells are corpus pull request 2703, "LT WR3 H1 Card Tests" and "LT WR3 H1 ListPlus Tests" against
//! "LT WR3 H1 Ws Tests" (T = the first row of the table without a filter, X = the row the page stands on).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// Whether the client of page `st` reads T besides its rows when `rec` stands on X: a Card or a ListPlus, and a row of the
    /// table stands before X (H1_none_nochg and H3_delcur_first, X the first row: nothing more is read).
    pub(super) fn get_record_only_has_table_top(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let reads = self.get_record_only_reads_top(st) && self.get_record_only_cell(st)?;
        Ok(reads && self.steps_back(&Self::without_filters(rec))?)
    }

    /// The page types of `get_record_only_cell` that read T: Card and ListPlus. From the blank row of a view without rows they
    /// stand on the first row of the view, not on the last (H1_norow_clear `val=ok:A1:` against `val=ok:B5:` on the Worksheet).
    pub(super) fn get_record_only_reads_top(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        matches!(
            self.engine().object_facts[object].page_type,
            Some(al_ir::PageType::Card | al_ir::PageType::ListPlus)
        )
    }

    /// The views of a Card or a ListPlus that the cells hold; every other view keeps the answer of every other list:
    /// - no filter (H1_none_nochg, H3_delcur_middle);
    /// - filters that leave T out, with X in the view (H1_rows_nochg, `P2`), with no row in the view and no stored X
    ///   (H1_norow_nochg), or with X = T and rows left in the view (corpus pull request 2703, H1_Card_OrdP2).
    ///
    /// Every other one is in no cell or, for an emptied view with X = T, not served yet (H1_Card_NoneBlank).
    pub(super) fn get_record_only_card_view(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        if rec.borrow().filters.is_empty() {
            return Ok(true);
        }
        if let Some(top) = self.table_top(rec)?
            && self.in_view(rec, &top)?
        {
            return Ok(false);
        }
        let empty = self.view_row_count(st)? == 0;
        if self.stored_row(rec)?.is_none() {
            return Ok(empty);
        }
        let row = rec.borrow().fields.to_vec();
        Ok(self.in_view(rec, &row)? || (!empty && !self.steps_back(&Self::without_filters(rec))?))
    }

    /// The read of T between the read of X and the rows of a refresh, `rec` standing on X:
    /// - X stored: T, then X again; `None` (H1_rows_nochg `val=[B1 ]B1 A1 B1 B1..B5 B1` against `[B1 ]B1 B1..B5 B1`);
    /// - X gone: T alone, and the page stands on it: `Some(T)` (H3_delcur_middle `val=ok:A1:A5 [A5 ]A5 A1 A1..B5 A1`,
    ///   H3_delcur_last), as long as the view holds T.
    pub(super) fn get_record_only_table_top(&mut self, st: &St, rec: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        if !self.get_record_only_has_table_top(st, rec)? {
            return Ok(None);
        }
        let gone = self.stored_row(rec)?.is_none();
        let Some(top) = self.table_top(rec)? else {
            return Ok(None);
        };
        if gone && !self.in_view(rec, &top)? {
            return Ok(None);
        }
        assume(Assumption::ListValidateFilterGetRecordOnly);
        let row = rec.borrow().fields.to_vec();
        rec.borrow_mut().fields = top.clone().into();
        self.populate_current(st)?;
        if gone {
            return Ok(Some(top));
        }
        rec.borrow_mut().fields = row.clone().into();
        self.populate_current(st)?;
        rec.borrow_mut().fields = row.into();
        Ok(None)
    }

    /// The same read at the open, before the rows: T alone (H1_rows_nochg `open=B1:A1 B1..B5 B1` against `B1 B2..B5 B1`). Only
    /// where OnOpenPage left Rec on the first row of its view, as in every H1_rows cell; any other open keeps the answer of
    /// every other list.
    pub(super) fn get_record_only_table_top_at_open(&mut self, st: &St) -> Result<(), Signal> {
        if !self.has_source(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if !self.get_record_only_has_table_top(st, &rec)? {
            return Ok(());
        }
        let row = rec.borrow().fields.to_vec();
        let first_of_view = self.stored_row(&rec)?.is_some()
            && self.in_view(&rec, &row)?
            && !self.steps_back(&Rc::new(RefCell::new(rec.borrow().clone())))?;
        let Some(top) = self.table_top(&rec)?.filter(|_| first_of_view) else {
            return Ok(());
        };
        assume(Assumption::ListValidateFilterGetRecordOnly);
        rec.borrow_mut().fields = top.into();
        self.populate_current(st)?;
        rec.borrow_mut().fields = row.into();
        Ok(())
    }

    /// Whether the page stands on a row that is no longer stored while its view still holds rows, before an action: the client
    /// reads that row once more before the action, and not after it (H3_noupd_delcur_middle `all=B1:A5 S(..) B1..B5 B1 A4..A1`
    /// on the Worksheet, `all=A1:A5 S(..) A1 A1..B5 A1` on the Card; H3_noupd_delcur_only, no row left: `all=:S()`).
    pub(super) fn gone_row_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_some() || !self.get_record_only_cell(st)? {
            return Ok(false);
        }
        Ok(self.view_row_count(st)? > 0)
    }

    /// The refresh after that action (`gone_row_before_action`), as after a header OnValidate that deleted the row
    /// (H3_delcur_middle): `false` when the action put the row back or left the view without rows, the caller goes on.
    pub(super) fn refresh_from_gone_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().open || !self.gone_row_before_action(st)? {
            return Ok(false);
        }
        assume(Assumption::ListValidateFilterGetRecordOnly);
        self.reread_view_after_filter(st, false, false)?;
        Ok(true)
    }

    /// A copy of `rec` on the same row, without its filters.
    fn without_filters(rec: &Rec) -> Rec {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().filters.clear();
        probe
    }

    /// T: the first row of the table of `rec`, whatever its filters hold.
    fn table_top(&mut self, rec: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        let probe = Self::without_filters(rec);
        self.ret_used = true;
        let found = matches!(
            self.record_op(RecordOp::FindFirst, &probe, &mut [])?,
            Value::Boolean(true)
        );
        let fields = probe.borrow().fields.to_vec();
        Ok(found.then_some(fields))
    }

    /// Whether the view of `rec` holds the row `fields`.
    fn in_view(&mut self, rec: &Rec, fields: &[Value]) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().fields = fields.to_vec().into();
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ))
    }

    /// Whether `probe` (a copy: it moves) has a row before it in its view.
    fn steps_back(&mut self, probe: &Rec) -> Result<bool, Signal> {
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::Next, probe, &mut [Value::Integer(-1)])?,
            Value::Integer(n) if n != 0
        ))
    }
}
