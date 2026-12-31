//! A host's own `CurrPage.Update` while its ListPart stands on a later row of its view: the part stays on that row.
//!
//! Pinned (corpus:"LT WF3 Host Update", al-runner issue 7194, same on all three majors) for a Document, Card or
//! ListPlus host with one linked ListPart of at most a window of rows, standing on its second or third row, that
//! declares only OnAfterGetRecord, after a host field's OnValidate called `CurrPage.Update(true)` or `Update(false)`
//! (WF3_*_FieldUpdateTrue, _FieldUpdateFalse: `Host.AGR;Part.AGR(2);Part.AGR(2);Part.AGR(3);Part.AGR(2);Part.AGR(1)`,
//! row 3: `Part.AGR(3);Part.AGR(3);Part.AGR(2);Part.AGR(1)`). The part reads its row, then walks as after its own
//! Update, without the two reads of the row at the end. Before a host action runs, each part whose line
//! `part_reload_landing.rs` serves reads its later row (`read_later_part_rows_before_action`); an Update in the action while
//! another such part stands on a later row is refused (`refuse_update_in_action`). A part that opened on the row its
//! OnOpenPage left Rec on and stands there still counts as on its first row here.

use super::part_reload_landing::ActionSave;
use super::pinned_shape::TestCall;
use super::*;
use crate::state::{TxWriteKind, WriteLogMark};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// A part's view (up to a window of rows) and the place of its row in it.
type LaterRow = (Vec<Vec<Value>>, usize);

/// The reread a Document host owes after a CardPart drilldown (`PageState::deferred_part_drilldown_refresh`).
#[derive(Debug, Clone)]
pub(crate) enum DeferredReread {
    /// The drilldown changed the stored header of this key. The next host SetValue (OpenEdit) or Value on this scan control (OpenNew) rereads it.
    Pending { key: Vec<Value>, scan: Option<usize> },
    /// A second drilldown on the part came while one was pending: no reread, and it sets no new one (not measured).
    Spent,
}

impl Session {
    /// corpus:"PAG CardPartDrilldown Tests"/DrilldownRefreshesTheHeaderBeforeTheNextScan: after a drilldown of a CardPart (UpdatePropagation = Both,
    /// corpus:page:"Probe Packing Document") that changed the stored header and called Update(false)
    /// (TestCardPartDrilldownRefresh1Fixture51737.al:23-32), the Document host the test opened with OpenEdit (:22) still shows
    /// the old value (:25), and its next SetValue validates against the stored header (:26-28). Measured sequence: the
    /// drilldown, reads of host fields, then the host's SetValue; every other test call on the page tree ends the pending
    /// reread (`end_deferred_host_reread`). The saved OpenNew variant before a variable control's Value write
    /// is measured by corpus PR 2104 and corpus PR 2373, datatypes/testpage/data-type/PAGONRefreshWorker.Codeunit.al:181.
    pub(super) fn defer_host_refresh_after_part_drilldown(&mut self, part: &St) -> Result<(), Signal> {
        let (host, index) = {
            let child = part.borrow();
            if !child.open
                || child.cursor != Cursor::Row
                || child.draft
                || child.dirty
                || !child.refresh.asked_by_update_false()
                || self.engine.object_facts[child.object as usize].page_type_lower() != "cardpart"
            {
                return Ok(());
            }
            let Some((host, index)) = child.host.as_ref().and_then(|(h, i)| h.upgrade().map(|h| (h, *i))) else {
                return Ok(());
            };
            (host, index)
        };
        if !self.clean_document_refresh_row(&host) || !self.has_source(part) {
            return Ok(());
        }
        let engine = self.engine();
        let saved_open_new = {
            let h = host.borrow();
            h.opened_by_test && h.mode == PageMode::New && h.draft_from_open && !h.modal
        };
        let scan = if saved_open_new {
            let Some(SavedScan::Drilling(idx)) = host.borrow_mut().saved_scan.replace(SavedScan::Spent) else {
                return Ok(());
            };
            if !self.saved_scan_document(&host, index, idx) {
                return Ok(());
            }
            Some(idx)
        } else {
            if !host.borrow().test_open_edit() || !self.unextended_unsubscribed(&host) {
                return Ok(());
            }
            None
        };
        let control = &page_of(&engine, &host).controls[index];
        if !matches!(control.prop("updatepropagation"), Some(ir::PropVal::Lit(v)) if v.eq_ignore_ascii_case("both")) {
            return Ok(());
        }
        let hrec = self.page_rec(&host);
        let crec = self.page_rec(part);
        let table = self.table(&hrec)?;
        if hrec.borrow().temporary
            || hrec.borrow().table != crec.borrow().table
            || !control.part_link.as_ref().is_some_and(|link| {
                matches!((table.keys[0].as_slice(), link.entries.as_slice()), ([key], [ir::LinkEntry::Field(child, parent)]) if key == child && key == parent)
                    && link.provider.is_none()
                    && link.view.is_none()
            })
        {
            return Ok(());
        }
        let key = self.row_key(&hrec)?;
        if saved_open_new && !matches!(key.as_slice(), [Value::Code(_)]) {
            return Ok(());
        }
        if Self::same_key(&key, &self.row_key(&crec)?)
            && self
                .stored_row(&hrec)?
                .is_some_and(|stored| !Self::same_values(&stored, &hrec.borrow().fields))
        {
            let mut h = host.borrow_mut();
            if h.deferred_part_drilldown_refresh.is_none() {
                h.deferred_part_drilldown_refresh = Some(DeferredReread::Pending { key, scan });
            }
        }
        Ok(())
    }

    fn clean_document_refresh_row(&self, st: &St) -> bool {
        let state = st.borrow();
        state.open
            && state.cursor == Cursor::Row
            && !state.draft
            && !state.dirty
            && state.host.is_none()
            && self.engine.object_facts[state.object as usize].page_type == Some(ir::PageType::Document)
            && self.has_source(st)
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
    }

    /// The test makes call `call` (method `method`) on page `st`: a pending reread of its page tree's host stays only for the
    /// measured next steps, a read of a host field and a SetValue of a host control (which takes it).
    /// On saved OpenNew only Value on the first scan's control keeps it. A different write ends it. A second drilldown leaves it `Spent`.
    pub(super) fn end_deferred_host_reread(st: &St, call: Option<TestCall>, method: PageMethod) {
        let Some(call) = call else { return };
        let (root, part) = Self::tree_root(st);
        let mut r = root.borrow_mut();
        // Corpus PR 2373, PAGONRefreshWorker.Codeunit.al: read-only host steps before
        // drilldown do not depend on the length or contents of the bounded call log.
        r.saved_scan = r.saved_scan.take().map(|scan| scan.before_call(part, call));
        if r.deferred_part_drilldown_refresh.is_none() {
            return;
        }
        let pending = r.deferred_part_drilldown_refresh.take();
        r.deferred_part_drilldown_refresh = match (part, call, pending) {
            (None, TestCall::Read, Some(DeferredReread::Pending { scan: Some(_), .. })) => None,
            (None, TestCall::Read, pending) => pending,
            (None, TestCall::Write(idx), Some(DeferredReread::Pending { key, scan })) => {
                let keep = match scan {
                    Some(first) => method == PageMethod::Value && first == idx,
                    None => method == PageMethod::SetValue,
                };
                keep.then_some(DeferredReread::Pending { key, scan })
            }
            (Some(_), TestCall::Other(PageMethod::DrillDown), _) => Some(DeferredReread::Spent),
            _ => None,
        };
    }

    pub(super) fn refresh_host_before_set_value(
        &mut self,
        st: &St,
        idx: usize,
        method: PageMethod,
    ) -> Result<(), Signal> {
        let pending = st.borrow_mut().deferred_part_drilldown_refresh.take();
        let Some(DeferredReread::Pending { key, scan }) = pending else {
            return Ok(());
        };
        if !self.clean_document_refresh_row(st) || !Self::same_key(&key, &self.row_key(&self.page_rec(st))?) {
            return Ok(());
        }
        if let Some(first) = scan {
            if method != PageMethod::Value
                || first != idx
                || !self.control_editable(st, idx)?
                || !self.control_enabled(st, idx)?
                || !self.control_visible(st, idx)?
            {
                return Ok(());
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenNewDocumentPartDrilldownRefresh);
        }
        st.borrow_mut().refresh.ask();
        self.run_refresh(st)
    }

    /// Whether `child` is a linked ListPart on a stored row of its view other than the first, within a window, and the view
    /// and its row: `None` when it is not (it then reads as before).
    pub(super) fn part_on_later_row(&mut self, child: &St) -> Result<Option<LaterRow>, Signal> {
        if !child.borrow().open || !self.has_source(child) || !self.is_list(child) {
            return Ok(None);
        }
        let (cursor, draft, dirty) = {
            let c = child.borrow();
            (c.cursor, c.draft, c.dirty)
        };
        if cursor != Cursor::Row || draft || dirty {
            return Ok(None);
        }
        // A part opened on the row its OnOpenPage left Rec on and standing there still is on its first row for main
        // (main reads it from row 1): its host's Update takes main's path, no refusal and no keep (review of runner PR
        // 10543, round 8c; the shape the cells of probe PR 2201 pages/parts/PartOpenMovedRecWalksUpdate.al measure is
        // served before, `moved_rec_update_in_action_served`).
        if self.moved_rec_part_kept(child)? {
            return Ok(None);
        }
        let rec = self.page_rec(child);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let table = self.table(&rec)?;
        let held = self.row_key(&rec)?;
        let at = rows.iter().position(|r| Self::same_key(&table.primary_key(r), &held));
        Ok(match at {
            Some(at) if at > 0 => Some((rows, at)),
            _ => None,
        })
    }

    /// The part's row triggers are OnAfterGetRecord alone (the only shape the corpus pins; a part with OnAfterGetCurrRecord,
    /// OnFindRecord or OnNextRecord reads differently or is not pinned).
    pub(super) fn declares_only_after_get_record(&self, child: &St) -> bool {
        self.declares(child, "onaftergetrecord")
            && !self.declares(child, "onaftergetcurrrecord")
            && !self.declares(child, "onfindrecord")
            && !self.declares(child, "onnextrecord")
    }

    /// The host's refresh after its own `CurrPage.Update` (not from an action) with one open ListPart on a later row: the part
    /// reads as pinned in the module comment. Returns whether it handled the parts; any other shape reads as before.
    pub(super) fn host_update_keeps_part_row(&mut self, st: &St) -> Result<bool, Signal> {
        let parts: Vec<St> = st
            .borrow()
            .parts
            .iter()
            .filter(|(_, c)| c.borrow().open)
            .map(|(_, c)| c.clone())
            .collect();
        let host_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        if parts.len() != 1
            || !st.borrow().hidden_parts.is_empty()
            || !matches!(
                host_type,
                Some(al_ir::PageType::Document | al_ir::PageType::Card | al_ir::PageType::ListPlus)
            )
        {
            return Ok(false);
        }
        let child = &parts[0];
        if !self.declares_only_after_get_record(child) {
            return Ok(false);
        }
        let Some((rows, at)) = self.part_on_later_row(child)? else {
            return Ok(false);
        };
        if exceeds_a_load(rows.len()) {
            return Ok(false);
        }
        self.read_other_part_rows_around(child, &rows, at)?;
        Ok(true)
    }

    /// `st` is a Document, Card or ListPlus page that is no part itself.
    pub(super) fn top_level_document_host(&self, st: &St) -> bool {
        let s = st.borrow();
        s.host.is_none()
            && matches!(
                self.engine.object_facts[s.object as usize].page_type,
                Some(al_ir::PageType::Document | al_ir::PageType::Card | al_ir::PageType::ListPlus)
            )
    }

    /// Whether the page of `st` declares a row trigger, or a find trigger that serves its rows.
    pub(super) fn declares_row_or_find_trigger(&self, st: &St) -> bool {
        [
            "onaftergetrecord",
            "onaftergetcurrrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .iter()
        .any(|t| self.declares(st, t))
    }

    /// [`Self::save_edit_and_refresh`] before an action. A host without row triggers saves its edit and does not read a part
    /// again that the action reads first (`read_later_part_rows_before_action`): `A dirty host adds only its save trigger`
    /// (assumed, corpus PR 3123 cells `r20 A E r20 r30 r20 r10` for an action with and without OnAction).
    pub(super) fn save_edit_before_action_keeping_parts(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let engine = self.engine();
        let reads = page_of(&engine, st).controls[idx].trigger("onaction").is_some()
            || !self.ext_action_triggers(st, idx, "onbeforeaction").is_empty()
            || !self.ext_after_action(st, idx).is_empty();
        let parts = st.borrow().parts.clone();
        let mut kept = Vec::new();
        // The save of a host with both row triggers reads no part; when it changes the link, the load of a part with
        // OnAfterGetRecord alone is the load of the action too (corpus PR 3123 cells `TA_m_ok`, `TA_m_ee`).
        let mut relinked = Vec::new();
        let bare = !self.declares_row_or_find_trigger(st);
        let both = self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord");
        if reads && self.top_level_document_host(st) && (bare || both) {
            for (control, child) in &parts {
                if self.declares(child, "onaftergetrecord")
                    && (bare || self.declares_only_after_get_record(child))
                    && self.part_held_line(st, *control, child)?.is_some()
                    && !self.part_needs_a_further_load(child)?
                {
                    if both {
                        relinked.push((*control, child.clone()));
                        continue;
                    }
                    assume(Assumption::SubformKeepsShownLine);
                    child.borrow_mut().action_save = ActionSave::Saving(None);
                    kept.push(child.clone());
                }
            }
        }
        let saved = self.save_edit_and_refresh(st);
        // The load after the action is by the link values the save left, from the held line (`part_reload_landing.rs`).
        for child in kept {
            let mut c = child.borrow_mut();
            c.action_save = match std::mem::take(&mut c.action_save) {
                ActionSave::Saving(Some(load)) => ActionSave::Saved(load),
                _ => ActionSave::None,
            };
        }
        saved?;
        for (control, child) in relinked {
            if let (link, false) = self.part_link_now(st, control, &child)? {
                child.borrow_mut().action_save = ActionSave::Saved(link);
            }
        }
        Ok(())
    }

    /// Before an action of the host runs, and before the host's own read, each part with only OnAfterGetRecord whose line the
    /// rule serves (`part_held_line`) reads the later row it stands on (WF3_*_Action `Part.AGR(2);Host.AGR;Double.A;...`,
    /// whatever the action does). `clean_host`: the test typed nothing into the host's row before the action.
    pub(super) fn read_later_part_rows_before_action(&mut self, st: &St, clean_host: bool) -> Result<(), Signal> {
        let parts = st.borrow().parts.clone();
        let only_part = parts.len() == 1 && st.borrow().hidden_parts.is_empty();
        for (control, child) in &parts {
            child.borrow_mut().read_before_host_action = false;
            // Only a part whose line the rule serves: another part keeps main's reads.
            if self.declares_only_after_get_record(child)
                && self.part_held_line(st, *control, child)?.is_some()
                && !self.part_needs_a_further_load(child)?
            {
                // WF3_*_Action pins it for the one part of its clean host, linked by field() alone. The read comes before OnAction,
                // so what the action does later cannot change it.
                let pinned =
                    clean_host && only_part && self.link_by_fields_only(st, *control) && self.part_without_view(child);
                let read = self.read_later_part_row(child, pinned)?;
                child.borrow_mut().read_before_host_action = read;
            }
        }
        Ok(())
    }

    /// Reads the row `child` stands on when it is a later row of its view, and says whether it did; `pinned`: the corpus holds
    /// this read, on a view of at most three lines.
    pub(super) fn read_later_part_row(&mut self, child: &St, pinned: bool) -> Result<bool, Signal> {
        let Some((rows, at)) = self.part_on_later_row(child)? else {
            return Ok(false);
        };
        if !pinned || rows.len() > 3 {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SubformKeepsShownLine);
        }
        let rec = self.page_rec(child);
        self.read_refilled_row(child, &rec, &rows[at])?;
        Ok(true)
    }

    /// `CurrPage.Update` inside a host action while a part stands on a later row that the action did not read first
    /// (`read_later_part_rows_before_action`): refused.
    pub(super) fn refuse_update_in_action(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().running_action.is_none() || self.moved_rec_update_in_action_served(st) {
            return Ok(());
        }
        let parts = st.borrow().parts.clone();
        for (_, child) in &parts {
            // Only the shape the field cases pin; other parts read as before (corpus:"LT Y37 LF Tests"/LT_C311_Link_ValueChangedOnPage
            // LT_C311_Link_ValueChangedOnPage and corpus:"LT QJ Part Propagation Tests"/RP_SharedState_TestCodeChangesState pass through
            // an action's Update with parts that declare OnAfterGetCurrRecord).
            if self.declares_only_after_get_record(child)
                && self.part_on_later_row(child)?.is_some()
                && !child.borrow().read_before_host_action
            {
                return unsupported(
                    "CurrPage.Update in a host action while a part stands on a row other than its first (BC reads the part before the action runs; not modelled)",
                );
            }
        }
        Ok(())
    }
}

/// An attempt stays spent on failure or on a second write. Only a completed Value assignment
/// on the saved row can supply the control for the one pending drilldown.
#[derive(Debug, Clone)]
pub(crate) enum SavedScan {
    /// The write is running; the end of the write log and the key of `Rec`'s row when its validation began.
    Writing(WriteLogMark, Rc<[Value]>),
    /// The write is running, and its validation's `Rec` modified its row before it asked for `CurrPage.Update`.
    Updated,
    Written(usize),
    Checking(usize),
    Finding(usize),
    Drilling(usize),
    Spent,
}

impl SavedScan {
    fn before_call(self, part: Option<usize>, call: TestCall) -> Self {
        // Corpus PR 2373, PAGONRefreshWorker.Codeunit.al:495-680. First can keep the
        // scanned header or move to another. At drilldown the live host and cue keys
        // must agree. Neither the number of rows nor an earlier assertion picks the key.
        match (self, part, call) {
            (Self::Written(i), None, TestCall::Read | TestCall::Other(PageMethod::AssertEquals)) => Self::Checking(i),
            (Self::Written(i), None, TestCall::Page(PageMethod::First)) => Self::Finding(i),
            (Self::Written(i), Some(_), TestCall::Other(PageMethod::DrillDown)) => Self::Drilling(i),
            _ => Self::Spent,
        }
    }
}

impl Session {
    pub(super) fn finish_scan_first(st: &St, answer: &Result<Value, Signal>) {
        let mut state = st.borrow_mut();
        if let Some(SavedScan::Finding(idx)) = state.saved_scan {
            state.saved_scan = Some(if matches!(answer, Ok(Value::Boolean(true))) {
                SavedScan::Written(idx)
            } else {
                SavedScan::Spent
            });
        }
    }

    pub(super) fn begin_saved_scan(
        &self,
        st: &St,
        call: Option<TestCall>,
        method: PageMethod,
        target: &ControlTarget,
    ) -> Option<SavedScan> {
        if let Some(SavedScan::Checking(scan)) = st.borrow().saved_scan
            && let ControlTarget::Control(idx) = target
        {
            let engine = self.engine();
            // Corpus PR 2373 reads the host's field controls and the validated scan variable.
            // Only success restores Written.
            let binding = &page_of(&engine, st).controls.get(*idx)?.binding;
            return (matches!(method, PageMethod::Value | PageMethod::AssertEquals)
                && (*idx == scan || matches!(binding, ir::Binding::Field(_))))
            .then_some(SavedScan::Written(scan));
        }
        let Some(TestCall::Write(idx)) = call else { return None };
        let engine = self.engine();
        if st.borrow().mode != PageMode::New
            || !st.borrow().opened_by_test
            || !matches!(page_of(&engine, st).controls.get(idx)?.binding, ir::Binding::Var(_))
            || engine.object_facts[st.borrow().object as usize].page_type != Some(ir::PageType::Document)
        {
            return None;
        }
        let eligible = method == PageMethod::Value;
        let mark = self.tx.write_log_mark();
        let has_source = self.has_source(st);
        let mut state = st.borrow_mut();
        if state.saved_scan.replace(SavedScan::Spent).is_none()
            && eligible
            && has_source
            && state.draft_from_open
            && !state.modal
        {
            state.saved_scan = Some(SavedScan::Writing(mark, Rc::from([])));
            Some(SavedScan::Written(idx))
        } else {
            None
        }
    }

    /// The scan's OnValidate starts: a save the page made before it is not the validation's.
    pub(super) fn note_saved_scan_validating(&self, st: &St) {
        if matches!(st.borrow().saved_scan, Some(SavedScan::Writing(..))) {
            // A row without a readable key stays empty, which no key equals.
            let row = self.row_key(&self.page_rec(st)).unwrap_or_default();
            st.borrow_mut().saved_scan = Some(SavedScan::Writing(self.tx.write_log_mark(), row.into()));
        }
    }

    /// Whether the page's `Rec` variable itself modified the row it stands on since `mark`, by the write log. A write by
    /// another variable that `Rec` then reads is not measured, and a Commit since `mark` empties the log.
    fn rec_modified_its_row(&self, st: &St, mark: WriteLogMark) -> bool {
        let rec = self.page_rec(st);
        let Ok(table) = self.table(&rec) else { return false };
        let writer = Rc::as_ptr(&rec) as usize;
        let r = rec.borrow();
        let key = crate::sqltime::rounded_key(&table.primary_key(&r.fields));
        self.tx.writes_since(mark).is_some_and(|writes| {
            writes.iter().any(|w| {
                w.kind == TxWriteKind::Modify
                    && w.table == table.object
                    && w.company == r.company
                    && crate::records::same_key(&w.pk, &key)
                    && w.by.is_some_and(|by| by.writer == writer)
            })
        })
    }

    /// `CurrPage.Update` on a page whose scan is running. Only `Update(false)` after `Rec` already modified its row
    /// counts: the page's own save after the trigger is not the measured `Modify`, and an update that saves (`save`) is
    /// not measured.
    pub(super) fn note_saved_scan_update(&self, st: &St, save: bool) {
        let scan = st.borrow().saved_scan.clone();
        let next = match scan {
            Some(SavedScan::Writing(..) | SavedScan::Updated) if save => SavedScan::Spent,
            Some(SavedScan::Writing(mark, row))
                if self
                    .row_key(&self.page_rec(st))
                    .is_ok_and(|now| Self::same_key(&now, &row))
                    && self.rec_modified_its_row(st, mark) =>
            {
                SavedScan::Updated
            }
            _ => return,
        };
        st.borrow_mut().saved_scan = Some(next);
    }

    /// A scan counts only when its validation stored the page's row, then asked for `CurrPage.Update`, and left no
    /// unsaved edit.
    pub(super) fn finish_saved_scan(st: &St, next: SavedScan, success: bool) {
        let mut state = st.borrow_mut();
        let done = match state.saved_scan {
            Some(SavedScan::Updated) => !state.dirty,
            Some(SavedScan::Checking(_)) => true,
            _ => false,
        };
        state.saved_scan = Some(
            if success && state.trigger_errors.is_empty() && state.errors.is_empty() && done {
                next
            } else {
                SavedScan::Spent
            },
        );
    }

    /// The structure the OpenNew reread is served on, the one corpus PRs 2104 and 2373 measured (their host page
    /// "Probe Packing Document"; object and member names are free): exactly one page extension, which has no code,
    /// property or subscriber, modifies no control and adds exactly one field bound to a table field; a host whose
    /// OnAfterGetCurrRecord only copies fields of Rec into variables, without OnAfterGetRecord, subscriber or hidden
    /// part; a scan control with OnValidate; the drilldown's part (control `link`) and exactly two other part controls,
    /// one before and one after it, showing the same page, each shown, linked without a provider and open as a ListPart.
    /// No control of the host has a computed property; all three parts are quiet (`quiet_part`), the ListParts also
    /// `quiet_list`. Any other host keeps its old row (al-runner issue 12295).
    fn saved_scan_document(&self, host: &St, link: usize, scan: usize) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let page = page_of(&engine, host);
        let [ext] = page.extensions.as_slice() else {
            return false;
        };
        let layout = &engine.program.objects[*ext];
        let added: Vec<_> = page.controls.iter().filter(|c| c.owner.is_some()).collect();
        let one_field = matches!(added.as_slice(), [c] if c.kind == ir::ControlKind::Field
            && matches!(c.binding, ir::Binding::Field(_)));
        let unmodified = page
            .controls
            .iter()
            .all(|c| c.ext_modifies.is_empty() && c.ext_replaced.is_empty() && c.caption_modifies.is_empty());
        if layout.written_routines().next().is_some()
            || !layout.properties.is_empty()
            || engine.events.any_subscriber_of(*ext)
            || !one_field
            || !unmodified
            || !copies_rec_fields_only(&engine.program, object)
            || engine.events.any_subscriber_of(object)
            || !page
                .controls
                .get(scan)
                .is_some_and(|c| c.trigger("onvalidate").is_some())
            || self.declares(host, "onaftergetrecord")
            || !literal_props(page)
            || !host.borrow().hidden_parts.is_empty()
        {
            return false;
        }
        // A part with Visible = false is not among the open parts, so every part control of the page is read: neither it
        // nor a group around it sets Visible to anything but true.
        let always_shown = |mut i: usize| loop {
            let c = &page.controls[i];
            let shown = c
                .prop("visible")
                .is_none_or(|v| matches!(v, ir::PropVal::Lit(t) if t.eq_ignore_ascii_case("true")));
            if !shown {
                break false;
            }
            let Some(parent) = c.parent else { break true };
            i = parent;
        };
        let parts = host.borrow().parts.clone();
        let others: Vec<_> = page
            .controls
            .iter()
            .enumerate()
            .filter(|(i, c)| c.part_page.is_some() && *i != link)
            .collect();
        let [(before, first), (after, second)] = others.as_slice() else {
            return false;
        };
        if !(*before < link && link < *after && first.part_page == second.part_page) {
            return false;
        }
        parts.iter().any(|(at, child)| *at == link && self.quiet_part(child))
            && others.iter().all(|&(i, c)| {
                let linked = c
                    .part_link
                    .as_ref()
                    .is_some_and(|l| !l.entries.is_empty() && l.provider.is_none());
                linked
                    && always_shown(i)
                    && parts.iter().any(|(at, child)| {
                        *at == i
                            && self.engine.object_facts[child.borrow().object as usize].page_type_lower() == "listpart"
                            && self.is_list(child)
                            && self.quiet_part(child)
                            && self.quiet_list(child)
                    })
            })
    }

    /// A part page the host's reread runs no code of: no page extension, subscriber, page trigger or computed property.
    fn quiet_part(&self, part: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, part);
        self.unextended_unsubscribed(part) && page.triggers.is_empty() && literal_props(page)
    }

    /// A ListPart whose refill runs no code either: no control trigger, and a source table without code, extension or
    /// subscriber (the refill of an empty part validates the link field).
    fn quiet_list(&self, part: &St) -> bool {
        let engine = self.engine();
        let Ok(table) = self.table(&self.page_rec(part)) else {
            return false;
        };
        page_of(&engine, part).controls.iter().all(|c| c.triggers.is_empty())
            && engine.program.objects[table.object as usize]
                .written_routines()
                .next()
                .is_none()
            && engine.program.objects[table.object as usize]
                .table
                .as_ref()
                .is_some_and(|t| t.extensions.is_empty())
            && !engine.events.any_subscriber_of(table.object as usize)
    }
}

/// Every control property of the page is written as a literal: the reread evaluates computed ones.
fn literal_props(page: &ir::Page) -> bool {
    page.controls
        .iter()
        .all(|c| c.props.iter().all(|(_, v)| matches!(v, ir::PropVal::Lit(_))))
}

/// Whether the page's OnAfterGetCurrRecord has statements and each assigns a local or global variable from a field of
/// `Rec`, so that running it again calls, writes and shows nothing.
fn copies_rec_fields_only(program: &ir::Program, object: usize) -> bool {
    fn field_of(e: &ir::Expr, rec: usize) -> bool {
        match e {
            ir::Expr::Convert(_, a) => field_of(a, rec),
            ir::Expr::Load(ir::Place::Field(base, _)) => matches!(base.as_ref(), ir::Place::Global(g) if *g == rec),
            _ => false,
        }
    }
    let o = &program.objects[object];
    let (Some(rec), Some(page)) = (o.rec_slot, o.page.as_ref()) else {
        return false;
    };
    let Some(body) = page
        .triggers
        .iter()
        .find(|(n, _)| n == "onaftergetcurrrecord")
        .and_then(|(_, r)| o.routines.get(*r))
    else {
        return false;
    };
    let mut statements = body
        .body
        .stmts()
        .iter()
        .filter(|s| !matches!(s, ir::Stmt::Pos(_)))
        .peekable();
    statements.peek().is_some()
        && statements.all(|s| match s {
            ir::Stmt::Assign(ir::Place::Local(_), e) => field_of(e, rec),
            ir::Stmt::Assign(ir::Place::Global(g), e) => *g != rec && Some(*g) != o.xrec_slot && field_of(e, rec),
            _ => false,
        })
}
