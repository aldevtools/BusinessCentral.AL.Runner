//! `CurrPage.Update` of a control's OnValidate on a part that stood on its NEW row when the SetValue began: which row the part
//! shows after it, and when the host reads its row again. Entry: [`Session::new_part_row_update`], asked by
//! `host_after_part_update` (parts.rs). Pins: corpus:"LT QJ Part Propagation Tests" QL_*_NewPartRow_* and QN_*_NewPartRow_*; the
//! other shapes: assumption `new-part-row-update` (open corpus pull request 2710, `NPR Tests`, 81 cells).

use super::part_new_row_others::ChangedRows;
use super::pinned_shape::{PartStep, TestCall, TreeCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};
use al_ir::PageType;

/// A part on its new row when the SetValue began.
pub(super) struct NewLineStart {
    /// The blank line as it was set up (xRec).
    pub line: Vec<Value>,
    /// The host's row as the host read it. The insert of the part's row reads the host's stored row into the host's page without
    /// its triggers (draft.rs), so the host's xRec tells nothing after `CurrPage.Update(true)`.
    pub host_read: Vec<Value>,
}

/// What the refresh of a part's new row is decided by.
pub(super) struct NewRowUpdate {
    pub start: NewLineStart,
    /// `CurrPage.Update(true)`, not `Update(false)`; an `Update(false)` in the OnInsertRecord it runs changes nothing.
    pub saves: bool,
    /// The typed row is stored now.
    pub stored: bool,
    /// UpdatePropagation = Both.
    pub both: bool,
    /// The host's stored row is no longer the row the host read.
    pub host_changed: bool,
}

impl Session {
    /// The new row the part `st` stands on, `None` for a stored row and for a page that is no part.
    pub(super) fn new_line_start(&self, st: &St) -> Option<NewLineStart> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade())?;
        st.borrow().draft.then(|| NewLineStart {
            line: self.page_xrec_fields(st),
            host_read: self.page_xrec_fields(&host),
        })
    }

    /// Since the part's last `New()` the test only typed values into its controls (reads aside), and with `closes` then closed the host.
    pub(super) fn only_typed_since_new(st: &St, closes: bool) -> bool {
        let Some(steps) = Self::part_steps_past_reads(st) else {
            return false;
        };
        let steps = match &steps[..] {
            [typed @ .., PartStep::Host(TestCall::Page(PageMethod::Close))] if closes => typed,
            typed if !closes => typed,
            _ => return false,
        };
        let new = steps
            .iter()
            .rposition(|s| matches!(s, PartStep::Own(TestCall::Page(PageMethod::New))));
        new.is_some_and(|new| {
            new + 1 < steps.len()
                && steps[new + 1..]
                    .iter()
                    .all(|s| matches!(s, PartStep::Own(TestCall::Write(_))))
        })
    }

    /// Whether a part of `child`'s host, `child` itself or the part that was updated, kept its row until the host's close: since
    /// its last `New()` the test only typed values, there or on the host (`NC_1Rows_UpdateTrue_HostSame_Host` `close log`), and
    /// read controls.
    pub(super) fn updated_part_kept_row(child: &St) -> bool {
        let Some(host) = child.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return false;
        };
        let h = host.borrow();
        let [
            calls @ ..,
            TreeCall {
                part: None,
                call: TestCall::Page(PageMethod::Close),
                ..
            },
        ] = &h.tree_calls[..]
        else {
            return false;
        };
        let Some(new) = calls
            .iter()
            .rposition(|c| c.part.is_some() && c.call == TestCall::Page(PageMethod::New))
        else {
            return false;
        };
        let (updated, later) = (calls[new].part, &calls[new + 1..]);
        h.host.is_none()
            && !h.tree_calls_unknown
            && later
                .iter()
                .any(|c| c.part == updated && matches!(c.call, TestCall::Write(_)))
            && later.iter().all(|c| match c.call {
                TestCall::Write(_) => c.part.is_none() || c.part == updated,
                call => Self::call_only_reads(call),
            })
    }

    /// `CurrPage.Update(true)` called by OnAfterGetCurrRecord of a ListPart on a Card host while it shows a blank new line. When
    /// OnNewRecord or its subscriber changed a field value of the line, the save that follows inserts it at once; without a changed
    /// value nothing is inserted, and Business Central then takes the line for a stored one (`save_part_line_at_close`). Corpus
    /// pull request 2724, `NPX R2 NewRecord Tests` `H1_{Change,Sub}_*` and `H1_{None,Log,Same}_*` `new log`.
    pub(super) fn save_blank_line_update_true(&self, st: &St, method: PageOp) {
        let measured = method != PageOp::PageSaveRecord
            && matches!(&*st.borrow(), s if s.draft && !s.dirty && s.cursor == Cursor::NewLine)
            && self.in_current_record_trigger(st)
            && self.list_part_on_host(st, &PageType::Card);
        if !measured {
            return;
        }
        let mut s = st.borrow_mut();
        if s.new_record_changed_line {
            assume(Assumption::NewPartRowUpdate);
            s.dirty = true;
        } else {
            s.blank_line_update_true = true;
        }
    }

    /// The host's close saves the part's line. After `note_blank_line_update_true` Business Central modifies the line instead of
    /// inserting it (OnModifyRecord, the table's OnModify), and the close fails, because the row does not exist (corpus pull request
    /// 2724, `CardPlain_3Rows_On2_PartAGCR_UpdateTrue` `close|text`, `close|code`). Another save inserts the line (not measured).
    pub(super) fn save_part_line_at_close(&mut self, st: &St) -> Result<(), Signal> {
        let modifies = {
            let s = st.borrow();
            s.blank_line_update_true && s.draft && s.dirty
        } && Self::only_typed_since_new(st, true);
        if !modifies {
            st.borrow_mut().blank_line_update_true = false;
            return self.save_row(st);
        }
        assume(Assumption::NewPartRowUpdate);
        {
            let mut s = st.borrow_mut();
            (s.draft, s.cursor, s.close.saving) = (false, Cursor::Row, true);
        }
        let saved = self.save_row(st);
        {
            let mut s = st.borrow_mut();
            (s.close.saving, s.blank_line_update_true) = (false, false);
        }
        match saved {
            Err(Signal::Error(e)) if e.code == "DB:RecordNotFound" => Err(error_code(e.message.clone(), "TestWrapped")),
            saved => saved,
        }
    }

    /// The hosts whose reads after a part's update are pinned: a Card, Document or ListPlus page that is no list.
    pub(super) fn pinned_part_host(&self, host: &St) -> bool {
        let object = host.borrow().object as usize;
        matches!(
            self.engine.object_facts[object].page_type,
            Some(PageType::Card | PageType::Document | PageType::ListPlus)
        ) && !self.is_list(host)
    }

    /// The host reads its row before the part with Both, and after it without Both when its stored row changed. The part stays on a
    /// row the update stored, keeps a typed row that is not stored with Both (it reads nothing), and drops it without Both: it reads
    /// its rows from the row `New()` was called on and comes back to a blank line. A refused insert drops the row with Both too. The host page type (Card, Document, ListPlus) changes nothing.
    /// `None`: not a shape of this rule, the caller goes on.
    pub(super) fn new_part_row_update(&mut self, st: &St, host: &St, u: NewRowUpdate) -> Result<Option<bool>, Signal> {
        // A row the part's code stored itself before `Update(false)`.
        if u.stored && !u.saves {
            return Ok(None);
        }
        let page_type = self.engine.object_facts[host.borrow().object as usize]
            .page_type
            .clone();
        let list_host = u.both && !u.stored && self.list_host_on_its_only_row(host, st)?;
        if u.both && !u.stored && !u.saves {
            return self.new_line_kept(st, host, u, list_host);
        }
        // A part without OnAfterGetCurrRecord ends the walk before the reads of the current row (`read_part_rows_after_new_row`).
        let reads_current = self.declares(st, "onaftergetcurrrecord");
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let part_ok = self.is_list(st)
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && rows.len() <= load_size();
        let table = self.table(&rec)?;
        let place = |held: &[Value]| rows.iter().position(|r| Self::same_key(&table.primary_key(r), held));
        // The row the part stands on: the stored one, or after a drop the row `New()` started the line below.
        let above = st.borrow().after_new.as_ref().map(|r| table.primary_key(r));
        let at = match (u.stored, above) {
            (true, _) => place(&self.row_key(&rec)?),
            (false, Some(above)) => place(&above),
            (false, None) => (rows.len() <= 1).then_some(0),
        };
        let object = st.borrow().object as usize;
        let observes_new =
            self.declares(st, "onnewrecord") || self.engine().events.is_subscribed(object, "onnewrecordevent");
        let host_ok = self.pinned_part_host(host) || list_host;
        // `Update(true)` that stored nothing (OnInsertRecord answered false) drops the line too: over an empty view the part lands
        // on the blank line three times (`NPX R2 Empty Part Tests` `M1_*_UpdateTrueDenied_*` `item log`), else it goes to the row that
        // takes the line's place, the one below the row `New()` was called on, and the next typed value modifies that row (`NPX R2 Host
        // Type Tests` `H2_*_3Rows_UpdateTrueDenied_*` `item shown`, `close log`; with Both). No row below: not measured.
        let below = if rows.is_empty() {
            at
        } else {
            at.map(|at| at + 1).filter(|at| *at < rows.len())
        };
        let denied = u.saves
            && !u.stored
            && host_ok
            && part_ok
            && below.is_some()
            && reads_current
            && !observes_new
            && self.list_part(st)
            && (u.both || rows.is_empty());
        if u.both && !u.stored && !denied {
            return self.new_line_kept(st, host, u, false);
        }
        let at = if denied { below } else { at };
        let Some(at) = at.filter(|_| host_ok && part_ok) else {
            if u.stored {
                return Ok(None);
            }
            return unsupported(
                "a part's CurrPage.Update on a new part row, UpdatePropagation not Both, other than a list part without OnFindRecord on a Card, Document or ListPlus host (not pinned)",
            );
        };
        if !reads_current && !self.settles_without_current_read(st, &u, &rows, at, observes_new)? {
            if u.stored {
                return Ok(None);
            }
            return unsupported(
                "a part's CurrPage.Update(false) on a new part row that is dropped, a part without OnAfterGetCurrRecord with OnNewRecord, or sorted by another key than the primary key (not pinned)",
            );
        }
        // What the pinned corpus answers, and a stored first row (one row). There the host is read only with Both or a changed host
        // row, as for any stored part row (corpus:"LT QJ Part Propagation Tests"/QL_Default_PartUpdate_HostRowUnchanged,
        // corpus:"LT QJ Part Propagation Tests"/QL_Both_PartUpdate_HostRowUnchanged); the new row itself is measured by corpus PR
        // 2710, "NPR Tests" `NewPartRow_{Card,CardBoth,Document,ListPlus}_{Plain,New}_0Rows_UpdateTrue_*`.
        let pinned = if u.stored {
            at == 0 && rows.len() == 1 && (u.both || !u.host_changed)
        } else {
            !denied
                && reads_current
                && rows.len() == 1
                && !observes_new
                && (page_type == Some(PageType::Document) || page_type == Some(PageType::Card) && !u.host_changed)
        };
        if !pinned {
            if u.saves && !u.stored && !denied {
                return unsupported(
                    "a part's CurrPage.Update(true) on a new part row that stored no row, UpdatePropagation not Both (not pinned)",
                );
            }
            assume(Assumption::NewPartRowUpdate);
        }
        st.borrow_mut().refresh.cancel();
        let (before, after) = Self::other_parts(host, st);
        if u.both {
            self.host_reads_alone(host, u.start.host_read.clone(), list_host)?;
            self.parts_read_with_host(host, &before)?;
        }
        if !u.stored {
            // The dropped line is gone with the row it was started below: the next one stands after the last row
            // (`NPR Tests` 2Rows_UpdateFalse `close stored = 10000 20000 30000`).
            // The focus stays on the control of the row that is gone, as after `New()` (`start_draft`): the first value typed in
            // another control does not insert the blank line first (corpus pull request 2724, `CardNoDI_3Rows_On2_ItemValidate_UpdateFalse`
            // `next log = L.Q(0  q=7) L.Q.end(0 )`, DelayedInsert not set).
            let mut p = st.borrow_mut();
            p.take_after_new();
            p.focus_in_row = false;
            // Nothing is left to store at the close (`NPX Other Part Tests` Two_0Rows_UpdateFalse_HostChanged_None `close stored`).
            p.dirty = false;
        }
        // The part comes back to a blank line below its rows, but not after a denied insert.
        let blank_line = !u.stored && !denied;
        if rows.is_empty() {
            for _ in 0..3 {
                self.land_on_new_line(st)?;
            }
        } else {
            {
                let mut p = st.borrow_mut();
                (p.draft, p.dirty, p.cursor) = (false, false, Cursor::Row);
                p.agr_xrec = Some(u.start.line);
                if denied {
                    // The refused line (`H2_Card_3Rows_UpdateTrueDenied_HostSame` `item log` `L.AGCR(20000 R2 q=2 x=15000)`).
                    (p.agcr_xrec, p.agcr_after_new) = (Some(rec.borrow().fields.to_vec()), false);
                }
            }
            if blank_line {
                self.read_refilled_row(st, &rec, &rows[at])?;
            }
            match (reads_current, u.stored) {
                (true, _) => self.read_part_rows_around(st, &rows, at)?,
                // The only row: nothing is left for the close (`NC_0Rows_UpdateTrue_HostChanged` `close log`).
                (false, true) if at > 0 => self.read_part_rows_unsettled(st, &rows, at)?,
                (false, _) => self.read_part_rows_after_new_row(st, &rows, at, "=>")?,
            }
            if blank_line {
                // The blank line stands below the last row: AutoSplitKey numbers it after that row, and OnNewRecord sees the row
                // as xRec, as after `New()`.
                let last = rows[rows.len() - 1].clone();
                rec.borrow_mut().fields = last.clone().into();
                self.set_xrec_fields(st, last);
                self.land_on_new_line(st)?;
            }
        }
        if u.both {
            self.parts_read_with_host(host, &after)?;
        } else {
            let host_row = self.stored_row(&self.page_rec(host))?.filter(|_| u.host_changed);
            let changed = ChangedRows {
                part: u.stored.then(|| &rows[at][..]),
                host: host_row.as_deref(),
            };
            let part_table = rec.borrow().table;
            self.parts_read_changed_rows(host, &before, &changed, part_table)?;
            self.parts_read_changed_rows(host, &after, &changed, part_table)?;
        }
        if !u.both && u.host_changed {
            if u.stored && Self::first_update_in_modal_host(&host.borrow()) {
                host.borrow_mut().agcr_xrec = None;
            }
            self.host_reads_alone(host, u.start.host_read, false)?;
        }
        Ok(Some(true))
    }

    /// UpdatePropagation Both and a typed row that is not stored: the host and its other parts read, the part keeps its line.
    /// `list_host`: [`Self::list_host_on_its_only_row`]. `None`: not a shape of this rule.
    fn new_line_kept(&mut self, st: &St, host: &St, u: NewRowUpdate, list_host: bool) -> Result<Option<bool>, Signal> {
        // On a Card, Worksheet or List host whose stored row did not change only `Update(false)` in a ListPart is measured
        // (`NPR Tests` CardBoth_*_UpdateFalse, `NPX R2 Host Type Tests` `H2_{Worksheet,List}_*_UpdateFalse_HostSame`).
        let on_card = self.engine.object_facts[host.borrow().object as usize].page_type == Some(PageType::Card);
        let measured = list_host || on_card && !u.saves && self.list_part(st);
        if !u.host_changed && !measured && (on_card || !self.pinned_part_host(host)) {
            return Ok(None);
        }
        if list_host || on_card && !u.host_changed {
            assume(Assumption::NewPartRowUpdate);
        }
        if (list_host || on_card) && !u.host_changed {
            st.borrow_mut().update_kept_line = true;
        }
        st.borrow_mut().refresh.cancel();
        self.host_reads_alone(host, u.start.host_read, list_host)?;
        let (before, after) = Self::other_parts(host, st);
        self.parts_read_with_host(host, &before)?;
        self.parts_read_with_host(host, &after)?;
        Ok(Some(true))
    }

    /// `host` is a Worksheet or List page that shows one row and has no OnFindRecord or OnNextRecord, `st` a ListPart of it. With
    /// UpdatePropagation Both such a host reads its row twice before OnAfterGetCurrRecord (`NPX R2 Host Type Tests`
    /// `H2_{Worksheet,List}_*` `item log`). More than one row is not measured.
    fn list_host_on_its_only_row(&mut self, host: &St, st: &St) -> Result<bool, Signal> {
        Ok(self.is_list(host)
            && (self.list_part_on_host(st, &PageType::Worksheet) || self.list_part_on_host(st, &PageType::List))
            && !self.declares(host, "onfindrecord")
            && !self.declares(host, "onnextrecord")
            && self.view_rows(&self.page_rec(host), 2)?.len() == 1)
    }

    /// After `New()` on a ListPart with UpdatePropagation Both, on a Worksheet or List page that shows one row, the part's triggers
    /// see the blank new line as xRec, as on the other hosts (`NPX R2 Host Type Tests` `H2_{Worksheet,List}_3Rows_*` `new log`
    /// `L.AGCR(0 q=0 x=0)`).
    pub(super) fn blank_xrec_on_list_host(&mut self, st: &St) -> Result<bool, Signal> {
        let host = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)));
        let Some((host, c)) = host else {
            return Ok(false);
        };
        Ok(self.part_propagates_both(&host, c) && self.list_host_on_its_only_row(&host, st)?)
    }

    /// A part without OnAfterGetCurrRecord after its control's `CurrPage.Update` on the new row (corpus pull request 2724, `NPX NoAGCR
    /// Tests`): it reads the rows as a part with the trigger, without the reads of the current row. The first of these comes at the
    /// host's close when the update stored the row below another one (`CardNC_1Rows_VAL_UpdateTrue` `close log`). Both and a changed
    /// host row change nothing for the part (corpus PR 2724, "NPX Two Parts Tests"
    /// `NCBoth_1Rows_*`, `NC_1Rows_UpdateTrue_HostChanged`).
    /// `false`: the caller goes on with main's rules (the part's first row, corpus:"PG NV New Row Page Variable"/Plain_NewRow_VariableWithUpdateFirst;
    /// the pinned pages of that codeunit).
    fn settles_without_current_read(
        &self,
        st: &St,
        u: &NewRowUpdate,
        rows: &[Vec<Value>],
        at: usize,
        observes_new: bool,
    ) -> Result<bool, Signal> {
        if Self::reads_in_view_order(&self.page_rec(st)) || !self.list_part(st) {
            return Ok(false);
        }
        if !u.stored {
            return Ok(!observes_new);
        }
        // Without OnAfterGetRecord nothing sees the reads of a stored row: main's rules stay, unflagged
        // (corpus:"PAG XRec Part Tests"/Part_NewLine_FieldFirst_F1).
        let object = st.borrow().object as usize;
        let observes_read = self.declares(st, "onaftergetrecord")
            || self.engine().events.is_subscribed(object, "onaftergetrecordevent");
        if !observes_read {
            return Ok(false);
        }
        let only_row = rows.len() == 1 && !u.both && u.host_changed;
        Ok((at > 0 || only_row)
            && Self::only_typed_since_new(st, false)
            && !self.part_update_unsettled(st, rows, at)?)
    }

    /// The host is the page of a `Page.RunModal(Id, Rec)` whose handler called only `New()` on the part and typed one value there:
    /// the host's OnAfterGetCurrRecord then sees a blank xRec, not the row it read at the open (`NPR Tests` *_RunModal_HostChanged
    /// `H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=0)`; opened by the test it sees that row). A later update there is not measured.
    fn first_update_in_modal_host(host: &PageState) -> bool {
        host.static_run_modal_with_record()
            && !host.tree_calls_unknown
            && matches!(
                host.tree_calls.as_slice(),
                [
                    TreeCall { part: Some(new), call: TestCall::Page(PageMethod::New), .. },
                    TreeCall { part: Some(typed), call: TestCall::Write(_), .. },
                ] if new == typed
            )
    }

    /// The host reads its row again without its parts, its triggers seeing the row read before (`read`) as xRec. With `twice` one
    /// more OnAfterGetRecord runs first (`list_host_on_its_only_row`).
    fn host_reads_alone(&mut self, host: &St, read: Vec<Value>, twice: bool) -> Result<(), Signal> {
        let rec = self.page_rec(host);
        if let Some(row) = self.stored_row(&rec)?.filter(|_| twice) {
            self.read_refilled_row(host, &rec, &row)?;
        }
        self.set_xrec_fields(host, read);
        host.borrow_mut().refresh.ask_host_reread(true);
        let r = self.run_refresh(host);
        host.borrow_mut().refresh.host_reread_done();
        r?;
        self.set_xrec(host);
        Ok(())
    }
}
