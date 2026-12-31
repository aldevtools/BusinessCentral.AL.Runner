//! The insert of a TestPage's new host that the first call on one of its parts makes (`new_host_on_part_access`, called by
//! `first_part_access` in `parts.rs` for every test call on a part). A host that stands on a new, unsaved record is inserted
//! (the page's OnInsertRecord, then the table's OnInsert, with nothing typed) at the first call that reaches one of its parts:
//! - a part linked by a field, on the row OpenNew opened: a read of a part field, the part's `First()`, `Visible()` or
//!   `Editable()`, on a Document or a Card host (pages/parts/PartLineBeforeHostKey.al QH_* and R6920_*_OpenNew_*; the doc
//!   comment of `new_host_on_part_access`);
//! - a part without a link (no SubPageLink entry and no Provider), on the row OpenNew opened or one New() started:
//!   `Visible()`, `Editable()`, `First()` or `Last()` of the part, or `Visible()`, `Editable()`, `Value()` or `AsInteger()` of
//!   one of its columns, on a ListPlus, a Card or a Document host, and nothing at `Visible()` of a part in the FactBoxes
//!   (corpus PR 2042, pages/parts/NewHostUnlinkedPartRead.al; corpus PR 2048, pages/parts/NewHostUnlinkedPartShapes.al;
//!   corpus PR 2062, pages/parts/NewHostUnlinkedPartRoutes.al; `unlinked_insert_call`, `unlinked_first_call_measured`).
//!   At `Visible()` of the part, a vetoed insert and an Error() raised in the body of the table's OnInsert, the page's
//!   OnInsertRecord or an OnBeforeInsertEvent subscriber store nothing (`insert_error_from_measured_hook`), and a part row
//!   the OnInsert inserted is shown (`show_seeded_part_row`); the insert writes what the cells write and nothing else
//!   (`unlinked_insert_wrote_measured`), and every page trigger the gate admits runs a measured body
//!   (`new_host_part_bodies.rs`). On a row New() started the plain pages are measured, with a blank key, and after
//!   OpenView no call inserts (`new_row_route`). The first call on a part page without a SourceTable keeps main's path
//!   (no insert); corpus PR 2162 (pages/parts/NewHostNoSourcePart*.al) measures that answer on its pages, and that the
//!   line part beside any number of such parts still inserts (`sibling_parts_are`, `no_source_sibling_is`). The same calls
//!   on other pages refuse; any other first call keeps main's behavior (no insert). The inserts run through assumption `new-host-unlinked-part-read` until a corpus bump pins the
//!   probes; where BC inserts nothing the call runs as on main, outside it.
//!
//! A failed insert is swallowed by `part_save_swallowed.rs`.

use super::new_host_part_bodies::{
    HostTableRoute, unlinked_controls_plain, unlinked_host_table_is, unlinked_part_table_is,
};
use super::pinned_shape::PinnedPart;
use super::*;
use al_builtins::native::AlError;
use al_builtins::page_op::PageMethod;

impl Session {
    /// A call reaches part `child` of a host that is a new, unsaved record.
    /// - A part linked by a field, on a Document or a Card host: a read of a part field, the part's First, Visible() or
    ///   Editable() inserts the host (page OnInsertRecord and table OnInsert, nothing typed), and the parts link to it and read
    ///   their rows again, with or without rows of the blank key (pages/parts/PartLineBeforeHostKey.al:1967
    ///   QH_BlankRows_ReadPart_Stored, :2032 QH_NoRows_ReadPartControl, :2057 QH_OtherKeyRows_ReadPartControl, :2083
    ///   QH_BlankRows_PartFirst, :2142 QH_BlankRows_ReadPartControlTwice_TraceHost). Pinned for a host nothing was typed into,
    ///   reached the first time; any other call on such a part while it shows rows of the blank key is refused.
    /// - A part without a link, on a ListPlus, a Card or a Document host: `unlinked_insert_call`, `unlinked_part_first_call`.
    ///
    /// `target` is the control of the part the call was made on (`None` for a call on the part itself). `Ok(true)`: the call
    /// was handled here.
    pub(super) fn new_host_on_part_access(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        field_read: bool,
        reached_before: bool,
    ) -> Result<bool, Signal> {
        let new_host = {
            let h = host.borrow();
            h.open && h.host.is_none() && h.draft && !h.draft_stored && h.cursor != Cursor::None
        };
        if !new_host || !self.has_source(host) {
            return Ok(false);
        }
        // First: it can link the part to the blank key again, which decides `shows_rows`.
        let started_call = self.call_on_started_rows(host, child, m, field_read, reached_before)?;
        let shows_rows = host.borrow().new_host_part_rows;
        let o = host.borrow().object as usize;
        let engine = self.engine();
        let idx = child.borrow().host.as_ref().map(|(_, c)| *c);
        let link = idx.and_then(|i| page_of(&engine, host).controls[i].part_link.as_ref());
        let field_linked = self.part_is_linked(host, child);
        let unlinked = link.is_none_or(|l| l.entries.is_empty() && l.provider.is_none());
        // After a swallowed insert nothing tries again (`part_save_swallowed.rs`; corpus:"LT DL Tests" R7031_* `editable_log = []`).
        // For a part without a link only Close is measured after it (corpus PR 2062 Error_* and Veto_*).
        if host.borrow().part_insert_swallowed {
            if unlinked {
                return unsupported(format!(
                    "{m} on a part without a link after the insert of its new host failed or was vetoed (only Close is pinned)"
                ));
            }
            return Ok(false);
        }
        if unlinked
            && !shows_rows
            && !reached_before
            && !host.borrow().dirty
            && Self::unlinked_insert_call(m, target, field_read)
        {
            return self.unlinked_part_first_call(host, child, m, target.is_none());
        }
        // Visible() and Editable() of the part insert the host as a first field read does, with or without rows of the blank
        // key, on a Document and on a Card host (pages/parts/PartLineBeforeHostKey.al:3726 R6920_CardIssue_BlankRows_OpenNew_VisibleFirst,
        // :2696 R6920_DocAfterGet_BlankRows_OpenNew_EditableFirst, :2768 R6920_DocAfterGet_NoRows_OpenNew_VisibleFirst and the other
        // R6920_*_OpenNew_* tests: `visible_log` / `editable_log` = `[H.OnInsert:]`).
        let pinned_call = Self::linked_insert_call(m, field_read);
        let host_type = self.engine.object_facts[o].page_type.clone();
        if !matches!(host_type, Some(al_ir::PageType::Document | al_ir::PageType::Card)) || !field_linked {
            if shows_rows {
                return unsupported(format!(
                    "{m} on a part while its new host shows rows of the blank key in another part (not pinned)"
                ));
            }
            return Ok(false);
        }
        // A call on a field-linked part in `area(FactBoxes)` inserts nothing: the Card inserts its new row at Close
        // (assumption factbox-part-call-no-insert). A part of a Provider chain that a page extension added keeps the insert at the
        // call: serving the assumption there flags corpus:"LT PV Provider Matrix"/Provider_PartsAddedByPageExtensionInFactBoxes_OpenNew,
        // which passes clean and does not observe the insert.
        let factbox = idx.is_some_and(|i| self.factbox_part_inserts_nothing(host, i));
        if factbox && pinned_call && !reached_before && !host.borrow().dirty {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::FactboxPartCallNoInsert);
            // The host stays unsaved and takes its key next, also while the part shows rows of the blank key.
            host.borrow_mut().new_host_part_rows = false;
            return Ok(false);
        }
        if !(pinned_call || started_call) || reached_before || host.borrow().dirty {
            if shows_rows {
                return unsupported(format!(
                    "{m} on a part whose new, unsaved host shows rows of the blank key, other than a first field read or First of a host nothing was typed into (not pinned)"
                ));
            }
            // Kept, not pinned: a call other than a field read or First on the part of a new host whose part shows no rows
            // inserts nothing, as before (the write paths save the host themselves: `save_unsaved_host_first`).
            return Ok(false);
        }
        self.insert_new_host_for_part(host, m, true, false)
    }

    /// Whether `m` is a first call on a part linked by a field that inserts its new host (`new_host_on_part_access`).
    fn linked_insert_call(m: PageMethod, field_read: bool) -> bool {
        field_read || matches!(m, PageMethod::First | PageMethod::Visible | PageMethod::Editable)
    }

    /// Whether a call on the part `control` of `host` inserts nothing because the part is in `area(FactBoxes)`.
    fn factbox_part_inserts_nothing(&self, host: &St, control: usize) -> bool {
        page_of(&self.engine(), host).controls[control].factbox && !self.extension_chain_part(host, control)
    }

    /// Whether call `m` on part `child`, which shows the rows of the values its new host started with
    /// (`links_started_values`), inserts the host first and then works on those rows. On BC a first field read, First, Next,
    /// Last, New, a filter and a SetValue do so on a Document or Card host nothing was typed into. A FactBox part inserts
    /// nothing and keeps its rows at the calls of `linked_insert_call`, and so does a part of a List host at a field read.
    /// Any other call is not measured on such rows: the part links the blank key again, as every other new row does, and the
    /// call answers what it answers there, a refusal where rows of the blank key exist.
    fn call_on_started_rows(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        field_read: bool,
        reached_before: bool,
    ) -> Result<bool, Signal> {
        let control = child.borrow().host.as_ref().map(|(_, c)| *c);
        let Some(control) = control.filter(|&c| self.links_started_values(host, c)) else {
            return Ok(false);
        };
        let page_type = self.engine.object_facts[host.borrow().object as usize]
            .page_type
            .clone();
        let untyped = !host.borrow().dirty;
        let (keeps_rows, inserts) = match page_type {
            Some(al_ir::PageType::Document | al_ir::PageType::Card) => {
                if self.factbox_part_inserts_nothing(host, control) {
                    (untyped && Self::linked_insert_call(m, field_read), false)
                } else {
                    let first = untyped && !reached_before;
                    let inserts = Self::linked_insert_call(m, field_read)
                        || matches!(
                            m,
                            PageMethod::Next
                                | PageMethod::Last
                                | PageMethod::New
                                | PageMethod::Filter
                                | PageMethod::SetValue
                                | PageMethod::Value
                        );
                    (first && inserts, first && inserts)
                }
            }
            _ => (field_read, false),
        };
        if !keeps_rows {
            self.link_blank_key(host, control, child)?;
        }
        Ok(inserts)
    }

    /// The insert of new host `host` that call `m` on one of its parts makes; `field_linked`: the part is linked by a field,
    /// `failure_measured`: for a part without a link, the call is `Visible()` of the part on the row OpenNew opened, where a
    /// failed or vetoed insert is measured. Answers `Ok(true)` (the call was handled).
    fn insert_new_host_for_part(
        &mut self,
        host: &St,
        m: PageMethod,
        field_linked: bool,
        failure_measured: bool,
    ) -> Result<bool, Signal> {
        let used = self.ret_used;
        let writes = self.write_mark();
        let fields = self.page_rec(host).borrow().fields.clone();
        host.borrow_mut().dirty = true;
        // A part without a link reads nothing again after the insert (`insert_draft`).
        self.pages.insert_keeps_parts = !field_linked;
        let r = self.save_row(host);
        self.pages.insert_keeps_parts = false;
        self.ret_used = used;
        match r {
            // A failed insert that Visible() or Editable() of a field-linked part tried is swallowed (`part_save_swallowed.rs`;
            // corpus:"LT DL Tests" R7031_*).
            Err(Signal::Error(e)) if field_linked && matches!(m, PageMethod::Visible | PageMethod::Editable) => {
                self.swallow_part_prop_insert(host, m, &e, writes, &fields, "TestField")?;
                return Ok(true);
            }
            // So is one that Visible() of a part without a link tried and that an Error() failed, raised in the body of the host
            // table's OnInsert, of the host page's OnInsertRecord or of an OnBeforeInsertEvent subscriber of the host table
            // (corpus PR 2062 Error_{ListPlus,Card,Document}_PartVisible, PageError_{ListPlus,Document}_PartVisible,
            // SubscriberError_{ListPlus,Card,Document}_PartVisible: `read` = `true`, the log up to the error, 0 hosts after the
            // call and after Close, `close_log` = `[]`). An error raised anywhere else is not measured.
            Err(Signal::Error(e)) if !field_linked && failure_measured => {
                if !self.insert_error_from_measured_hook(host, &e)? {
                    return unsupported(format!(
                        "a failed insert of a new host that {m}() of a part without a link tried, whose error was raised outside the body of the host table's OnInsert, the host page's OnInsertRecord or an OnBeforeInsertEvent subscriber of the host table (not pinned)"
                    ));
                }
                self.swallow_part_prop_insert(host, m, &e, writes, &fields, "Dialog")?;
                return Ok(true);
            }
            Err(Signal::Error(_)) if !field_linked => {
                return unsupported(format!(
                    "a failed insert of a new host that {m}() of a part without a link or of one of its columns tried, other than Visible() of the part on the row OpenNew opened (not pinned)"
                ));
            }
            r => r?,
        }
        // The page's OnInsertRecord answered false: nothing is stored, and Close saves nothing either (corpus PR 2062
        // Veto_{ListPlus,Document}_PartVisible: `read` = `true`, `read_log` = `[P.OnInsertRecord;]`, `close_log` = `[]`, 0 hosts).
        // Nothing tries again (`part_insert_swallowed`), and any later call but Close is refused.
        if !field_linked && host.borrow().draft {
            if !failure_measured {
                return unsupported(format!(
                    "the page's OnInsertRecord answered false to the insert of a new host that {m}() of a part without a link or of one of its columns tried, other than Visible() of the part on the row OpenNew opened (not pinned)"
                ));
            }
            let mut h = host.borrow_mut();
            h.dirty = false;
            h.part_insert_swallowed = true;
            return Ok(true);
        }
        host.borrow_mut().new_host_part_rows = false;
        // The stored host keeps the key it was stored with: a key typed afterwards is not kept (`host_stored_by_part_access`;
        // corpus:"LT Y80 NH Tests" Y80_NH_{Card,Doc}_* for a field-linked part, blank key; for a part without a link, corpus PR
        // 2048 NewHostUnlinkedPart_{ListPlus,Card,Document}_PartVisible_ThenKeyTyped, blank key: `typed_rows` = `1|/`, `shown`
        // = `/`; corpus PR 2062 KeyAssigned_{ListPlus,Card,Document}_PartVisible_ThenKeyTyped, the key 'K1' the table's
        // OnInsert assigned: `typed_log` = `[]`, `typed_rows` = `1|K1/`, `typed_shown` = `K1/`; _ThenNameTyped: `typed_shown`
        // = `K1/N1`, `close_log` = `[H.OnModify:K1/N1;]`).
        let stored = !host.borrow().draft;
        host.borrow_mut().host_stored_by_part_access = stored;
        Ok(true)
    }

    /// Whether `e`, the error the insert of `host` failed with, was raised in the body of one of the hooks corpus PR 2062
    /// measures, the one routine it left (`AlError::frames`): the host table's OnInsert, the host page's OnInsertRecord or
    /// an OnBeforeInsertEvent subscriber of the host table. An error from a table extension's trigger, a subscriber to another
    /// event or a procedure one of the hooks calls is not measured.
    fn insert_error_from_measured_hook(&self, host: &St, e: &AlError) -> Result<bool, Signal> {
        let [frame] = e.frames() else {
            return Ok(false);
        };
        let (object, routine) = (frame.object as usize, frame.routine as usize);
        let t = self.table(&self.page_rec(host))?;
        if object == t.object as usize {
            return Ok(self.table_trigger(&t, "OnInsert") == Some(routine));
        }
        if object == host.borrow().object as usize {
            let engine = self.engine();
            let triggers = &page_of(&engine, host).triggers;
            return Ok(triggers.iter().any(|(n, r)| n == "oninsertrecord" && *r == routine));
        }
        let event = (t.object as usize, "onbeforeinsertevent".to_string());
        Ok(self.engine.events.subscribers.get(&event).is_some_and(|subs| {
            subs.iter()
                .any(|s| s.object == object && s.routine == routine && !s.manual)
        }))
    }

    /// Whether `m` (on the part itself when `target` is `None`, else on its control `target`) is a first call on a part without
    /// a link at which BC inserts the new host: `Visible()`, `Editable()`, `First()` and `Last()` of the part, `Visible()`,
    /// `Editable()` and `Value()` of a column (corpus PR 2042 NewHostUnlinkedPartRead.al :204 _ListPlus_PartVisible, :221
    /// _ListPlus_PartEditable, :274 _Card_PartVisible, :310 _Document_PartVisible; corpus PR 2048 NewHostUnlinkedPartShapes.al
    /// _Card_PartEditable, _Document_PartEditable, _{ListPlus,Card,Document}_ColumnVisible, _ColumnValue, _ColumnEditable,
    /// _PartFirst and _PartLast: `[H.OnInsert:/;]` and 1 host row right after the call). Kept as on main, not pinned: any
    /// other first call inserts nothing (a SetValue saves the host on its own write path, `save_unsaved_host_first`;
    /// corpus:"LT Y80 CC Tests"/Y80_CC_Doc_OpenNew reads Caption() of part columns on such a host and observes no row).
    fn unlinked_insert_call(m: PageMethod, target: Option<&ControlTarget>, field_read: bool) -> bool {
        match target {
            None => matches!(
                m,
                PageMethod::Visible | PageMethod::Editable | PageMethod::First | PageMethod::Last
            ),
            // AsInteger(): corpus PR 2062 AsInteger_{ListPlus,Card,Document}_Column (`read` = `0`, `[H.OnInsert:/;]`).
            Some(ControlTarget::Control(_)) => {
                field_read || matches!(m, PageMethod::Visible | PageMethod::Editable | PageMethod::AsInteger)
            }
            Some(_) => false,
        }
    }

    /// A first call on part `child`, which has no link, at which BC inserts the new host (`unlinked_insert_call`), while the
    /// host is a new, unsaved record nothing was typed into: on the measured pages (`unlinked_first_call_measured`) it inserts
    /// the host through assumption `new-host-unlinked-part-read`, or nothing, as on main, for a part in the FactBoxes or a
    /// row New() started after OpenView; on any other pages it is refused. `on_part`: the call is on the part itself, not on one of its columns.
    fn unlinked_part_first_call(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        on_part: bool,
    ) -> Result<bool, Signal> {
        // A part page without a SourceTable: the call goes on as on main, outside the assumption. On the pages corpus PR 2162
        // measures, no first call inserts the host and Close stores nothing (NewHostNoSourcePart.al Content_*, FactBox_*;
        // NewHostNoSourcePartCalls.al, NewHostNoSourcePartFields.al, NewHostNoSourcePartSiblings.al LinesInfo_*,
        // LinesEmpty_*: every call this path knows, on a ListPlus, a Card and a Document host with no trigger, in the
        // content and the FactBoxes, on every route, a CardPart without a trigger whose fields are Text, Integer, Boolean or
        // Date page variables and a ListPart with no control; `read_log` and `close_log` `[]`). Every other such page keeps
        // main's answer, not pinned.
        if !self.has_source(child) {
            return Ok(false);
        }
        let part_visible = on_part && m == PageMethod::Visible;
        let Some(route) = Self::new_row_route(&host.borrow()) else {
            return unsupported(format!(
                "{m}() of a part without a link or of one of its columns, the first call on it, while its host is a new row neither OpenNew nor New() after the test's own OpenNew, OpenEdit or OpenView started (not pinned)"
            ));
        };
        // On a row New() started, only the plain pages are measured (`unlinked_first_call_measured`, `only_plain`).
        let new_route = route != NewRowRoute::OpenNew;
        let measured = self.unlinked_first_call_measured(host, child, part_visible, new_route)?;
        if measured == UnlinkedFirstCall::Unmeasured {
            return unsupported(format!(
                "{m}() of a part without a link or of one of its columns, the first call on it, while its host is a new, unsaved record, on pages other than the measured ones (not pinned)"
            ));
        }
        // Where BC inserts nothing (a part in the FactBoxes, a row New() started after OpenView) the call goes on as on main,
        // with no insert: nothing runs under the assumption.
        if measured == UnlinkedFirstCall::InsertsNothing || route == NewRowRoute::OpenViewNew {
            return Ok(false);
        }
        // The host table is one the probes insert into, line for line (`unlinked_host_table_is`).
        let table_route = match (new_route, part_visible) {
            (true, _) => HostTableRoute::NewRow,
            (false, false) => HostTableRoute::OpenNewRow,
            (false, true) => HostTableRoute::OpenNewRowPartVisible,
        };
        let host_table = self.table(&self.page_rec(host))?.object as usize;
        if !unlinked_host_table_is(&self.engine(), host_table, table_route) {
            return unsupported(format!(
                "the insert of a new host that {m}() of a part without a link makes, into a table whose fields, key or triggers differ from the measured ones (not pinned)"
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewHostUnlinkedPartRead);
        let no_row = child.borrow().cursor != Cursor::Row && child.borrow().window.is_empty();
        let mark = self.tx.write_log_mark();
        // A failed or vetoed insert, and a seeded part row, are measured at Visible() of the part on the row OpenNew opened
        // alone (corpus PR 2062 Error_*, PageError_*, SubscriberError_*, Veto_*, Seed_* all start on it).
        let on_open_new_row = part_visible && route == NewRowRoute::OpenNew;
        self.insert_new_host_for_part(host, m, false, on_open_new_row)?;
        let handled = self.unlinked_insert_wrote_measured(host, child, mark, no_row, on_open_new_row)?;
        // A row New() started that the call stored: the Route_* and RouteCall_ListPlus_* cells read nothing after the call
        // but Close, so only Close is served (`refuse_after_part_insert`); what a key typed afterwards does is measured on
        // the row OpenNew opened alone (`host_stored_by_part_access`; corpus PR 2048 _ThenKeyTyped, 2062 KeyAssigned_*).
        // The host table there is the Route_* cells' alone (`HostTableRoute::NewRow`), so the row is stored with its blank
        // key; a key the host's OnInsert assigned is measured on the row OpenNew opened alone (KeyAssigned_*).
        if new_route && !host.borrow().draft {
            let mut h = host.borrow_mut();
            h.host_stored_by_part_access = false;
            h.new_row_stored_by_part_access = true;
        }
        Ok(handled)
    }

    /// The insert that the first call on part `child` made (or tried) wrote, since `mark`, what one of the measured cells
    /// writes (a rule over the write log requires the cells' exact sequence):
    /// - nothing, after a veto or a swallowed error (corpus PR 2062 Veto_*, Error_*, PageError_*, SubscriberError_*: 0 hosts);
    /// - the host's own Insert alone, while no part of the host shows the host's table (every other cell);
    /// - one Insert into the part's table, then the host's, when the part showed no row (Seed_*: the table's OnInsert inserted
    ///   the line, at Visible() of the part on the row OpenNew opened, `seed_measured`): the part shows it
    ///   (`show_seeded_part_row`).
    ///
    /// A stored host's table has no table extension and no event subscriber in every cell: then the table's OnInsert is the
    /// only code of the insert that can write a row, and nothing changes the page's Rec after the store took its key, so the
    /// key the page shows is the stored one (`host_stored_by_part_access`). Anything else (a write to another table, a row
    /// seeded into another part, a second row, a seed on a row New() started, a host table with an extension or a subscriber)
    /// is refused.
    fn unlinked_insert_wrote_measured(
        &mut self,
        host: &St,
        child: &St,
        mark: crate::state::WriteLogMark,
        no_row: bool,
        seed_measured: bool,
    ) -> Result<bool, Signal> {
        use crate::state::TxWriteKind;
        let host_table = self.table(&self.page_rec(host))?.object;
        let part_table = self.table(&self.page_rec(child))?.object;
        let parts: Vec<St> = {
            let h = host.borrow();
            h.parts
                .iter()
                .chain(h.hidden_parts.iter())
                .map(|(_, p)| p.clone())
                .collect()
        };
        let mut shown_tables = Vec::new();
        // A part page without a SourceTable shows no table (corpus PR 2162 TwoParts_*).
        for p in parts.iter().filter(|p| self.has_source(p)) {
            shown_tables.push(self.table(&self.page_rec(p))?.object);
        }
        let swallowed = host.borrow().part_insert_swallowed;
        let inserts: Option<Vec<u32>> = self.tx.writes_since(mark).map(|w| {
            w.iter()
                .map(|w| {
                    if w.kind == TxWriteKind::Insert && w.company.is_none() {
                        w.table
                    } else {
                        u32::MAX
                    }
                })
                .collect()
        });
        let host_alone = !shown_tables.contains(&host_table);
        if !swallowed && !self.host_table_runs_no_other_insert_code(host_table as usize) {
            return unsupported(
                "the insert of a new host that the first call on a part without a link made, whose table has a table extension or an event subscriber (not pinned)",
            );
        }
        match inserts.as_deref() {
            Some([]) if swallowed => Ok(true),
            Some([h]) if !swallowed && *h == host_table && host_alone => Ok(true),
            Some([p, h])
                if !swallowed && *p == part_table && *h == host_table && host_alone && no_row && seed_measured =>
            {
                self.show_seeded_part_row(host, child)
            }
            _ => unsupported(
                "the insert of a new host that the first call on a part without a link made wrote other rows than the measured ones (the host's own, or one row of the part's table its OnInsert inserted at Visible() of the part on the row OpenNew opened) (not pinned)",
            ),
        }
    }

    /// Whether host table object `table` has no table extension and no event subscriber: its own OnInsert is all the code its
    /// insert runs (every cell of corpus PR 2042, 2048 and 2062 whose insert stores the host).
    fn host_table_runs_no_other_insert_code(&self, table: usize) -> bool {
        let engine = self.engine();
        engine.program.objects[table]
            .table
            .as_ref()
            .is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(table)
    }

    /// How the new row the host stands on was started, for a page the test opened itself (not modal, not a part, its mode
    /// not switched since): `None` for any other row.
    /// - The row OpenNew opened, and a row New() started after OpenEdit (with a stored host or on an empty table) or after
    ///   OpenNew: the first call inserts it (corpus PR 2062 NewHostUnlinkedPartRoutes.al
    ///   Route_{ListPlus,Card,Document}_OpenEdit_HostRow_New, _OpenEdit_Empty_New and _OpenNew_New_PartVisible: `read_log` =
    ///   `[H.OnInsert:/;]`, one more host row), and so do the other inserting calls on the ListPlus host
    ///   (RouteCall_ListPlus_{OpenNew_New,OpenEdit_HostRow_New,OpenEdit_Empty_New}_*: `read_log` = `[H.OnInsert:/;]`, the
    ///   answers as on the row OpenNew opened). OpenEdit on an empty table inserts nothing (Route_*_OpenEdit_Empty_PartVisible:
    ///   `[]`, 0 rows): its page stands on no row and never gets here.
    /// - A row New() started after OpenView: no first call inserts it (Route_*_OpenView_{HostRow,Empty}_New_PartVisible,
    ///   RouteCall_ListPlus_OpenView_{HostRow,Empty}_New_*: `read_log` = `[]`, the host rows as before, `[]` at Close;
    ///   Editable() of the part and of a column answer false on that view-mode page).
    fn new_row_route(h: &PageState) -> Option<NewRowRoute> {
        if h.draft_from_open {
            return Some(NewRowRoute::OpenNew);
        }
        let own = h.draft_from_new && h.opened_by_test && !h.modal && h.host.is_none() && !h.mode_switched_since_open;
        own.then_some(match h.mode {
            PageMode::Edit | PageMode::New => NewRowRoute::New,
            PageMode::View => NewRowRoute::OpenViewNew,
        })
    }

    /// The host's OnInsert inserted a row into the table of part `child`, which showed no row: after `Visible()` of the part,
    /// the part shows it (corpus PR 2062 Seed_{ListPlus,Card,Document}_PartVisible: `shown_note` = `S`, the note of the line
    /// the table's OnInsert inserted). Measured for a part with no page trigger and no other part on the host; any other call
    /// or page is refused.
    fn show_seeded_part_row(&mut self, host: &St, child: &St) -> Result<bool, Signal> {
        let idx = child.borrow().host.as_ref().map(|(_, i)| *i);
        let plain = {
            let engine = self.engine();
            page_of(&engine, child).triggers.is_empty()
                && host.borrow().parts.len() == 1
                && host.borrow().hidden_parts.is_empty()
        };
        let Some(idx) = idx.filter(|_| plain) else {
            return unsupported(
                "the insert of a new host that the first call on a part without a link made gave the part rows, on a part with a trigger or not alone on its host (not pinned)",
            );
        };
        self.sync_part(host, idx, child)?;
        Ok(true)
    }

    /// What the first call on part `child` does on the pages corpus PR 2042 (pages/parts/NewHostUnlinkedPartRead.al, codeunit
    /// "LT NU Tests"), corpus PR 2048 (pages/parts/NewHostUnlinkedPartShapes.al, codeunit "LT NX Tests") and corpus PR 2062
    /// (pages/parts/NewHostUnlinkedPartRoutes.al, codeunit "LT NHR Route Tests") measure, the same on every supported major,
    /// every fact required:
    /// - a ListPlus, a Card or a Document host, and the pages (`part_pages_are`): the host declares no trigger and no property
    ///   but the plain ones, and its controls are groups, fields of Rec without a trigger and this one part, none of them
    ///   with a property but ApplicationArea, as the part's (`unlinked_controls_plain`); the part is a
    ///   ListPart with no trigger and no property but the plain ones, over a stored table, with a repeater of fields of Rec
    ///   without a trigger; no page extension, table extension of the part's table or subscriber; the part's Rec has no
    ///   filter and no marks;
    /// - the part control: no SubPageLink, SubPageView or Provider, no trigger, and no property but ApplicationArea
    ///   (`plain_unlinked_part`);
    /// - the part shows no row.
    ///
    /// On a ListPlus host with no row, the host's page triggers may be among `TRACED_HOST_TRIGGERS` and the part's among
    /// `TRACED_PART_TRIGGERS` (corpus PR 2062 Traced_ListPlus_PartEditable, _PartFirst, _PartLast, _ColumnVisible,
    /// _ColumnValue, _ColumnEditable: `[P.OnInsertRecord:;H.OnInsert:/;]` at the call; Last() then runs the part's
    /// OnNewRecord and OnAfterGetCurrRecord twice).
    ///
    /// `Visible()` of the part (`visible_of_part`) is measured on more pages:
    /// - a part that shows a row, on a ListPlus or a Document host (_ListPlus_LineExists_PartVisible,
    ///   _Document_LineExists_PartVisible: the host inserted, the part still on its row);
    /// - the traced triggers on a Document host with no row (_TracedDocument_PartVisible);
    /// - a CardPart in the content of a Card host (NewHostUnlinkedCardPart_Card_PartVisible: `[H.OnInsert:/;]`);
    /// - with no row, on a ListPlus host with no trigger, a part control whose only other property is a SubPageView
    ///   (NewHostViewOnlyPart_ListPlus_PartVisible, `where(Note = const('A'))`: `[H.OnInsert:/;]`); what the view keeps or
    ///   sorts does not matter while the part shows no row;
    /// - with no row, on a ListPlus host whose only page trigger is one of `ONE_HOST_TRIGGER`, or with no trigger and other
    ///   plain parts without a link that show no row (corpus PR 2062 TwoParts_ListPlus_PartVisible);
    /// - a CardPart or a ListPart in the FactBoxes of a Card host: no insert (NewHostUnlinkedFactBox_Card_PartVisible,
    ///   NewHostUnlinkedListFactBox_Card_PartVisible: `[]` at the call and at Close, 0 host rows).
    fn unlinked_first_call_measured(
        &self,
        host: &St,
        child: &St,
        visible_of_part: bool,
        only_plain: bool,
    ) -> Result<UnlinkedFirstCall, Signal> {
        let o = host.borrow().object as usize;
        let host_type = self.engine.object_facts[o].page_type.clone();
        let Some(host_type) = host_type.filter(|t| {
            matches!(
                t,
                al_ir::PageType::ListPlus | al_ir::PageType::Card | al_ir::PageType::Document
            )
        }) else {
            return Ok(UnlinkedFirstCall::Unmeasured);
        };
        let no_row = {
            let c = child.borrow();
            c.cursor != Cursor::Row && c.window.is_empty()
        };
        let card = host_type == al_ir::PageType::Card;
        let list_plus = host_type == al_ir::PageType::ListPlus;
        // The host's controls declare no property but ApplicationArea, as on every probe page.
        let (engine, idx) = (self.engine(), child.borrow().host.as_ref().map(|(_, i)| *i));
        if !unlinked_controls_plain(&engine, host.borrow().object as usize) {
            return Ok(UnlinkedFirstCall::Unmeasured);
        }
        let controls = &page_of(&engine, host).controls;
        let Some((factbox, view)) = idx.and_then(|i| plain_unlinked_part(&controls[i])) else {
            return Ok(UnlinkedFirstCall::Unmeasured);
        };
        if view && !(visible_of_part && list_plus && no_row && !factbox) {
            return Ok(UnlinkedFirstCall::Unmeasured);
        }
        // `only_plain`, a row New() started: the plain pages alone, a ListPart that shows no row; Visible() of the part on
        // the three hosts (corpus PR 2062 Route_*), the other inserting calls on the ListPlus host (RouteCall_ListPlus_*).
        if only_plain && (view || factbox || !no_row || !(visible_of_part || list_plus)) {
            return Ok(UnlinkedFirstCall::Unmeasured);
        }
        let shape_ok = if factbox {
            visible_of_part && card && no_row
        } else {
            no_row || (visible_of_part && !card)
        };
        if !shape_ok {
            return Ok(UnlinkedFirstCall::Unmeasured);
        }
        // Visible() of a part that shows no row on a ListPlus host: the other host shapes corpus PR 2062 measures.
        let list_plus_visible = visible_of_part && list_plus && no_row && !view;
        // The other parts: plain parts without a link in the content (TwoParts_ListPlus_PartVisible: the first Visible()
        // inserts, `[H.OnInsert:/;]`; the second part's Visible() then `[]`).
        let siblings = controls
            .iter()
            .enumerate()
            .any(|(i, c)| Some(i) != idx && c.kind == ir::ControlKind::Part);
        // A sibling may stand in the FactBoxes when its page has no SourceTable (`sibling_parts_are`).
        let siblings_ok = list_plus_visible
            && controls.iter().enumerate().all(|(i, c)| {
                Some(i) == idx || c.kind != ir::ControlKind::Part || matches!(plain_unlinked_part(c), Some((_, false)))
            });
        if siblings && (!siblings_ok || only_plain) {
            return Ok(UnlinkedFirstCall::Unmeasured);
        }
        // The page triggers the host and its part may declare: none, or one measured set (with other parts, none).
        let traced = no_row && !view && !card && (list_plus || visible_of_part) && !siblings;
        let mut trigger_sets: Vec<(&[&str], &[&str])> = vec![(&[], &[])];
        if traced && !only_plain {
            trigger_sets.push((&TRACED_HOST_TRIGGERS, &TRACED_PART_TRIGGERS));
        }
        if list_plus_visible && !siblings && !only_plain {
            trigger_sets.extend([(&ONE_HOST_TRIGGER[..1], &[][..]), (&ONE_HOST_TRIGGER[1..], &[][..])]);
        }
        drop(engine);
        for (host_triggers, part_triggers) in trigger_sets {
            let pin = PinnedPart {
                host_type: host_type.clone(),
                host_triggers,
                part_triggers,
                part_properties: &[],
                part_variable_controls: false,
                part_variable_validate: false,
                part_field_validate_update: false,
                part_expression_controls: false,
                unlinked: true,
                card_part: visible_of_part && card && !only_plain,
                view_filter: view,
                sibling_parts: siblings,
                user_filter: false,
                host_temporary: false,
                part_temporary: false,
            };
            // Every trigger a set admits by name runs a measured body (`new_host_part_bodies.rs`).
            let bodies = |s: &Self| {
                let (h, p) = (host.borrow().object as usize, child.borrow().object as usize);
                let tables = [host, child].map(|st| s.page_rec(st).borrow().table as usize);
                super::new_host_part_bodies::unlinked_trigger_bodies_are(&s.engine(), &tables, h, p)
            };
            // The part is a plain probe part page too (`unlinked_part_plain`).
            if self.part_pages_are(child, &pin)?
                && self.unlinked_part_plain(child)?
                && bodies(self)
                && (!siblings || self.sibling_parts_are(host, child, &pin)?)
            {
                return Ok(if factbox {
                    UnlinkedFirstCall::InsertsNothing
                } else {
                    UnlinkedFirstCall::Inserts
                });
            }
        }
        Ok(UnlinkedFirstCall::Unmeasured)
    }

    /// Whether part page `part` declares no control property but ApplicationArea and its table reads as the probes' line
    /// table (`unlinked_controls_plain`, `unlinked_part_table_is`). Called
    /// only after `part_pages_are` accepted `part`, which requires a SourceTable, so the Rec read below has one.
    fn unlinked_part_plain(&self, part: &St) -> Result<bool, Signal> {
        let table = self.table(&self.page_rec(part))?.object as usize;
        let engine = self.engine();
        Ok(unlinked_controls_plain(&engine, part.borrow().object as usize) && unlinked_part_table_is(&engine, table))
    }

    /// Whether every other part `host` shows is either a page as `pin` lists them (`part_pages_are`, a plain part with a
    /// SourceTable that shows no row, in the content), as `child` is, or a part page without a SourceTable as corpus PR 2162
    /// measures it beside the line part (`no_source_sibling_is`), in the content or the FactBoxes. Beside any number of
    /// either kind, in any mix, declared before or after the line part and read in any order, the line part's first
    /// Visible() inserts the host (`[H.OnInsert:/;]`) and every other part's Visible() then runs nothing
    /// (NewHostNoSourcePart.al TwoParts_*; NewHostNoSourcePartSiblings.al Multi_*: one to five and twelve such parts,
    /// Multi_LinesMix_* a second line part beside one, Multi_LinesFB_* one in the FactBoxes).
    fn sibling_parts_are(&self, host: &St, child: &St, pin: &PinnedPart) -> Result<bool, Signal> {
        let h = host.borrow();
        if !h.hidden_parts.is_empty() {
            return Ok(false);
        }
        let others: Vec<St> = h
            .parts
            .iter()
            .filter(|(_, p)| !Rc::ptr_eq(p, child))
            .map(|(_, p)| p.clone())
            .collect();
        drop(h);
        let (shown, in_factbox) = {
            let engine = self.engine();
            let controls = &page_of(&engine, host).controls;
            let shown = controls.iter().filter(|c| c.kind == ir::ControlKind::Part).count();
            let in_factbox: Vec<bool> = others
                .iter()
                .map(|p| p.borrow().host.as_ref().is_some_and(|(_, i)| controls[*i].factbox))
                .collect();
            (shown, in_factbox)
        };
        if others.len() + 1 != shown {
            return Ok(false);
        }
        for (p, factbox) in others.iter().zip(in_factbox) {
            let ok = if self.has_source(p) {
                !factbox
                    && self.part_pages_are(p, pin)?
                    && self.unlinked_part_plain(p)?
                    && p.borrow().cursor != Cursor::Row
                    && p.borrow().window.is_empty()
            } else {
                self.no_source_sibling_is(p)
            };
            if !ok {
                return Ok(false);
            }
        }
        Ok(true)
    }
}

impl Session {
    /// Whether part page `part` has no SourceTable and is one corpus PR 2162 measures beside the line part, whose first
    /// Visible() then inserts the host as it does alone: a CardPart whose controls, one or more, are fields bound to page
    /// variables of type Text, Integer, Boolean, Date or Decimal, without a trigger, or a ListPart with no control; the page
    /// declares no trigger and no property but the plain ones, and its controls none but ApplicationArea
    /// (NewHostNoSourcePart.al TwoParts_Info_*, TwoParts_Empty_*; NewHostNoSourcePartSiblings.al Multi_LinesTwo_*,
    /// Multi_LinesTen_*, Multi_LinesEleven_*, Multi_LinesF25_*: two, ten, eleven and twenty-five Text fields;
    /// Multi_LinesTyped_*, Multi_LinesDecimal_*, Multi_MixTenLines_*: Integer, Boolean, Date and Decimal fields, alone and
    /// mixed; `[H.OnInsert:/;]` at the line part's first Visible()).
    fn no_source_sibling_is(&self, part: &St) -> bool {
        if self.has_source(part) || !self.page_declares_within(part, &[], &[]) {
            return false;
        }
        let engine = self.engine();
        let o = part.borrow().object as usize;
        let controls = &page_of(&engine, part).controls;
        let page_type = |t: &str| matches!(&engine.object_facts[o].page_type, Some(ir::PageType::Other(x)) if x == t);
        if page_type("listpart") && controls.is_empty() {
            return true;
        }
        let measured_type = |g: usize| {
            engine.program.objects[o].globals.get(g).is_some_and(|s| {
                matches!(
                    s.ty,
                    RtType::Text(_) | RtType::Integer | RtType::Boolean | RtType::Date | RtType::Decimal
                )
            })
        };
        page_type("cardpart")
            && !controls.is_empty()
            && unlinked_controls_plain(&engine, o)
            && controls.iter().all(|c| {
                c.kind == ir::ControlKind::Field
                    && matches!(c.binding, ir::Binding::Var(g) if measured_type(g))
                    && c.triggers.is_empty()
            })
    }
}

/// `(factbox, view)` for a part control without a link that is plain: no SubPageLink or Provider, no trigger, and no property
/// but ApplicationArea and a SubPageView; `factbox`: it stands in the FactBoxes, `view`: it declares a SubPageView.
pub(super) fn plain_unlinked_part(c: &ir::Control) -> Option<(bool, bool)> {
    let view = c.part_link.as_ref().is_some_and(|l| l.view.is_some());
    let bare = c.part_link.as_ref().is_none_or(|l| {
        ir::PartLink {
            view: None,
            ..l.clone()
        } == ir::PartLink::default()
    });
    let plain = bare
        && c.triggers.is_empty()
        && c.ext_triggers.is_empty()
        && c.props
            .iter()
            .all(|(name, _)| name == "applicationarea" || (view && name == "subpageview"));
    plain.then_some((c.factbox, view))
}

/// The page triggers of the traced host corpus PR 2048 measures (pages "LT NX Traced ListPlus", "LT NX Traced Document").
const TRACED_HOST_TRIGGERS: [&str; 5] = [
    "onopenpage",
    "onnewrecord",
    "oninsertrecord",
    "onaftergetrecord",
    "onaftergetcurrrecord",
];
/// The page triggers of its part (page "LT NX Traced Lines").
const TRACED_PART_TRIGGERS: [&str; 4] = ["onopenpage", "onnewrecord", "onaftergetrecord", "onaftergetcurrrecord"];
/// The ListPlus hosts of corpus PR 2062 that declare one page trigger, each on its own ("LT NHR Modify Trigger ListPlus":
/// `read_log` = `[H.OnInsert:/;]`; "LT NHR Close Trigger ListPlus": the same, and `close_log` = `[P.OnQueryClosePage;]`).
const ONE_HOST_TRIGGER: [&str; 2] = ["onmodifyrecord", "onqueryclosepage"];

/// How the new row of a host was started (`Session::new_row_route`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum NewRowRoute {
    /// The row OpenNew opened: the first call inserts it.
    OpenNew,
    /// New() after OpenEdit or OpenNew: Visible() of the part inserts it.
    New,
    /// New() after OpenView: Visible() of the part inserts nothing.
    OpenViewNew,
}

/// What BC does at the first call on a part without a link of a new host (`unlinked_first_call_measured`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum UnlinkedFirstCall {
    /// It inserts the host.
    Inserts,
    /// It inserts nothing: `Visible()` of a part in the FactBoxes.
    InsertsNothing,
    /// The probes measure no such page: refused.
    Unmeasured,
}
