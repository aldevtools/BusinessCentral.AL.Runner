//! What the first test call on a part stores (al-runner issues 10828, 11600 and 11696): `store_pending_at_first_part_call`,
//! asked by `first_part_access` (`parts.rs`) for every call but a SetValue or `.Value :=`, whose write paths save on their own.
//!
//! The first call on a part since its host opened, whatever the call is (a read, a move, New(), a filter, an action, Visible()),
//! first stores what is pending on the page:
//! - an edited or a new row of another part, whether the called part stands in the content area or in the FactBoxes (E_*);
//! - the host row, when the called part stands in the content area: an edited stored row is modified (A_*, B_*, C_Card_SetBack,
//!   also when a changed value was set back), a new row whose key was typed is inserted (D_*). A part in the FactBoxes leaves the
//!   host's edit for Close (A_Card_Fbx*, D_Card_FbxValue).
//!
//! A SetValue of the value the row holds changes nothing, so there is nothing to store, at the call or at Close
//! (PendingRowsPartShapes.al Same_*_Once_*, `holds_stored_values`).
//!
//! A later call on the same part stores nothing (B_Card_LinesReached_Lines); the first call on another part does
//! (B_*_LinesReached_Others). The link of the part, its page type, the host's triggers and the route that opened the host do
//! not change the answer. The cells are codeunit "PPH Tests" of the probe the assumption entries name.
//!
//! A row such a call stored is held after a later edit in the same control: no part call and no write to a part stores it, Close
//! does (F_*, H_Card_Name_Name_*, also on another row, H_Card_Name_Next_Name_Others). An edit in another control, or a write
//! to a part in between, ends that (H_Card_Name_Qty_Others, H_Card_Name_OthersSetValue_Name_Extras): `held_until_close`. When a held
//! row waits at Close, the host is stored before its parts (C_Card_HeldSibling_*, `close_saves_held_edit_first`).
//!
//! A duplicate Insert of the triggers of such a save fails nothing: its error waits, and Close raises it (D_*, E_*,
//! `take_insert_error_left_by_page`). The page's own reads of its parts leave it waiting (`parts_read_past_waiting_insert`).
//!
//! A save that fails is swallowed (`part_save_swallowed.rs` `swallow_part_call_save`). The insert
//! of a new host nothing was typed into is another rule (`new_host_on_part_access`). A part without a source table has its own
//! rule, `sourceless_part_first_call`, under assumption `sourceless-part-first-call-no-save` (corpus PRs 2519 and 2646).

use super::close_save_failed::Route;
use super::new_row_focus::TypedRow;
use super::pinned_body::{Callees, Names, callees_deep_are, page_lines, page_table};
use super::pinned_shape::{PartStep, PinnedPart, TestCall};
use super::state::{SavedAtPartCall, SavesAtPartCall};
use super::*;
use crate::records::DeferredKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// Page 62582 "LT NSC Part" (NoSourcePartTypedCallPages.al:9).
const SOURCELESS_PART: &[&str] = &[
    "PageType = CardPart",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field PartNote in - = var PartNote: Text {applicationarea=All}",
    "trigger onopenpage: begin PartNote := 'note'; end",
];

/// `Add` of codeunit 53001 "SH Trace", the one procedure the cells' host trigger calls.
const TRACE_ADD: &[&str] = &[
    "\"«L»\".Add: var Entry: Record \"«E»\"; begin Lines.Add(Line); if AlsoToTable then begin Entry.\"Line\" := CopyStr(Line, 1, 250); \
     Entry.Insert(); end; end",
];

impl Session {
    /// The first test call on part `child` of `host` stores what is pending on the page (module header). `Ok(true)`: the
    /// host's pending row had its measured answer; `Ok(false)`: nothing was pending on the host, or its shape is not measured.
    pub(super) fn store_pending_at_first_part_call(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        field_read: bool,
    ) -> Result<bool, Signal> {
        if field_read {
            self.assume_early_stored(host);
        }
        if !self.measured_first_part_call(host, child) {
            return Ok(false);
        }
        let list = self.is_list(host);
        if !list {
            for sibling in Self::pending_siblings(host, child) {
                // BC never stores a row typed into a part in the FactBoxes (Shape_Fbx*_Notes*): the runner's Close still does.
                if !self.holds_stored_values(&sibling) && !self.part_in_factboxes(host, &sibling) {
                    let shown = field_read && self.same_table(child, &sibling)?;
                    let assumption = Assumption::FirstPartCallStoresPendingRow;
                    self.store_early_flagged(host, &sibling, assumption, shown)?;
                }
            }
        }
        let (edited, new) = {
            let h = host.borrow();
            let keyed = !h.typed_before_key && !h.new_host_part_rows;
            (
                h.dirty && !h.draft && h.cursor == Cursor::Row,
                h.dirty && h.draft && !h.draft_stored && keyed && h.cursor != Cursor::None,
            )
        };
        let hrec = self.page_rec(host);
        let known = (edited && self.stored_row(&hrec)?.is_some()) || (new && !list);
        if !known || hrec.borrow().temporary {
            return Ok(false);
        }
        if host.borrow().part_save_swallowed.is_some() || Self::held_until_close(host) {
            return Ok(true);
        }
        if edited && m == PageMethod::Invoke {
            // An action of a part has its own pinned rule (`save_before_action`: pages/actions/Y45SaveBeforeAction.al:714
            // Doc_SetName_LineAction, :1029 CardPart_SetName_LineAction). When the host's OnModify raises there, Close runs no
            // trigger of the page (:1487 Doc_ModifyError_LineAction `close`), unlike after the other first calls.
            return Ok(false);
        }
        let typed = host.borrow().typed_new_row;
        if edited && field_read && typed == TypedRow::None && host.borrow().typed_before_key && !self.key_typed(&hrec) {
            // A new row with a blank key that the runner inserted at the second SetValue after New() and BC at the first one
            // (New_SecondFieldRestored_LinesValue): `first_part_access` answers as before.
            return Ok(false);
        }
        let factbox = self.part_in_factboxes(host, child);
        let host_edit = if self.part_is_linked(host, child) {
            Assumption::LinkedPartCallSavesHostEdit
        } else {
            Assumption::UnlinkedPartCallSavesHostEdit
        };
        if edited && self.holds_stored_values(host) {
            return Ok(self.stored_values_served_by_field_read(host, child, field_read, typed, host_edit));
        }
        let assumption = if new {
            (!factbox && !self.new_host_insert_pinned(host, child, m, target))
                .then_some(Assumption::FirstPartCallStoresPendingRow)
        } else if !self.host_edit_save_pinned(host, child, m, target, field_read)?
            // The read after the SetValue that follows New() runs under `new-row-focus-stays-in-row`.
            && !(typed != TypedRow::None && m == PageMethod::Value)
            && !(factbox && !field_read)
        {
            Some(host_edit)
        } else {
            None
        };
        match assumption {
            Some(a) if edited && !factbox => self.store_early_flagged(host, host, a, field_read)?,
            _ => {
                if let Some(a) = assumption {
                    assume(a);
                }
                if factbox {
                    return Ok(true);
                }
                self.save_at_part_call(host, host)?;
            }
        }
        if typed != TypedRow::None {
            // A later part write keeps its answer for the row the SetValue after New() inserted.
            host.borrow_mut().typed_new_row = TypedRow::AsMain;
        }
        Ok(true)
    }

    fn same_table(&mut self, a: &St, b: &St) -> Result<bool, Signal> {
        let (a, b) = (self.page_rec(a), self.page_rec(b));
        Ok(self.table(&a)?.object == self.table(&b)?.object)
    }

    /// Whether the dirty stored row of `st` holds the values it was read with and no SetValue changed one in between, so that
    /// a part call has nothing to store (Same_*_Once_*; a value changed and set back is stored, Same_*_SetBack_*).
    fn holds_stored_values(&self, st: &St) -> bool {
        let s = st.borrow();
        let pending = s.set_value_changed || s.inserted_row_unsaved;
        !s.draft && !pending && self.shows_read_values(st)
    }

    /// Whether the row `st` shows holds the values it was read with.
    fn shows_read_values(&self, st: &St) -> bool {
        Self::same_values(&self.page_rec(st).borrow().fields, &self.page_xrec_fields(st))
    }

    fn is_document(&self, st: &St) -> bool {
        self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Document)
    }

    /// The first call on `child` while the host's row `holds_stored_values`: nothing is stored. The runner answered that before,
    /// but for the field reads `first_part_access` refuses, which run under `assumption` (`true`: served here).
    fn stored_values_served_by_field_read(
        &self,
        host: &St,
        child: &St,
        field_read: bool,
        typed: TypedRow,
        assumption: Assumption,
    ) -> bool {
        let served =
            field_read && typed == TypedRow::None && (!self.is_document(host) || Self::other_part_reached(host, child));
        if served {
            assume(assumption);
        }
        served
    }

    /// Whether `host` and its part `child` are of the cells' kinds: an open top-level Card, Document, ListPlus, List or
    /// Worksheet; a ListPart or CardPart, both over a table; and no validate of the host that the part's reload served
    /// (`part_reads_again.rs` has that rule). No link, a link of any kind, a Provider and a SubPageView answer the same
    /// (PendingRowsPartShapes.al Shape_*).
    fn measured_first_part_call(&self, host: &St, child: &St) -> bool {
        use al_ir::PageType::*;
        let engine = self.engine();
        let page_type = |st: &St| engine.object_facts[st.borrow().object as usize].page_type.clone();
        let h = host.borrow();
        h.open
            && h.host.is_none()
            && matches!(page_type(host), Some(Card | Document | ListPlus | List | Worksheet))
            && matches!(page_type(child), Some(Other(t)) if t == "listpart" || t == "cardpart")
            && !child.borrow().host_write_served
            && self.has_source(host)
            && self.has_source(child)
    }

    /// Whether the pinned corpus itself holds this save of the host's edit, so that it needs no assumption: the first Value()
    /// on a linked content part of a Document no other part of which was reached (corpus:"LT QI SP Tests"/QI_HostModify_ChangedValue),
    /// or `typed_new_host_visible_pinned`. No corpus case changes a value and sets it back.
    fn host_edit_save_pinned(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        field_read: bool,
    ) -> Result<bool, Signal> {
        let read = field_read
            && self.is_document(host)
            && !self.shows_read_values(host)
            && self.part_is_linked(host, child)
            && !self.part_in_factboxes(host, child)
            && !Self::other_part_reached(host, child);
        Ok(
            read || (m == PageMethod::Visible
                && target.is_none()
                && self.typed_new_host_visible_pinned(host, child)?),
        )
    }

    /// The first Visible() of `child`, as corpus:"LT HPS Tests" TypedHost_{ListPlus,Document}_PartVisible_SavesTheEdit hold it
    /// (TypedHostPartReadSaves.al:195, :215): a ListPlus (:101) or Document (:121) without triggers whose one part is a ListPart
    /// (:82) in the content area with no link and no view (:116, :136) that shows no row; the test opened the host with
    /// OpenNew and typed one Text field without OnValidate outside the primary key, and nothing else.
    fn typed_new_host_visible_pinned(&self, host: &St, child: &St) -> Result<bool, Signal> {
        let host_type = match self.engine.object_facts[host.borrow().object as usize]
            .page_type
            .clone()
        {
            Some(t @ (al_ir::PageType::ListPlus | al_ir::PageType::Document)) => t,
            _ => return Ok(false),
        };
        let steps = Self::part_steps(child);
        let Some(
            [
                PartStep::Host(TestCall::Write(typed)),
                PartStep::Own(TestCall::Page(PageMethod::Visible)),
            ],
        ) = steps.as_deref()
        else {
            return Ok(false);
        };
        let engine = self.engine();
        let controls = &page_of(&engine, host).controls;
        let bare = child.borrow().host.as_ref().is_some_and(|&(_, i)| {
            !controls[i].factbox
                && controls[i]
                    .part_link
                    .as_ref()
                    .is_none_or(|l| *l == ir::PartLink::default())
        });
        let no_row = child.borrow().cursor != Cursor::Row && child.borrow().window.is_empty();
        let opened_new = Self::part_host_opened(child) == Some((true, PageMode::New, false, false));
        let Some(ir::Binding::Field(field)) = controls.get(*typed).map(|c| c.binding.clone()) else {
            return Ok(false);
        };
        let hrec = self.page_rec(host);
        let table = self.table(&hrec)?;
        let table_object = table.object as usize;
        let text = matches!(table.fields[field].ty, RtType::Text(_)) && !table.keys[0].contains(&field);
        let plain_table = (engine.program.objects[table_object].table.as_ref())
            .is_some_and(|t| t.extensions.is_empty() && t.fields.iter().all(|f| f.on_validate.is_none()))
            && !engine.events.any_subscriber_of(table_object);
        let pin = PinnedPart {
            host_type,
            host_triggers: &[],
            part_triggers: &[],
            part_properties: &[],
            part_variable_controls: false,
            part_variable_validate: false,
            part_field_validate_update: false,
            part_expression_controls: false,
            unlinked: true,
            card_part: false,
            view_filter: false,
            source_view_filter: false,
            sibling_parts: false,
            user_filter: false,
            host_temporary: false,
            part_temporary: false,
        };
        Ok(bare && no_row && opened_new && text && plain_table && self.part_pages_are(child, &pin)?)
    }

    /// Whether the pinned corpus itself holds this insert of the new host, so that it needs no assumption: New() as the first
    /// call on a linked content part of a Document no other part of which was reached (corpus:"LT DL Tests"
    /// PartLine_EnteredAfterHostKey_Baseline `new_line_log`).
    fn new_host_insert_pinned(&self, host: &St, child: &St, m: PageMethod, target: Option<&ControlTarget>) -> bool {
        self.is_document(host)
            && m == PageMethod::New
            && target.is_none()
            && self.part_is_linked(host, child)
            && !Self::other_part_reached(host, child)
    }

    pub(super) fn part_in_factboxes(&self, host: &St, child: &St) -> bool {
        let control = child.borrow().host.as_ref().map(|&(_, i)| i);
        control.is_some_and(|i| page_of(&self.engine(), host).controls[i].factbox)
    }

    /// Whether the test reached a part of `host` other than `child` since the host opened.
    pub(super) fn other_part_reached(host: &St, child: &St) -> bool {
        let h = host.borrow();
        h.parts
            .iter()
            .chain(h.hidden_parts.iter())
            .any(|(_, c)| !Rc::ptr_eq(c, child) && c.borrow().part_accessed)
    }

    /// Whether the pending edit of `st` is in the control that had the focus when a part call stored the row before: only Close
    /// stores it (module header).
    pub(super) fn held_until_close(st: &St) -> bool {
        let held = st.borrow().dirty && st.borrow().saved_by_part_call.is_some();
        if held {
            assume(Assumption::FirstPartCallStoresPendingRow);
        }
        held
    }

    /// Close of page `st` stores the host's pending row before those of its parts when one of them is a held edit, the host's
    /// (F_Card_Name_Name_ExtrasSetValue, H_Card_Name_Name_LinesSetValue `close`) or a part's (C_Card_HeldSibling_Name `close`);
    /// every other host edit follows its parts. `true`: the host's row was stored.
    /// When the host's save raises, the parts are stored all the same and Close raises the host's error (E_Card_Held_FAIL_LinesSetValue,
    /// E_Card_HeldSibling_NameFAIL). A key typed again in a new host the part call inserted is dropped: the stored row keeps its
    /// key (C_Card_HeldNewHost_LinesSetValue).
    pub(super) fn close_saves_held_edit_first(
        &mut self,
        st: &St,
        test_close: bool,
        handler_close: Option<bool>,
    ) -> Result<bool, Signal> {
        let pending: Vec<St> = {
            let h = st.borrow();
            let parts = h.parts.iter().map(|(_, c)| c.clone());
            parts.filter(|c| c.borrow().open && c.borrow().dirty).collect()
        };
        if pending.is_empty() || !st.borrow().dirty || !pending.iter().chain([st]).any(Self::held_until_close) {
            return Ok(false);
        }
        let hrec = self.page_rec(st);
        if st.borrow().saved_by_part_call.is_some_and(|s| s.inserted) && self.stored_row(&hrec)?.is_none() {
            st.borrow_mut().dirty = false;
            return Ok(false);
        }
        let saved = if test_close {
            self.close_save_row(st, Route::TestClose)
        } else {
            self.save_row(st)
        };
        let Err(Signal::Error(e)) = saved else {
            return saved.map(|()| true);
        };
        if !test_close || matches!(self.save_parts(st, handler_close), Err(Signal::Error(_))) {
            return unsupported(
                "a Close that stores a host edit and then a row of a part, where the host's save raises an error, other than \
                 TestPage.Close() with parts that store (not pinned)",
            );
        }
        Err(Signal::Error(e))
    }

    /// The error of a duplicate Insert that waits when TestPage.Close() of `st` has stored everything, for Close to raise
    /// (assumption `page-close-raises-waiting-insert`): one the save at a part call of this page left (D_Card_DUP_*,
    /// D_List_DUP_OthersValue, D_Card_NewDup_LinesValue, D_Card_SiblingDup_LinesValue), or one its own Close left (D_Card_DUP_Close,
    /// E_{Document,ListPlus,List,Worksheet}_DUP_Close). `waited`: an error waited before the Close.
    pub(super) fn take_insert_error_left_by_page(
        &mut self,
        st: &St,
        waited: bool,
    ) -> Option<al_builtins::native::AlError> {
        use al_ir::PageType::*;
        let page_type = &self.engine.object_facts[st.borrow().object as usize].page_type;
        let measured = matches!(page_type, Some(Card | Document | ListPlus | List | Worksheet));
        if st.borrow().host.is_some() {
            return None;
        }
        let host = Rc::as_ptr(st) as usize;
        let d = self.tx.open.deferred_insert.take_if(|d| {
            d.kind == DeferredKind::DuplicateKey && (d.left_by_page == Some(host) || (!waited && measured))
        })?;
        assume(Assumption::PageCloseRaisesWaitingInsert);
        Some(d.error)
    }

    /// Runs `f`, in which the parts of `st` read their rows. The reads the page itself makes leave the error of a duplicate Insert
    /// waiting that a save at a part call of `st` left (E_Card_DUP_LinesValue_GoToRecord), or that this save leaves now; a read in
    /// the AL code of a part raises it, as one of the test does.
    pub(super) fn parts_read_past_waiting_insert<T>(
        &mut self,
        st: &St,
        f: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let past = st.borrow().part_call_saving == Some(SavesAtPartCall::Host)
            || self.insert_error_left_by(Rc::as_ptr(st) as usize);
        let frames = past.then_some(self.call_stack.len());
        let before = std::mem::replace(&mut self.pages.parts_read_past_insert, frames);
        let r = f(self);
        self.pages.parts_read_past_insert = before;
        r
    }

    /// Whether the read that runs now is one of [`Self::parts_read_past_waiting_insert`] and no AL code of a part made it. The
    /// error it leaves waiting comes out under assumption `page-close-raises-waiting-insert`.
    pub(crate) fn page_reads_past_waiting_insert(&self) -> bool {
        self.pages.parts_read_past_insert == Some(self.call_stack.len())
    }

    /// Whether an Insert error waits that a save at a part call of the page `host` (its address) left.
    fn insert_error_left_by(&self, host: usize) -> bool {
        (self.tx.open.deferred_insert.iter()).any(|d| d.left_by_page == Some(host))
    }

    /// An action of the page while such an error waits: BC ends the page with a CLR exception (E_Card_DUP_LinesValue_Action).
    pub(super) fn refuse_action_while_insert_waits(&self, st: &St, m: PageMethod) -> Result<(), Signal> {
        let host = Rc::as_ptr(&Self::tree_root(st).0) as usize;
        if self.insert_error_left_by(host) && m == PageMethod::Invoke {
            return unsupported(
                "an action while the duplicate Insert of a save at a part call waits (BC ends the page)",
            );
        }
        Ok(())
    }

    /// The test types into control `idx` of `st`: the focus leaves the control another page of the tree, or `st`, was saved at.
    /// A held edit of another page stays held (F_Card_Name_Name_ExtrasSetValue).
    pub(super) fn focus_left_saved_control(st: &St, idx: usize) {
        if st.borrow().saved_by_part_call.is_none_or(|s| s.control != idx) {
            st.borrow_mut().saved_by_part_call = None;
        }
        let (root, _) = Self::tree_root(st);
        let parts = root.borrow().parts.iter().map(|(_, c)| c.clone()).collect::<Vec<_>>();
        for page in parts.iter().chain([&root]).filter(|p| !Rc::ptr_eq(p, st)) {
            let mut page = page.borrow_mut();
            if !page.dirty {
                page.saved_by_part_call = None;
            }
        }
    }

    /// Saves the pending row of `st`, which is `host` or a part of it, at a part call. The call's own answer stays: the triggers
    /// of the save do not replace it.
    pub(super) fn save_at_part_call(&mut self, host: &St, st: &St) -> Result<(), Signal> {
        let before = self.page_rec(st).borrow().fields.clone();
        let used = self.ret_used;
        let waited = self.tx.open.deferred_insert.has_other_than_range();
        let pending = self.tx.open.deferred_insert.len();
        let inserted = st.borrow().draft;
        st.borrow_mut().part_call_saving = Some(if Rc::ptr_eq(host, st) {
            SavesAtPartCall::Host
        } else {
            SavesAtPartCall::Part
        });
        let r = self.save_row(st);
        st.borrow_mut().part_call_saving = None;
        self.ret_used = used;
        if !waited && self.tx.open.deferred_insert.len() > pending {
            // A duplicate Insert of the triggers, whose error waits (`records.rs`): the save counts as done, later calls answer
            // and save as after any other (D_Card_DUP_*), and Close raises the error (`take_insert_error_left_by_page`).
            if (self.tx.open.deferred_insert.iter().skip(pending)).any(|d| d.kind != DeferredKind::DuplicateKey) {
                return unsupported(
                    "an Insert whose value its SQL column cannot hold, in the save at the first call on a part (not pinned)",
                );
            }
            (self.tx.open.deferred_insert).left_by_page_after(pending, Rc::as_ptr(host) as usize);
        }
        match r {
            Err(Signal::Error(e)) => {
                self.swallow_part_call_save(host, st, *e, &before);
                Ok(())
            }
            Ok(()) => {
                let focus = st.borrow().focus;
                st.borrow_mut().saved_by_part_call = focus.map(|control| SavedAtPartCall { control, inserted });
                Ok(())
            }
            r => r,
        }
    }

    /// The first call on a part without a source table (al-runner issue 11180):
    /// `Ok(true)` (nothing saved, nothing else to do) on the cells of corpus PRs 2519 and 2646,
    /// pages/parts/NoSourcePartTypedCall.al (codeunit 62580 "LT NSC Tests"), under assumption
    /// `sourceless-part-first-call-no-save`: Value() of the part's field or Visible() of the part, the next call after one
    /// SetValue, on a host opened with OpenEdit, after a GoToRecord or none and reads of the host; the pages, the trace procedure and the edited row as the cells' (see
    /// [`Session::sourceless_cell_pages`] and [`Session::sourceless_cell_edit`]). Any other call that
    /// [`Session::part_call_reaches_save_facts`] admits is refused; the rest goes on as for a host that saves nothing here.
    pub(super) fn sourceless_part_first_call(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<bool, Signal> {
        if !self.part_call_reaches_save_facts(host, child, m, target) {
            return Ok(false);
        }
        let opened = matches!(
            Self::part_host_opened(child),
            Some((true, PageMode::Edit, false, false))
        );
        let as_opened = {
            let h = host.borrow();
            h.still_as_opened() && h.tree_calls.iter().all(|c| !c.failed)
        };
        // A read of the part's own control is no step.
        let steps = Self::part_steps(child);
        // A GoToRecord and then reads of the host before the SetValue are measured (PR 2646, `before`, Rows<n>To<k>).
        let steps = steps.as_deref().map(|s| match s {
            [PartStep::Host(TestCall::Page(PageMethod::GoToRecord)), rest @ ..] => rest,
            s => s,
        });
        let steps = steps.map(|mut s| {
            while let [PartStep::Host(TestCall::Read), rest @ ..] = s {
                s = rest;
            }
            s
        });
        let typed = match (m, target, steps) {
            (PageMethod::Value, Some(ControlTarget::Control(_)), Some(&[PartStep::Host(TestCall::Write(typed))])) => {
                Some(typed)
            }
            (
                PageMethod::Visible,
                None,
                Some(
                    &[
                        PartStep::Host(TestCall::Write(typed)),
                        PartStep::Own(TestCall::Page(PageMethod::Visible)),
                    ],
                ),
            ) => Some(typed),
            _ => None,
        };
        let measured = match typed {
            Some(typed) if opened && as_opened && self.sourceless_cell_pages(host, child) => {
                self.sourceless_cell_edit(host, typed)?
            }
            _ => false,
        };
        if !measured {
            return unsupported(
                "this first call on a part without a source table while its host holds a typed, unsaved edit (whether the \
                 host saves is measured only for the pages, the edit and the steps of corpus PRs 2519 and 2646)",
            );
        }
        assume(Assumption::SourcelessPartFirstCallNoSave);
        child.borrow_mut().served_unsaved = true;
        Ok(true)
    }

    /// Whether the host page, the part page and the trace procedure read line for line as a cell of PR 2519 or 2646: a
    /// Card, ListPlus or Document over record fields and parts, in the content area or the FactBoxes, whose one trigger logs; a
    /// CardPart over one Text variable its OnOpenPage sets; no extension and no event subscriber.
    fn sourceless_cell_pages(&self, host: &St, child: &St) -> bool {
        let engine = self.engine();
        let program = &engine.program;
        let (h, c) = (host.borrow().object as usize, child.borrow().object as usize);
        let mut callees = Callees::new();
        let (Some(host_lines), Some(part_lines)) = (
            page_lines(program, h, &mut callees),
            page_lines(program, c, &mut callees),
        ) else {
            return false;
        };
        // Any number of record fields after the first, and any number of parts of the same page in the same area (PR 2646:
        // 2 and 7 of each).
        let field_lines: Vec<&str> = host_lines
            .iter()
            .map(String::as_str)
            .filter(|l| {
                l.starts_with("field ")
                    && l.ends_with(" {applicationarea=All}")
                    && l.contains(" in General = ")
                    && !l.contains(" = var ")
            })
            .collect();
        let read = |page_type: &str, factbox: &str| {
            let names = &mut Names::default();
            let page_type = format!("PageType = {page_type}");
            let parts: Vec<String> = host_lines
                .iter()
                .filter_map(|l| {
                    l.strip_prefix(factbox)?
                        .strip_prefix("part ")?
                        .split_once(" in - page ")
                })
                .map(|(name, _)| format!("{factbox}part {name} in - page «P» {{applicationarea=All}}"))
                .collect();
            let mut want = vec![
                page_type.as_str(),
                "SourceTable = \"«T»\"",
                "ApplicationArea = All",
                "UsageCategory = None",
                "group General in - {}",
                "field Note in General = «F» {applicationarea=All}",
            ];
            want.extend(field_lines.iter().skip(1).copied());
            want.extend(parts.iter().map(String::as_str));
            // The pinned pages log one field or two (PR 2646).
            let logs_two = "trigger onmodifyrecord: var Log: Codeunit \"«L»\"; begin Log.Add(((('OnModify:' + Rec.\"«F»\") + '|') + Rec.\"«G»\")); end";
            want.push(if host_lines.iter().any(|l| l.contains("+ '|')")) {
                logs_two
            } else {
                "trigger onmodifyrecord: var Log: Codeunit \"«L»\"; begin Log.Add(('OnModify:' + Rec.\"«F»\")); end"
            });
            !parts.is_empty()
                && page_of(&engine, host)
                    .controls
                    .iter()
                    .all(|c| c.part_page.is_some() || matches!(c.binding, ir::Binding::Field(_) | ir::Binding::None))
                && names.lines_are(&host_lines, &want)
                && names.lines_are(&part_lines, SOURCELESS_PART)
                && names.bound('P') == Some(program.objects[c].name.as_str())
                && callees_deep_are(&engine, &callees, TRACE_ADD, names)
        };
        ["Card", "ListPlus", "Document"]
            .iter()
            .any(|t| ["", "factbox "].iter().any(|f| read(t, f)))
            && ![h, c]
                .iter()
                .chain(callees.iter().map(|(o, _)| o))
                .any(|&o| engine.events.any_subscriber_of(o))
    }

    pub(super) fn any_part_served_unsaved(host: &St) -> bool {
        let h = host.borrow();
        h.parts
            .iter()
            .chain(h.hidden_parts.iter())
            .any(|(_, c)| c.try_borrow().is_ok_and(|c| c.served_unsaved))
    }

    /// Whether `host`'s edit is the cells': its table has an Integer primary key and either no trigger, extension or event
    /// subscriber or only the code of the probe's fixture table ([`Session::universal_fixture_code`]), and the row
    /// shown differs from it in the typed Text field alone, which is not blank.
    fn sourceless_cell_edit(&mut self, host: &St, typed: usize) -> Result<bool, Signal> {
        let Some(t) = page_table(&self.engine().program, host.borrow().object as usize) else {
            return Ok(false);
        };
        let pos = {
            let engine = self.engine();
            let object = &engine.program.objects[t];
            let Some(table) = object.table.as_ref() else {
                return Ok(false);
            };
            let Some(&ir::Binding::Field(pos)) = page_of(&engine, host).controls.get(typed).map(|c| &c.binding) else {
                return Ok(false);
            };
            let key_is_integer = matches!(
                table.keys.first().map(Vec::as_slice),
                Some(&[k]) if k != pos && table.fields.get(k).is_some_and(|f| matches!(f.ty, RtType::Integer))
            );
            let text = table.fields.get(pos).is_some_and(|f| {
                matches!(f.ty, RtType::Text(_)) && f.on_validate.is_none() && f.ext_before_validate.is_empty()
            });
            if !key_is_integer || !text {
                return Ok(false);
            }
            pos
        };
        let plain = {
            let engine = self.engine();
            let object = &engine.program.objects[t];
            object.table.as_ref().is_some_and(|s| s.extensions.is_empty())
                && !object.routines.iter().any(|r| r.is_trigger)
                && !engine.events.any_subscriber_of(t)
        };
        if !(plain || self.universal_fixture_code(t)) {
            return Ok(false);
        }
        let Some(changed) = self.edited_fields(host)? else {
            return Ok(false);
        };
        let fields = self.page_rec(host).borrow().fields.to_vec();
        let blank = matches!(fields.get(pos), Some(Value::Text(t)) if t.is_empty());
        Ok(changed == [pos] && !blank)
    }

    /// Where the record `host` holds differs from its stored row (an unwritten Blob is no difference); `None` when no row
    /// is stored.
    fn edited_fields(&mut self, host: &St) -> Result<Option<Vec<usize>>, Signal> {
        let hrec = self.page_rec(host);
        let Some(stored) = self.gate_read(|s| s.stored_row(&hrec))? else {
            return Ok(None);
        };
        let fields = hrec.borrow().fields.to_vec();
        let changed: Vec<usize> = (0..fields.len().max(stored.len()))
            // The probe's table has a Blob field, which no value compare reads, and an empty slot that reads Null.
            .filter(|&i| {
                !(fields.get(i..=i).zip(stored.get(i..=i))).is_some_and(|(a, b)| {
                    matches!((a, b), ([Value::Null], [Value::Null])) || Self::same_but_unwritten_blobs(a, b)
                })
            })
            .collect();
        Ok(Some(changed))
    }

    /// Whether call `m` on `target` of part `child` is one whose answer the text of the pages decides: the call, the open and the host's place are a cell's kind (see there).
    fn part_call_reaches_save_facts(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> bool {
        let measured_call = match target {
            None => matches!(
                m,
                PageMethod::Visible | PageMethod::Editable | PageMethod::First | PageMethod::Last | PageMethod::New
            ),
            Some(ControlTarget::Control(_)) => {
                matches!(m, PageMethod::Visible | PageMethod::Editable | PageMethod::Value)
            }
            Some(_) => false,
        };
        let opened = matches!(
            Self::part_host_opened(child),
            Some((true, PageMode::New | PageMode::Edit, false, false))
        );
        let top_level = host.borrow().host.is_none() && Self::tree_root(child).0.borrow().host.is_none();
        measured_call
            && opened
            && top_level
            && host.borrow().hidden_parts.is_empty()
            && self.plain_rec(&self.page_rec(host), None)
    }

    fn plain_rec(&self, rec: &Rec, group: Option<i32>) -> bool {
        let r = rec.borrow();
        !r.marked_only && !r.temporary && r.filters.iter().all(|f| Some(f.group) == group)
    }
}
