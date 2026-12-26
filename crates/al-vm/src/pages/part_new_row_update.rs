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

/// The rows of a Worksheet or List host's view from its start, and the place of the row it stands on.
struct ListHostRows {
    rows: Vec<Vec<Value>>,
    at: usize,
}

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

/// What the update makes of the typed new row (corpus pull request 2724, `NPX R3 A * Tests`: every host type, view and
/// UpdatePropagation).
#[derive(Clone, Copy, PartialEq, Eq)]
enum NewRow {
    /// `Update(true)` stored it: the part stands on it.
    Stored,
    /// OnInsertRecord answered false in `Update(true)`: it is gone, and the part stands on the row below the one `New()` was called
    /// on, on the last row when the line stood below it, on a fresh blank line over an empty view.
    Refused,
    /// `Update(false)` with Both: it stays with its typed values, unread.
    Kept,
    /// `Update(false)` without Both: it is gone, and the part comes back to a fresh blank line below its last row.
    Dropped,
}

impl NewRowUpdate {
    fn outcome(&self) -> NewRow {
        match (self.saves, self.stored, self.both) {
            (_, true, _) => NewRow::Stored,
            (true, false, _) => NewRow::Refused,
            (false, false, true) => NewRow::Kept,
            (false, false, false) => NewRow::Dropped,
        }
    }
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

    /// `CurrPage.Update` on a part's new row. With Both the host reads first, then its parts in their order; without Both the
    /// updated part reads first and the host only when its stored row changed. The part's own triggers change nothing of what is
    /// stored (`NPX R3 B * Tests`). `None`: not a shape of this rule, the caller goes on.
    pub(super) fn new_part_row_update(&mut self, st: &St, host: &St, u: NewRowUpdate) -> Result<Option<bool>, Signal> {
        // A row the part's code stored itself before `Update(false)`.
        if u.stored && !u.saves {
            return Ok(None);
        }
        let row = u.outcome();
        // A refused insert beside a second part without UpdatePropagation Both has its own cells (below).
        let refused_beside = row == NewRow::Refused && !u.both && Self::has_second_part(host);
        let changed_line = st.borrow().new_record_changed_line;
        let list_host = self.list_host_view(host, st)?.filter(|_| !changed_line);
        let host_ok = !changed_line && (self.pinned_part_host(host) || list_host.is_some());
        if row == NewRow::Kept {
            return self.new_line_kept(st, host, u, list_host, host_ok);
        }
        let reads_current = self.declares(st, "onaftergetcurrrecord");
        let object = st.borrow().object as usize;
        let observes_new =
            self.declares(st, "onnewrecord") || self.engine().events.is_subscribed(object, "onnewrecordevent");
        let finds_rows = self.declares(st, "onfindrecord") || self.declares(st, "onnextrecord");
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let page_type = self.engine.object_facts[host.borrow().object as usize]
            .page_type
            .clone();
        // The dropped line of a one-row view as the pinned corpus answers it.
        let pinned_drop = rows.len() == 1
            && reads_current
            && !observes_new
            && (page_type == Some(PageType::Document) || page_type == Some(PageType::Card) && !u.host_changed);
        // Beside a second part it moves to the row below as without one, and the other parts read only changed rows
        // (corpus pull request 2724, "NPR Refused Beside Tests" and "NPR Refused Counts Tests" `D_*`: 0 rows to a whole load,
        // `New()` on the first, a middle and the last row).
        let beside_measured =
            reads_current && !observes_new && matches!(page_type, Some(PageType::Card | PageType::Document));
        let at = self.row_after_update(st, row, &rows)?.filter(|_| {
            host_ok
                && (!refused_beside || beside_measured)
                && self.is_list(st)
                && rows.len() <= load_size()
                && match row {
                    NewRow::Stored => !finds_rows || rows.len() > 1,
                    NewRow::Refused if rows.is_empty() => {
                        self.list_part(st) && !finds_rows && !observes_new && reads_current
                    }
                    NewRow::Refused => self.list_part(st),
                    NewRow::Kept | NewRow::Dropped => !finds_rows,
                }
        });
        let settles = match at {
            Some(at) if !reads_current => self.settles_without_current_read(st, &u, &rows, at, observes_new)?,
            _ => true,
        };
        let Some(at) = at.filter(|_| settles) else {
            return match row {
                NewRow::Stored => Ok(None),
                NewRow::Refused if u.both => self.new_line_kept(st, host, u, None, false),
                NewRow::Refused => unsupported(
                    "a part's CurrPage.Update(true) on a new part row that stored no row, UpdatePropagation not Both (not pinned)",
                ),
                NewRow::Kept | NewRow::Dropped if !settles => unsupported(
                    "a part's CurrPage.Update(false) on a new part row that is dropped, a part without OnAfterGetCurrRecord with OnNewRecord, or sorted by another key than the primary key (not pinned)",
                ),
                NewRow::Kept | NewRow::Dropped => unsupported(
                    "a part's CurrPage.Update on a new part row, UpdatePropagation not Both, other than a list part without OnFindRecord on a Card, Document or ListPlus host (not pinned)",
                ),
            };
        };
        // What the pinned corpus answers, and a stored first row (one row). There the host is read only with Both or a changed host
        // row, as for any stored part row (corpus:"LT QJ Part Propagation Tests"/QL_Default_PartUpdate_HostRowUnchanged,
        // corpus:"LT QJ Part Propagation Tests"/QL_Both_PartUpdate_HostRowUnchanged); the new row itself is measured by corpus PR
        // 2710, "NPR Tests" `NewPartRow_{Card,CardBoth,Document,ListPlus}_{Plain,New}_0Rows_UpdateTrue_*`.
        let pinned = match row {
            NewRow::Stored => rows.len() == 1 && list_host.is_none() && (u.both || !u.host_changed),
            NewRow::Dropped => pinned_drop,
            NewRow::Refused | NewRow::Kept => false,
        };
        if !pinned {
            assume(Assumption::NewPartRowUpdate);
        }
        st.borrow_mut().refresh.cancel();
        let (before, after) = Self::other_parts(host, st);
        if u.both {
            self.host_reads_with_both(host, &u, list_host.as_ref())?;
            self.parts_read_with_host(host, &before)?;
        }
        self.part_reads_after_new_row(st, row, &rows, at, u.start.line)?;
        if u.both {
            self.parts_read_with_host(host, &after)?;
            return Ok(Some(true));
        }
        let host_row = self.stored_row(&self.page_rec(host))?.filter(|_| u.host_changed);
        let changed = ChangedRows {
            part: u.stored.then(|| &rows[at][..]),
            host: host_row.as_deref(),
        };
        let part_table = rec.borrow().table;
        self.parts_read_changed_rows(host, &before, &changed, part_table)?;
        self.parts_read_changed_rows(host, &after, &changed, part_table)?;
        if u.host_changed {
            // A Worksheet or List host on its first row sees a blank xRec here (`NPX R3 A List Tests` `A_List_*_Def_*_Chg` `item log`
            // `H.AGCR(t=2 x.t=0)`), on a later row the row read before (`A_Worksheet_R3of4_Def_*_Chg` `H.AGCR(t=2 x.t=1)`).
            if list_host.as_ref().is_some_and(|view| view.at == 0)
                || u.stored && Self::first_update_in_modal_host(&host.borrow())
            {
                host.borrow_mut().agcr_xrec = None;
            }
            self.host_reads_alone(host, u.start.host_read)?;
        }
        Ok(Some(true))
    }

    /// The place in `rows` (the part's view from its start) of the row the part reads from after the update; 0 over an empty view.
    fn row_after_update(&self, st: &St, row: NewRow, rows: &[Vec<Value>]) -> Result<Option<usize>, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let place = |held: &[Value]| rows.iter().position(|r| Self::same_key(&table.primary_key(r), held));
        if row == NewRow::Stored {
            return Ok(place(&self.row_key(&rec)?));
        }
        // The row `New()` started the line below.
        let above = st.borrow().after_new.as_ref().map(|r| table.primary_key(r));
        Ok(match above {
            Some(above) if row == NewRow::Refused => place(&above).map(|at| (at + 1).min(rows.len() - 1)),
            Some(above) => place(&above),
            None if row == NewRow::Refused => rows.is_empty().then_some(0),
            None => (rows.len() <= 1).then_some(0),
        })
    }

    /// The updated part reads its rows around row `at`; its OnAfterGetCurrRecord sees the line that is gone as xRec.
    fn part_reads_after_new_row(
        &mut self,
        st: &St,
        row: NewRow,
        rows: &[Vec<Value>],
        at: usize,
        line: Vec<Value>,
    ) -> Result<(), Signal> {
        if row != NewRow::Stored {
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
        if rows.is_empty() {
            for _ in 0..3 {
                self.land_on_new_line(st)?;
            }
            return Ok(());
        }
        let rec = self.page_rec(st);
        {
            let mut p = st.borrow_mut();
            (p.draft, p.dirty, p.cursor) = (false, false, Cursor::Row);
            p.agr_xrec = Some(line);
            if row == NewRow::Refused {
                (p.agcr_xrec, p.agcr_after_new) = (Some(rec.borrow().fields.to_vec()), false);
            }
        }
        if row == NewRow::Dropped {
            self.read_refilled_row(st, &rec, &rows[at])?;
        }
        let which = if row == NewRow::Refused { "=><" } else { "=>" };
        self.read_part_rows_after_new_row(st, rows, at, which)?;
        if row == NewRow::Dropped {
            // The blank line stands below the last row: AutoSplitKey numbers it after that row, and OnNewRecord sees the row
            // as xRec, as after `New()`.
            let last = rows[rows.len() - 1].clone();
            rec.borrow_mut().fields = last.clone().into();
            self.set_xrec_fields(st, last);
            self.land_on_new_line(st)?;
        } else if at > 0 && !self.declares(st, "onaftergetcurrrecord") {
            // It reads the row once more at the host's close (`CardNC_1Rows_VAL_UpdateTrue`, `CardNC_2Rows_VAL_UpdateTrue` `close log`).
            st.borrow_mut().reread_at_close = true;
        }
        Ok(())
    }

    /// UpdatePropagation Both and a typed row that is not stored: the host and its other parts read, the part keeps its line. A host
    /// or part of another shape keeps main's answer: only a host whose stored row changed, or a Document or ListPlus one, reads, and
    /// its other parts do not. `None`: not a shape of this rule.
    fn new_line_kept(
        &mut self,
        st: &St,
        host: &St,
        u: NewRowUpdate,
        list_host: Option<ListHostRows>,
        host_ok: bool,
    ) -> Result<Option<bool>, Signal> {
        let on_card = self.engine.object_facts[host.borrow().object as usize].page_type == Some(PageType::Card);
        let measured = host_ok && !u.saves && self.list_part(st);
        if !measured && !u.host_changed && (on_card || !self.pinned_part_host(host)) {
            return Ok(None);
        }
        if measured && (list_host.is_some() || on_card && !u.host_changed) {
            assume(Assumption::NewPartRowUpdate);
            st.borrow_mut().update_kept_line = !u.host_changed;
        }
        st.borrow_mut().refresh.cancel();
        self.host_reads_with_both(host, &u, list_host.as_ref())?;
        if measured {
            let (before, after) = Self::other_parts(host, st);
            self.parts_read_with_host(host, &before)?;
            self.parts_read_with_host(host, &after)?;
        }
        Ok(Some(true))
    }

    /// `host` has another part next to the updated one.
    fn has_second_part(host: &St) -> bool {
        host.borrow().parts.len() > 1
    }

    fn part_of_host_propagates_both(&self, host: &St, st: &St) -> bool {
        let control = st.borrow().host.as_ref().map(|(_, c)| *c);
        control.is_some_and(|c| self.part_propagates_both(host, c))
    }

    /// The view of `host`, a Worksheet or List page without OnFindRecord and OnNextRecord, when `st` is a ListPart of it. On its
    /// first row the host reads the rows of its first load (`A_*_R1of45_*` `item log`: 20 of 45 rows); on a later row it reads
    /// around its row (`A_*_R{2of2,2of3,3of4}_*`; corpus pull request 2724, "NPR Host Rows Tests", "NPR Host Rows SheetDef Tests",
    /// "NPR Host Rows List Tests" and "NPR Host Rows ListDef Tests"), in views of any length (same pull request, "NPR Host Counts
    /// Tests" `L_*` and `W_*`: 5 to 60 rows). With Both it reads at most one load of the rows before it. Not served: with Both, a
    /// row with more than a load before it whose load forward shows the end (Business Central reads on there, `W_*_45_45_*`), and
    /// a second part when `st` has no UpdatePropagation Both (Business Central reads the host before that part, `S_*_Def_*`).
    fn list_host_view(&mut self, host: &St, st: &St) -> Result<Option<ListHostRows>, Signal> {
        let both = self.part_of_host_propagates_both(host, st);
        let shape = self.is_list(host)
            && (!Self::has_second_part(host) || both)
            && (self.list_part_on_host(st, &PageType::Worksheet) || self.list_part_on_host(st, &PageType::List))
            && !self.declares(host, "onfindrecord")
            && !self.declares(host, "onnextrecord")
            && host.borrow().cursor == Cursor::Row;
        if !shape {
            return Ok(None);
        }
        let rec = self.page_rec(host);
        let (table, key) = (self.table(&rec)?, self.row_key(&rec)?);
        // The view up to one load past the host row, which is all the read order needs: a longer view is not read to its end.
        let mut limit = 2 * load_size();
        let (rows, at) = loop {
            let rows = self.view_rows(&rec, limit)?;
            let at = rows.iter().position(|r| Self::same_key(&table.primary_key(r), &key));
            if rows.len() < limit || at.is_some_and(|at| at + load_size() <= rows.len()) {
                break (rows, at);
            }
            limit *= 4;
        };
        // Without Both the host reads its row alone, at any place.
        let at = at.filter(|at| !both || *at <= load_size() || rows.len() - *at >= load_size());
        Ok(at.map(|at| ListHostRows { rows, at }))
    }

    /// After `New()` on a ListPart of a Worksheet or List page the part's triggers see the blank new line as xRec, as on the other
    /// hosts (`NPX R3 A List Tests` `new log` `L.AGCR(0 q=0 x=0)`).
    pub(super) fn blank_xrec_on_list_host(&mut self, st: &St) -> Result<bool, Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let Some(host) = host else {
            return Ok(false);
        };
        Ok(self.list_host_view(&host, st)?.is_some())
    }

    /// A part without OnAfterGetCurrRecord after its control's `CurrPage.Update` on the new row (corpus pull request 2724, `NPX NoAGCR
    /// Tests`): it reads the rows as a part with the trigger, without the reads of the current row. The first of these comes at the
    /// host's close when the update stored the row below another one (`CardNC_1Rows_VAL_UpdateTrue` `close log`). A changed host row changes
    /// nothing for the part (corpus PR 2724, "NPX Two Parts Tests" `NC_1Rows_UpdateTrue_HostChanged`). With Both only
    /// `Update(false)` is served.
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
        // With Both and `Update(true)` Business Central runs one of these reads before the next typed value's OnValidate
        // (`NPX R3 B NoAGCR Tests` `B_NoAGCR_*_UT_{Ins,Deny}` `qty log`) or at the close (`NPX Two Parts Tests`
        // `NCBoth_*_UpdateTrue_*`); what decides the moment is not measured: main's answer.
        if u.saves && u.both || Self::reads_in_view_order(&self.page_rec(st)) || !self.list_part(st) {
            return Ok(false);
        }
        if !u.stored {
            // A refused insert leaves no new line that OnNewRecord could see.
            return Ok(u.saves || !observes_new);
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

    /// With Both a Worksheet or List host (`list_host`, its view) reads it as a part reads its rows around the row it stands on:
    /// that row, the rows after it, then on a later row the row and the rows before it; then the row twice more (once more when it
    /// is the only row) and OnAfterGetCurrRecord (`NPX R3 A List Tests` `A_List_H3_Both_*_Chg` `item log`
    /// `H.AGR(t=2 x.t=1) H.AGR(t=1 x.t=2) H.AGR(t=1 x.t=1) H.AGR(t=2 x.t=1) H.AGR(t=2 x.t=2) H.AGCR(t=2 x.t=1)`). Another host reads its row.
    fn host_reads_with_both(
        &mut self,
        host: &St,
        u: &NewRowUpdate,
        list_host: Option<&ListHostRows>,
    ) -> Result<(), Signal> {
        match list_host {
            Some(view) => {
                self.set_xrec_fields(host, u.start.host_read.clone());
                // One load of the rows before its own, not every row back to the first (`W_*_45_22_*`: 20 of 21).
                let from = view.at.saturating_sub(load_size());
                self.read_part_rows_around(host, &view.rows[from..], view.at - from)?;
                if from > 0 {
                    host.borrow_mut().window.from_start = false;
                }
                Ok(())
            }
            None => self.host_reads_alone(host, u.start.host_read.clone()),
        }
    }

    /// The host reads its row again without its parts, its triggers seeing the row read before (`read`) as xRec.
    fn host_reads_alone(&mut self, host: &St, read: Vec<Value>) -> Result<(), Signal> {
        self.set_xrec_fields(host, read);
        host.borrow_mut().refresh.ask_host_reread(true);
        let r = self.run_refresh(host);
        host.borrow_mut().refresh.host_reread_done();
        r?;
        self.set_xrec(host);
        Ok(())
    }
}
