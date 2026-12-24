//! Whether the first call on a TestPage host's part linked by SubPageLink saves the host's unsaved edit (al-runner issue
//! 10828). BC saves the edit at that call: the host table's OnModify runs there, the stored row holds the edit right after
//! it, and Close saves nothing more (corpus PR 2245, pages/parts/LinkedPartCallSavesHostEdit.al, codeunit 62950 "LPS Tests",
//! {ListPlus,Card,Document}_Linked_*: `read_log` = `[H.OnModify:/N1;]`, `[H.OnModify:H1/N1;]` after OpenEdit, and
//! `close_log` = `[]`). It runs through assumption `linked-part-call-saves-host-edit` until a corpus bump pins the probe.
//!
//! The probe varies the host type (ListPlus, Card, Document), the first call (Visible(), Editable(), First(), Last(),
//! New() of the part, Value() of a part field) and the route (OpenNew then a SetValue that inserts the row; OpenNew + New()
//! and the same SetValue; OpenEdit on the stored host and a SetValue), and BC gives the same answer on each: those facts are
//! not gated. The deciding fact is the part's area: the same part in the FactBoxes saves nothing at Visible() and Close
//! saves the edit (FactBoxLinked_*: `read_log` = `[]`), which is main's path. Every other fact the cells hold fixed is
//! required by equality (`linked_part_call_saves`), and a shape outside it keeps main's path: in `first_part_access` a first
//! call that is not a field read saves nothing, and a first field read saves on a Document and refuses elsewhere.
//!
//! The host and part tables must read line for line as the probe's (`tables_are`): their trigger bodies and field properties
//! decide what the save writes and logs, and a failing, writing or otherwise different trigger is no cell, so it keeps main's
//! path. The save itself is `save_host_edit_at_part_call` (`part_call_saves_host_edit.rs`), the one entry point of the
//! save at a part's first call, linked or not.

use super::new_host_part_bodies::{LOG_ADD, fields_plain, unlinked_controls_plain};
use super::pinned_body::{Names, callees_are, table_is};
use super::pinned_shape::{PartStep, PinnedPart, TestCall};
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether call `m` on `target` of part `child` (on the part itself when `target` is `None`) is a first call corpus PR
    /// 2245 measures saving the edit of `host`, every fact the cells hold by equality:
    /// - the call: Visible(), Editable(), First(), Last() or New() of the part, or Value() of a field of it
    ///   (`*_Linked_*_Part{Visible,Editable,First,Last,New}`, `*_Linked_*_ColumnValue`). A field read on a Document keeps
    ///   `first_part_access`'s pinned save (corpus:"LT QI SP Tests"/QI_HostPlain_ChangedValue), so it is not taken here;
    /// - the host: a ListPlus, a Card or a Document, opened by the test, not modally and not as a lookup; the calls on it and
    ///   its part since it opened are one SetValue of a field control, after a New() only on a page OpenNew opened, with no
    ///   database write between the calls (`measured_steps`); its edit is that one Text field outside the key
    ///   (`one_text_field_edited`); its Rec has no filter and no marks;
    /// - the two tables: line for line those of the probe, the trigger bodies and field properties included (`tables_are`);
    /// - the host page: no trigger, groups, fields of Rec without a trigger and this one part, no property but
    ///   ApplicationArea on a control (`part_pages_are`, `unlinked_controls_plain`);
    /// - the part control: in the content area, no trigger, no property but ApplicationArea and SubPageLink; the link is one
    ///   entry `PartField = field(HostKey)` from the first field of the part's key to the host table's one key field, with no
    ///   SubPageView and no Provider (`key_link`);
    /// - the part: a ListPart over a stored table that holds no row, with no trigger, page extension or subscriber, showing
    ///   fields of Rec without a trigger (`part_pages_are`, `source_table_empty`).
    pub(super) fn linked_part_call_saves(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<bool, Signal> {
        let o = host.borrow().object as usize;
        let host_type = match self.engine.object_facts[o].page_type.clone() {
            Some(t @ (al_ir::PageType::ListPlus | al_ir::PageType::Card | al_ir::PageType::Document)) => t,
            _ => return Ok(false),
        };
        let measured_call = match target {
            None => matches!(
                m,
                PageMethod::Visible | PageMethod::Editable | PageMethod::First | PageMethod::Last | PageMethod::New
            ),
            Some(ControlTarget::Control(_)) => m == PageMethod::Value && host_type != al_ir::PageType::Document,
            Some(_) => false,
        };
        let opened = Self::part_host_opened(child);
        let mode = match opened {
            Some((true, mode @ (PageMode::New | PageMode::Edit), false, false)) => mode,
            _ => return Ok(false),
        };
        if !measured_call || !host.borrow().hidden_parts.is_empty() || !self.measured_steps(host, child, mode) {
            return Ok(false);
        }
        let host_key_field = {
            let hrec = self.page_rec(host);
            let t = self.table(&hrec)?;
            match t.keys[0].as_slice() {
                [k] => *k,
                _ => return Ok(false),
            }
        };
        {
            let engine = self.engine();
            if !unlinked_controls_plain(&engine, o) {
                return Ok(false);
            }
            let Some(idx) = child.borrow().host.as_ref().map(|(_, i)| *i) else {
                return Ok(false);
            };
            let part_key_first = {
                let prec = self.page_rec(child);
                self.table(&prec)?.keys[0].first().copied()
            };
            if !key_link(&page_of(&engine, host).controls[idx], host_key_field, part_key_first) {
                return Ok(false);
            }
        }
        let pin = PinnedPart {
            host_type,
            host_triggers: &[],
            part_triggers: &[],
            part_properties: &[],
            part_variable_controls: false,
            part_variable_validate: false,
            part_field_validate_update: false,
            part_expression_controls: false,
            unlinked: false,
            card_part: false,
            view_filter: false,
            sibling_parts: false,
            user_filter: false,
            host_temporary: false,
            part_temporary: false,
        };
        if !self.part_pages_are(child, &pin)? || !self.source_table_empty(child) {
            return Ok(false);
        }
        let hrec = self.page_rec(host);
        if !hrec.borrow().filters.is_empty() || hrec.borrow().marked_only || !self.one_text_field_edited(host)? {
            return Ok(false);
        }
        let host_table = self.table(&hrec)?.object as usize;
        let part_table = {
            let prec = self.page_rec(child);
            self.table(&prec)?.object as usize
        };
        Ok(tables_are(&self.engine(), host_table, part_table))
    }

    /// Whether the test's calls on `host` and its part `child` since the host opened are those of a route corpus PR 2245
    /// measures, the running call on the part last:
    /// - OpenNew, then one SetValue of a field control of the host, which inserted the row OpenNew started
    ///   (`*_Linked_OpenNew_*`: `PageMode::New`, `draft_from_open`);
    /// - OpenNew, one New() of the host, then that SetValue, which inserted the row New() started (`*_Linked_OpenNew_New_*`:
    ///   `PageMode::New`, `draft_from_new`);
    /// - OpenEdit on the stored host, then that SetValue (`*_Linked_OpenEdit_HostRow_*`: `PageMode::Edit` on a row neither
    ///   OpenEdit nor New() started). New() after OpenEdit and OpenEdit on an empty table are no cell.
    ///
    /// No call raised, and the test wrote nothing to the database between two calls (`part_steps` is `None` then). Reads of
    /// the part's own controls are no step; any other call, a host read among them, is one.
    fn measured_steps(&self, host: &St, child: &St, mode: PageMode) -> bool {
        let Some(steps) = Self::part_steps(child) else {
            return false;
        };
        let (from_open, from_new) = (host.borrow().draft_from_open, host.borrow().draft_from_new);
        let failed = host.borrow().tree_calls.iter().any(|c| c.failed);
        let field_write = |c: &TestCall| {
            let engine = self.engine();
            matches!(c, TestCall::Write(i) if page_of(&engine, host).controls.get(*i).is_some_and(|c| c.kind == al_ir::ControlKind::Field))
        };
        let before = match steps.split_last() {
            Some((PartStep::Own(_), before)) => before,
            _ => steps.as_slice(),
        };
        let route = match (before, mode) {
            ([PartStep::Host(w)], PageMode::New) => from_open && !from_new && field_write(w),
            ([PartStep::Host(w)], PageMode::Edit) => !from_open && !from_new && field_write(w),
            ([PartStep::Host(TestCall::Page(PageMethod::New)), PartStep::Host(w)], PageMode::New) => {
                from_new && !from_open && field_write(w)
            }
            _ => false,
        };
        route && !failed
    }
}

/// Whether part control `c` stands in the content area, declares no trigger and no property but ApplicationArea and
/// SubPageLink, and links the part by one entry `PartField = field(HostField)` with no SubPageView, Provider or constant,
/// from `part_key_first` (the first field of the part table's key) to `host_key` (the host table's one key field): the part
/// control of every host page of corpus PR 2245 (`part(Lines; "LPS Lines") { SubPageLink = "Doc No." = field("No."); }`).
fn key_link(c: &ir::Control, host_key: usize, part_key_first: Option<usize>) -> bool {
    let Some(link) = c.part_link.as_ref() else {
        return false;
    };
    let one_key_entry =
        matches!(link.entries.as_slice(), [ir::LinkEntry::Field(p, h)] if Some(*p) == part_key_first && *h == host_key);
    let bare = ir::PartLink {
        entries: Vec::new(),
        ..link.clone()
    } == ir::PartLink::default();
    one_key_entry
        && bare
        && !c.factbox
        && c.triggers.is_empty()
        && c.ext_triggers.is_empty()
        && c.props
            .iter()
            .all(|(name, _)| name == "applicationarea" || name == "subpagelink")
}

/// The host table of corpus PR 2245, table 62940 "LPS Host", line for line (`pinned_body::table_lines`): its two triggers
/// log the row through the table's `Show` and change nothing (a body that writes a field or another record, a field
/// trigger or another key type is no cell). `«V»` is the trigger's log variable, `«L»` the log codeunit.
const HOST_TABLE: [&str; 7] = [
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var «V»: Codeunit \"«L»\"; begin «V».Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var «V»: Codeunit \"«L»\"; begin «V».Add(('H.OnModify:' + Show())); end",
    "procedure Show: begin exit(((Rec.\"No.\" + '/') + Rec.\"Name\")); end",
];

/// The part table of corpus PR 2245, table 62941 "LPS Line": its key starts with the link field, and it has no trigger.
const PART_TABLE: [&str; 4] = [
    "DataClassification = SystemMetadata",
    "field 1 \"Doc No.\": Code[20]",
    "field 2 \"Line No.\": Integer",
    "key \"Doc No.\", \"Line No.\" {Clustered=true}",
];

/// The table's own `Show`, the other procedure the host table's triggers call (`«H»` is the host table).
const SHOW: &str = "\"«H»\".Show: begin exit(((Rec.\"No.\" + '/') + Rec.\"Name\")); end";

/// Whether host table `host` and part table `part` (object indexes) read line for line as the probe's (`HOST_TABLE`,
/// `PART_TABLE`), their fields declare no property but DataClassification (an InitValue, NotBlank or TableRelation is no
/// cell), nothing subscribes to their events, and the host triggers call only the log codeunit's Add and the table's Show.
fn tables_are(engine: &crate::Engine, host: usize, part: usize) -> bool {
    let (mut host_callees, mut part_callees) = (Vec::new(), Vec::new());
    let mut names = Names::default();
    let program = &engine.program;
    let callees = [LOG_ADD[0], SHOW];
    fields_plain(program, host)
        && fields_plain(program, part)
        && table_is(engine, host, &HOST_TABLE, &mut host_callees, &mut names)
        && table_is(engine, part, &PART_TABLE, &mut part_callees, &mut Names::default())
        && part_callees.is_empty()
        && callees_are(engine, &host_callees, &callees, &mut names)
}
