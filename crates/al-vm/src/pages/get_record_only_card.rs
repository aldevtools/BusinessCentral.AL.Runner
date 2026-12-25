//! The start row of a modal Card or ListPlus with OnAfterGetRecord only (al-runner issue 6924): S, the row Rec stood on before
//! OnOpenPage. The client reads S besides the rows of the view. `PageState::start_row` holds S and is the one gate: without it the
//! page is no page of `get_record_only_cell`. `gone_row_before_action` and `refresh_from_gone_row` are the action from a row that is
//! no longer stored, on every page type. The cells are corpus pull request 2703 (X = the row the page stands on):
//! - `H1_...` and `H3_...`: "LT WR3 H1 Card Tests" and "LT WR3 H1 ListPlus Tests" against "LT WR3 H1 Ws Tests"; S = A1;
//! - `Open_...` (S = A1) and `Hand_...` (S = the handed row): "LT WR3 O Card Rep Tests" and its six sister codeunits, one per page
//!   type, with and without a repeater (Rep, Plain), without SourceTableTemporary (NT).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// S before OnOpenPage runs: the stored row Rec stands on, on a modal Card or ListPlus over a temporary record. A page without a
    /// repeater only with SourceTableTemporary: without it the probe has no value of Business Central. A page with a repeater only
    /// where `shows_only_fields_and_constants` holds: every other control can show a variable that OnAfterGetRecord sets, and with
    /// S the page ends its reads on another row than the one Business Central shows it for (al-runner issue 11905).
    pub(super) fn start_row_before_open(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        if !st.borrow().modal || !self.has_source(st) || !self.get_record_only_reads_start_row(st) {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let served = if self.is_list(st) {
            self.shows_only_fields_and_constants(st)
        } else {
            self.page_property_true(st, "SourceTableTemporary")
        };
        if !rec.borrow().temporary || !served {
            return Ok(None);
        }
        self.stored_row(&rec)
    }

    /// Whether every control and action of page `st`, its own or one of an extension, shows a field of the source table or its
    /// caption, or nothing, and has only literal properties; and the page has no DataCaptionExpression. What OnAfterGetRecord
    /// writes is not read: the page alone decides.
    fn shows_only_fields_and_constants(&self, st: &St) -> bool {
        let engine = self.engine();
        self.data_caption_routine(st).is_none()
            && page_of(&engine, st).controls.iter().all(|c| {
                matches!(
                    c.binding,
                    ir::Binding::Field(_) | ir::Binding::Caption | ir::Binding::None
                ) && c.props.iter().all(|(_, v)| matches!(v, ir::PropVal::Lit(_)))
            })
    }

    /// Notes S after OnOpenPage: only where OnOpenPage left S stored and Rec on a stored row. No cell has a blank S or an S that is
    /// not stored: such a page keeps the answer of every other page.
    pub(super) fn note_start_row(&mut self, st: &St, before: Option<Vec<Value>>) -> Result<(), Signal> {
        let mut start = before;
        if let Some(s) = &start {
            let rec = self.page_rec(st);
            if self.stored_row(&rec)?.is_none() || self.stored_row(&Self::on_row(&rec, s))?.is_none() {
                start = None;
            }
        }
        st.borrow_mut().start_row = start;
        Ok(())
    }

    /// Whether the client of page `st` reads S besides its rows when `rec` stands on X: S is stored and is not X
    /// (H1_none_nochg and H3_delcur_first, X = S: nothing more is read).
    pub(super) fn get_record_only_has_start_row(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        Ok(self.get_record_only_cell(st)? && self.other_start_row(st, rec)?.is_some())
    }

    /// The page types of `get_record_only_cell` that read S: Card and ListPlus. From the blank row of a view without rows they
    /// stand on the first row of the view, not on the last (H1_norow_clear `val=ok:A1:` against `val=ok:B5:` on the Worksheet).
    pub(super) fn get_record_only_reads_start_row(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        matches!(
            self.engine().object_facts[object].page_type,
            Some(al_ir::PageType::Card | al_ir::PageType::ListPlus)
        )
    }

    /// The views of a Card or a ListPlus that the cells hold, on a page with S; every other view keeps the answer of every other
    /// list:
    /// - no filter (H1_none_nochg, H3_delcur_middle);
    /// - filters that hold X (H1_rows_nochg `P2`, Hand_last);
    /// - filters that leave out X = S and hold other rows (H1_Card_OrdP2);
    /// - a view with no row and no stored X (H1_norow_nochg);
    /// - X no longer stored: X was S (Hand_last_delcur), the view holds S, or it leaves S out and X was its first row
    ///   (Open_first_delcur).
    pub(super) fn get_record_only_card_view(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        if st.borrow().start_row.is_none() {
            return Ok(false);
        }
        if rec.borrow().filters.is_empty() {
            return Ok(true);
        }
        let other = self.other_start_row(st, rec)?;
        let empty = self.view_row_count(st)? == 0;
        if self.stored_row(rec)?.is_none() {
            let holds_s = match &other {
                Some(s) => self.in_view(rec, s)?,
                None => true,
            };
            return Ok(empty || holds_s || !self.has_row_before(rec)?);
        }
        let row = rec.borrow().fields.to_vec();
        Ok(self.in_view(rec, &row)? || (!empty && other.is_none()))
    }

    /// The read of S between the read of X and the rows of a refresh, `rec` standing on X:
    /// - X stored: S, then X again; `None` (H1_rows_nochg `val=[B1 ]B1 A1 B1 B1..B5 B1` against `[B1 ]B1 B1..B5 B1`);
    /// - X gone: S alone, and the page stands on the row returned: S (H3_delcur_middle `val=ok:A1:A5 [A5 ]A5 A1 A1..B5 A1`,
    ///   H3_delcur_last), or the row of the view after X where the view leaves S out (Open_first_delcur
    ///   `val=ok:B2:[B1 ]B1 A1 B2 B3 B2`).
    pub(super) fn get_record_only_start_row(&mut self, st: &St, rec: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        if !self.get_record_only_cell(st)? {
            return Ok(None);
        }
        let Some(start) = self.other_start_row(st, rec)? else {
            return Ok(None);
        };
        assume(Assumption::ListValidateFilterGetRecordOnly);
        let gone = self.stored_row(rec)?.is_none();
        let row = rec.borrow().fields.to_vec();
        rec.borrow_mut().fields = start.clone().into();
        self.populate_current(st)?;
        rec.borrow_mut().fields = row.clone().into();
        if gone {
            return if self.in_view(rec, &start)? {
                Ok(Some(start))
            } else {
                self.row_after_view_left(rec)
            };
        }
        self.populate_current(st)?;
        rec.borrow_mut().fields = row.into();
        Ok(None)
    }

    /// The reads of `CurrPage.Update(false)` before its read of the row, on a page without a repeater: S and X (handed B2, on B1 `[B1 ]B1 B2
    /// B1 B1`), or for an X that is gone the row the page then stands on (S: `[B1 ]B1 B2 B2`; X was S, the next row of the
    /// view, else the one before it: `[B2 ]B2 B3`, `[B3 ]B3 B2`). The cells are "LT WR3 S CardPlain Tests" and its ListPlus
    /// sister. A view without rows and a page with an edit keep the answer of every other page.
    pub(super) fn start_row_before_update(&mut self, st: &St, rec: &Rec) -> Result<(), Signal> {
        let shape = {
            let s = st.borrow();
            s.start_row.is_some() && s.open && s.cursor == Cursor::Row && !s.draft && !s.dirty
        };
        if !shape || self.is_list(st) || !self.get_record_only_cell(st)? || self.view_row_count(st)? == 0 {
            return Ok(());
        }
        let gone = self.stored_row(rec)?.is_none();
        let row = match self.get_record_only_start_row(st, rec)? {
            None if gone => self.row_after_view_left(rec)?,
            row => row,
        };
        if let Some(row) = row {
            assume(Assumption::ListValidateFilterGetRecordOnly);
            rec.borrow_mut().fields = row.into();
        }
        Ok(())
    }

    /// The open from S, `false` where the caller opens the page:
    /// - OnOpenPage moved Rec off S: the client reads S first, then the page opens on S, whatever row OnOpenPage chose, before S or
    ///   after it; a view that leaves S out and holds no row before S opens on its first row (Open_last `open=B1:A1 B1 B2 B3 B1`);
    /// - Rec still stands on S, with rows of the view above it (`get_record_only_on_start_row`). A page without a repeater reads
    ///   S alone, as every page does that opens on its row: only a ListPlus that was handed no record opens elsewhere (Copy_last).
    pub(super) fn get_record_only_open_from_start_row(&mut self, st: &St, with_record: bool) -> Result<bool, Signal> {
        let Some(start) = st.borrow().start_row.clone() else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let moved = self.other_start_row(st, &rec)?.is_some();
        let serves = if moved {
            self.get_record_only_cell(st)?
                && (self.in_view(&rec, &start)?
                    || (self.finds(&rec, &start, ">")? && !self.finds(&rec, &start, "<")?))
        } else {
            let object = st.borrow().object as usize;
            let list_plus = self.engine().object_facts[object].page_type == Some(al_ir::PageType::ListPlus);
            (self.is_list(st) || (list_plus && !with_record)) && self.get_record_only_on_start_row(st, &rec)?
        };
        if !serves {
            return Ok(false);
        }
        assume(Assumption::ListValidateFilterGetRecordOnly);
        rec.borrow_mut().fields = start.into();
        if moved {
            self.populate_current(st)?;
        }
        self.open_on_rec_moved_by_onopenpage(st)?;
        Ok(true)
    }

    /// Whether `rec` stands on S and the view holds rows above S. A list that opens there reads S and the rows after it, S again
    /// when rows followed, then the rows above it, and not S again (Hand_last `open=B3:B3 B2 B1`; handed B2 `B2 B3 B2 B1`): S is
    /// read before the next call (`read_unread_row`).
    pub(super) fn get_record_only_on_start_row(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        if st.borrow().start_row.is_none() || self.other_start_row(st, rec)?.is_some() {
            return Ok(false);
        }
        let row = rec.borrow().fields.to_vec();
        Ok(self.get_record_only_cell(st)? && self.in_view(rec, &row)? && self.finds(rec, &row, "<")?)
    }

    /// Whether the page stands on a row that is no longer stored while its view still holds rows, before an action: the client
    /// reads that row once more before the action, and not after it (H3_noupd_delcur_middle `all=B1:A5 S(..) B1..B5 B1 A4..A1`
    /// on the Worksheet, `all=A1:A5 S(..) A1 A1..B5 A1` on the Card; H3_noupd_delcur_only, no row left: `all=:S()`).
    pub(super) fn gone_row_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        // A page without a repeater keeps its answer (al-runner issue 11845).
        if !self.is_list(st) || self.stored_row(&rec)?.is_some() || !self.get_record_only_cell(st)? {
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

    /// S as the table holds it now, where it is stored and `rec` stands on another row.
    fn other_start_row(&mut self, st: &St, rec: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        let Some(start) = st.borrow().start_row.clone() else {
            return Ok(None);
        };
        let probe = Self::on_row(rec, &start);
        if Self::same_key(&self.row_key(&probe)?, &self.row_key(rec)?) {
            return Ok(None);
        }
        self.stored_row(&probe)
    }

    /// A copy of `rec` on the row `fields`.
    fn on_row(rec: &Rec, fields: &[Value]) -> Rec {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().fields = fields.to_vec().into();
        probe
    }

    /// Whether the view of `rec` holds the row `fields`.
    fn in_view(&mut self, rec: &Rec, fields: &[Value]) -> Result<bool, Signal> {
        self.finds(rec, fields, "=")
    }

    /// Whether `Find(which)` from the row `fields` finds a row in the view of `rec`.
    fn finds(&mut self, rec: &Rec, fields: &[Value], which: &str) -> Result<bool, Signal> {
        let probe = Self::on_row(rec, fields);
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text(which.into())])?,
            Value::Boolean(true)
        ))
    }
}
