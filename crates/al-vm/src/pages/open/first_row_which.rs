//! The Which of the first OnFindRecord of an open whose OnOpenPage left Rec on a row of its view (al-runner issue 10481).
//!
//! A page that declares OnFindRecord is asked `=><` when it opens (`page_first_row`). When its own OnOpenPage left Rec on a
//! stored row it is asked `=>` instead, in two shapes:
//! - pinned: a List (no host) whose Rec is past the first row of its view (pages/list-order/AiListOrderTests.al:851, :871):
//!   `onopenpage_left_rec_past_the_first_row`;
//! - assumed until corpus PR 2044 (merged as 01525ff) is in the corpus pin (`onopenpage-first-row-find-forward`): Rec on the
//!   first row of its view, in the cells that probe measured (`onopenpage_left_rec_on_the_first_row`).
//!
//! Every other shape with Rec on the first row keeps `=><`, main's answer, until a probe measures it. Entry point:
//! `Session::onopenpage_row_asks_forward`.

use super::*;
use al_builtins::record_op::RecordOp;

impl Session {
    /// Whether the open's first OnFindRecord of `st` gets `=>` because its OnOpenPage left Rec on a stored row (see the
    /// module header). Not in lookup mode; the caller asks only for a page that declares OnFindRecord.
    pub(super) fn onopenpage_row_asks_forward(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().lookup || !self.is_list(st) {
            return Ok(false);
        }
        Ok(self.onopenpage_left_rec_past_the_first_row(st)? || self.onopenpage_left_rec_on_the_first_row(st)?)
    }

    /// Whether the OnOpenPage of a page of its own left Rec on a row of its view, with a primary key that is not blank, other than
    /// the first row of the view (the shape of AiListOrderTests.al:851, :871).
    fn onopenpage_left_rec_past_the_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().host.is_some() || !self.declares(st, "onopenpage") {
            return Ok(false);
        }
        if !self.rec_on_a_stored_row(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        Ok(!self.on_first_row_of_view(&rec)?)
    }

    /// Rec's primary key is not blank and names a stored row of its view (found on a copy, so Rec does not move).
    fn rec_on_a_stored_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let table = self.table(&rec)?;
        let blank: Vec<Value> = table.keys[0]
            .iter()
            .map(|&f| self.default_value(&table.fields[f].ty))
            .collect();
        if Self::same_key(&key, &blank) {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ))
    }

    /// Rec left on the first row of its view by the page's own OnOpenPage, in the shapes corpus PR 2044 measured
    /// (merged as 01525ff, not yet in the corpus pin; pages/onopenpage-moves-rec/OpenFirstRowWhich.al at 01525ff, the
    /// same on 27.5, 28.5 and 29.0): `F:=>=Yes;R:R1;...` for :472 List_OpenView_FirstRow, :502 List_OpenEdit_FirstRow,
    /// :519 List_Run_FirstRow (`Page.Run` behind `TestPage.Trap`), :538 List_RunModal_FirstRow (static `Page.RunModal`
    /// under a ModalPageHandler) and :557 Host_OpenView_PartFirstRow (the page as a ListPart of a plain Card opened
    /// with OpenView), all over a temporary source left on R1 by `FindFirst`; :576 List_OpenView_GetFirstRow (left on
    /// R1 by `Get`, which leaves the runner's Rec as `FindFirst` does); :586 List_OpenView_FilteredFirstRow
    /// (`SetRange("No.", 'R2', 'R3')` on the primary key field, then `FindFirst`: `F:=>=Yes;R:R2;...`); :596
    /// RealList_OpenView_FirstRow (a database source with no filter). Each page is unextended and has no subscriber,
    /// declares OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord, runs in its primary key, ascending, with
    /// no mark, and was opened without a record; its OnOpenPage moved Rec. The first open of the page in the session
    /// asks the same as a later one (:440 List_OpenView_FirstRow_NoWarmOpen; the control on R2, :456
    /// List_OpenView_SecondRow_NoWarmOpen, is the past-the-first-row rule's), so the runner, which does not tell them
    /// apart, needs no fact for it. In every cell Rec reached its row by a read and the view holds rows after it
    /// (`rec_read_onto_a_row_with_rows_after`).
    fn onopenpage_left_rec_on_the_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        let page_measured = self.unextended_unsubscribed(st)
            && ["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"]
                .iter()
                .all(|t| self.declares(st, t))
            && !st.borrow().onopenpage_kept_rec;
        if !page_measured || !self.first_row_route_measured(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let pk = self.table(&rec)?.keys[0].clone();
        let view_measured = {
            let r = rec.borrow();
            // No filter (a temporary or a database source), or on a temporary source one SetRange of both ends on its
            // one-field primary key (List_OpenView_FilteredFirstRow).
            let filters_measured = match r.filters.as_slice() {
                [] => true,
                [f] => {
                    r.temporary
                        && f.group == 0
                        && pk == [f.field]
                        && !f.typed_equal_ends
                        && matches!(f.expr, al_builtins::filter::FilterExpr::Range(Some(_), Some(_)))
                }
                _ => false,
            };
            r.key == 0 && r.ascending && filters_measured && r.marks.is_empty() && !r.marked_only
        };
        let served = view_measured
            && self.rec_on_a_stored_row(st)?
            && self.on_first_row_of_view(&rec)?
            && self.rec_read_onto_a_row_with_rows_after(&rec)?;
        if served {
            // Not pinned yet: corpus PR 2044 (`onopenpage-first-row-find-forward`).
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OnopenpageFirstRowFindForward);
        }
        Ok(served)
    }

    /// Rec stands on the row its last read found (`position`: the cells' `FindFirst` or `Get`), not on one an Insert or an
    /// assignment left it on, and its view holds a row after that one. Every cell has both (three rows, two in the filtered
    /// one); Rec left on its row by Insert alone, and a view of one row, are not measured (review of runner PR 10506).
    fn rec_read_onto_a_row_with_rows_after(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let Some(read) = rec.borrow().position.clone() else {
            return Ok(false);
        };
        if !Self::same_key(&read, &self.row_key(rec)?) {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::Next, &probe, &mut [])?,
            Value::Integer(1)
        ))
    }

    /// The open of `st` is one of the measured routes of corpus PR 2044: a List of its own opened by the test's OpenView or
    /// OpenEdit, by a trapped static `Page.Run(Id)` or by a static `Page.RunModal(Id)` whose result is not used, in the open's own
    /// read; or a ListPart without a SubPageLink, at its first fill after its own OnOpenPage, in a plain Card over a temporary
    /// source that the test opened with OpenView. The cell's host declares one trigger, an OnOpenPage that inserts the
    /// host's row: a host with other triggers runs its code before the part's first fill, and one with no row is not
    /// measured (review of runner PR 10506).
    fn first_row_route_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let host = st.borrow().host.clone();
        let Some((host, control)) = host else {
            let s = st.borrow();
            let route = (s.opened_by_test && !s.caught_by_trap && matches!(s.mode, PageMode::View | PageMode::Edit))
                || (s.caught_by_trap && s.trapped_run == Some(crate::pages::PageRunCall::StaticWithoutRecord))
                || (s.modal && s.modal_run == ModalRun::Static && !s.static_run_record);
            return Ok(page_type == Some(al_ir::PageType::List) && s.before_first_open_row && route);
        };
        let Some(host) = host.upgrade() else { return Ok(false) };
        let (unlinked, host_code_measured) = {
            let engine = self.engine();
            let page = page_of(&engine, &host);
            let unlinked = page.controls[control]
                .part_link
                .as_ref()
                .is_none_or(|l| l.entries.is_empty());
            let only_onopenpage = !page.triggers.is_empty() && page.triggers.iter().all(|(n, _)| n == "onopenpage");
            (unlinked, only_onopenpage)
        };
        let route = {
            let h = host.borrow();
            st.borrow().part_first_fill
                && matches!(&page_type, Some(al_ir::PageType::Other(t)) if t == "listpart")
                && unlinked
                && host_code_measured
                && self.engine.object_facts[h.object as usize].page_type == Some(al_ir::PageType::Card)
                && h.host.is_none()
                && h.opened_by_test
                && h.mode == PageMode::View
                && self.page_rec(&host).borrow().temporary
                && self.unextended_unsubscribed(&host)
        };
        Ok(route && self.rec_on_a_stored_row(&host)?)
    }
}
