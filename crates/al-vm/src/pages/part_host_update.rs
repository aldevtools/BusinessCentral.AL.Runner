//! A host's own `CurrPage.Update` while its ListPart stands on a later row of its view: the part stays on that row.
//!
//! Pinned (corpus:"LT WF3 Host Update", al-runner issue 7194, same on all three majors) for a Document, Card or
//! ListPlus host with one linked ListPart of at most a window of rows, standing on its second or third row, that
//! declares only OnAfterGetRecord, after a host field's OnValidate called `CurrPage.Update(true)` or `Update(false)`
//! (WF3_*_FieldUpdateTrue, _FieldUpdateFalse: `Host.AGR;Part.AGR(2);Part.AGR(2);Part.AGR(3);Part.AGR(2);Part.AGR(1)`,
//! row 3: `Part.AGR(3);Part.AGR(3);Part.AGR(2);Part.AGR(1)`). The part reads its row, then walks as after its own
//! Update, without the two reads of the row at the end. After a host action that calls Update, BC reads the part before
//! the action runs; that needs a look into the action, so the Update is refused there (`refuse_update_in_action`). A
//! part that opened on the row its OnOpenPage left Rec on and stands there still is on its first row for main: it takes
//! main's path here.

use super::pinned_shape::TestCall;
use super::*;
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
    /// is measured by corpus PR 2104, datatypes/testpage/data-type/PAGONRefreshWorker.Codeunit.al:178,202.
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
            if !self.saved_scan_document(&host, part, index, idx) {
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
        if let Some(scan) = r.saved_scan {
            r.saved_scan = Some(scan.before_call(part, call));
        }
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
    fn part_on_later_row(&mut self, child: &St) -> Result<Option<LaterRow>, Signal> {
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
    fn declares_only_after_get_record(&self, child: &St) -> bool {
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
        // A part of a lookup that follows the rule for its row reads the same rows here and leaves its own row pending after them.
        if self.is_landed_part(child) {
            self.update_ends_landing(child, true)?;
        }
        self.read_other_part_rows_around(child, &rows, at)?;
        Ok(true)
    }

    /// `CurrPage.Update` inside a host action while a part stands on a later row: BC reads the part before the action runs,
    /// which is known only by looking into the action (WF3_*_Action `Part.AGR(2);Host.AGR;Double.A;...`). Refused.
    pub(super) fn refuse_update_in_action(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().running_action.is_none() || self.moved_rec_update_in_action_served(st) {
            return Ok(());
        }
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
        for child in &parts {
            // Only the shape the field cases pin; other parts read as before (corpus:"LT Y37 LF Tests"/LT_C311_Link_ValueChangedOnPage
            // LT_C311_Link_ValueChangedOnPage and corpus:"LT QJ Part Propagation Tests"/RP_SharedState_TestCodeChangesState pass through
            // an action's Update with parts that declare OnAfterGetCurrRecord).
            if self.declares_only_after_get_record(child) && self.part_on_later_row(child)?.is_some() {
                return unsupported(
                    "CurrPage.Update in a host action while a part stands on a row other than its first (BC reads the part before the action runs; not modelled)",
                );
            }
        }
        Ok(())
    }
}

// Corpus PR 2104, datatypes/testpage/data-type/PAGONRefreshWorker.Codeunit.al:9-173,178,202. Only these bodies
// can observe the extra reread. Bind object names, keeping the links and calls consistent.
const SCAN_DOCUMENT: &[&str] = &[
    "PageType = Document",
    "SourceTable = \"«H»\"",
    "ApplicationArea = All",
    "group General in - {}",
    "field No in General = No. {applicationarea=All}",
    "field PackageCode in General = Package Code {applicationarea=All}",
    "field Description in General = Description {applicationarea=All}",
    "field Scan in General = var ScanText: Text {applicationarea=All}",
    "  trigger onvalidate: begin ValidateScan(); CurrPage.Update(false); end",
    "field ScannedPackage in General = Scanned Package {applicationarea=All}",
    "part FirstLines in - page «P» link Header No. = field(No.) {applicationarea=All; subpagelink=\"Header No.\" = field(\"No.\")}",
    "part PackageActions in - page «A» link No. = field(No.) {applicationarea=All; subpagelink=\"No.\" = field(\"No.\"); updatepropagation=Both}",
    "part SecondLines in - page «P» link Header No. = field(No.) {applicationarea=All; subpagelink=\"Header No.\" = field(\"No.\")}",
    "trigger onaftergetcurrrecord: begin CurrentDescription := Rec.\"Description\"; end",
];
const SCAN_GLOBALS: &[&str] = &[
    "var ScanText: Text",
    "var CurrentDescription: Text[50]",
    "local procedure ValidateScan(): var Worker: Codeunit \"«W»\"; begin Worker.ApplyScan(Rec); ScanText := ''; CurrPage.Update(false); end",
];
const SCAN_HEADER: &[&str] = &[
    "field 1 \"No.\": Code[20]",
    "field 2 \"Description\": Text[50]",
    "field 3 \"Package Code\": Code[20]",
    "field 4 \"Scanned Package\": Code[20]",
    "key \"No.\" {}",
    "trigger OnInsert: begin if (Rec.\"No.\" = '') then begin Rec.\"No.\" := 'AUTO'; end; Rec.\"Package Code\" := 'FIRST'; end",
];
const SCAN_ACTIONS: &[&str] = &[
    "PageType = CardPart",
    "SourceTable = \"«H»\"",
    "ApplicationArea = All",
    "cuegroup Commands in - {}",
    "field NewPackage in Commands = var Count: Integer {applicationarea=All}",
    "  trigger ondrilldown: var Header: Record \"«H»\"; begin Rec.FilterGroup(4); Header.Get(Rec.GetRangeMax(field#0)); Rec.FilterGroup(0); Header.\"Package Code\" := 'SECOND'; Header.Modify(true); CurrPage.Update(false); end",
];
const SCAN_LINES: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "ApplicationArea = All",
    "repeater Lines in - {}",
    "field LineNo in Lines = Line No. {applicationarea=All}",
];
const SCAN_LINE: &[&str] = &[
    "field 1 \"Header No.\": Code[20]",
    "field 2 \"Line No.\": Integer",
    "key \"Header No.\", \"Line No.\" {}",
];
const SCAN_WORKER: &[&str] = &[
    "procedure ApplyScan(var Header: Record \"«H»\"): begin Header.\"Scanned Package\" := Header.\"Package Code\"; Header.Modify(); end",
];

/// An attempt stays spent on failure or on a second write. Only a completed Value assignment
/// on the saved row can supply the control for the one pending drilldown.
#[derive(Debug, Clone, Copy)]
pub(crate) enum SavedScan {
    Writing,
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
            // The complete layout check in saved_scan_document limits these to the
            // four host fields and the validated scan variable. Only success restores Written.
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
        let mut state = st.borrow_mut();
        if state.saved_scan.replace(SavedScan::Spent).is_none() && eligible && state.draft_from_open && !state.modal {
            state.saved_scan = Some(SavedScan::Writing);
            Some(SavedScan::Written(idx))
        } else {
            None
        }
    }

    pub(super) fn finish_saved_scan(st: &St, next: SavedScan, success: bool) {
        let mut state = st.borrow_mut();
        state.saved_scan = Some(
            if success
                && state.trigger_errors.is_empty()
                && state.errors.is_empty()
                && matches!(state.saved_scan, Some(SavedScan::Writing | SavedScan::Checking(_)))
            {
                next
            } else {
                SavedScan::Spent
            },
        );
    }

    /// The host has one row trigger, the field-only layout extension and exactly two
    /// ListParts around the cue. Check the validate helper, worker, drilldown and both tables.
    fn saved_scan_document(&self, host: &St, part: &St, link: usize, scan: usize) -> bool {
        use pinned_body::{Names, object_code_reads_as, page_is, page_lines_with_field, page_table, table_is};
        let engine = self.engine();
        let program = &engine.program;
        let object = host.borrow().object as usize;
        let action = part.borrow().object as usize;
        let page = page_of(&engine, host);
        let [ext] = page.extensions.as_slice() else {
            return false;
        };
        let layout = &program.objects[*ext];
        if layout.written_routines().next().is_some()
            || !layout.properties.is_empty()
            || page
                .controls
                .iter()
                .any(|c| !c.ext_modifies.is_empty() || !c.ext_replaced.is_empty() || !c.caption_modifies.is_empty())
            || engine.events.any_subscriber_of(object)
            || engine.events.any_subscriber_of(*ext)
        {
            return false;
        }
        let fields: Vec<_> = page
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| c.owner.is_some())
            .collect();
        let [(field, added)] = fields.as_slice() else {
            return false;
        };
        if !matches!(added.binding, ir::Binding::Field(_))
            || !page
                .controls
                .get(scan)
                .is_some_and(|c| c.trigger("onvalidate").is_some())
        {
            return false;
        }
        let parts: Vec<_> = page
            .controls
            .iter()
            .enumerate()
            .filter_map(|(i, c)| c.part_page.map(|p| (i, p)))
            .collect();
        let [(_, lines), (idx, child), (_, last)] = parts.as_slice() else {
            return false;
        };
        if lines != last || *idx != link || *child != action {
            return false;
        }
        let (Some(header), Some(line)) = (page_table(program, object), page_table(program, *lines)) else {
            return false;
        };
        if page_table(program, action) != Some(header) {
            return false;
        }
        let (mut calls, mut names) = (Vec::new(), Names::default());
        let Some(body) = page_lines_with_field(program, object, &mut calls, Some(*field)) else {
            return false;
        };
        if !names.lines_are(&body, SCAN_DOCUMENT)
            || !object_code_reads_as(program, object, SCAN_GLOBALS, &mut calls, &mut names)
            || !table_is(&engine, header, SCAN_HEADER, &mut calls, &mut names)
            || !page_is(&engine, action, SCAN_ACTIONS, &mut calls, &mut names)
            || !object_code_reads_as(program, action, &["var Count: Integer"], &mut calls, &mut names)
            || !page_is(&engine, *lines, SCAN_LINES, &mut calls, &mut names)
            || !object_code_reads_as(program, *lines, &[], &mut calls, &mut names)
            || !table_is(&engine, line, SCAN_LINE, &mut calls, &mut names)
        {
            return false;
        }
        let [(caller, _), (worker, _)] = calls.as_slice() else {
            return false;
        };
        let app = program.objects[object].app;
        let mut nested = Vec::new();
        *caller == object
            && !self.of_microsoft_app(app)
            && [*worker, *ext, *lines, action, header, line]
                .iter()
                .all(|i| program.objects[*i].app == app)
            && !engine.events.any_subscriber_of(*worker)
            && object_code_reads_as(program, *worker, SCAN_WORKER, &mut nested, &mut names)
            && nested.is_empty()
    }
}
