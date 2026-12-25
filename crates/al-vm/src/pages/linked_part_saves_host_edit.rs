//! Whether the first call on a TestPage host's part linked by SubPageLink saves the host's unsaved edit (al-runner issue
//! 10828). BC saves the edit at that call: the host table's OnModify runs there, the stored row holds the edit right after
//! it, and Close saves nothing more (corpus PRs 2245, 2508 and 2723, pages/parts/LinkedPartCallSavesHostEdit.al, codeunit
//! 62950 "LPS Tests", {ListPlus,Card,Document}_Linked_*: `read_log` = `[H.OnModify:/N1;]`, `[H.OnModify:H1/N1;]` after
//! OpenEdit, and `close_log` = `[]`). It runs through assumption `linked-part-call-saves-host-edit` until a corpus bump pins
//! the probes.
//!
//! The probe varies the host type (ListPlus, Card, Document), the first call (Visible(), Editable(), First(), Last(),
//! New() of the part, Value() of a part field), the route (OpenNew then a SetValue that inserts the row; OpenNew + New()
//! and the same SetValue; OpenEdit on the stored host and a SetValue) and the rows of the part table, and BC gives the same
//! answer on each: the gate admits each measured value and does not tell them apart, but for one row state. Rows that match the link may be any number, with or
//! without others (*_MatchRow_*, *_Match2_*, *_MatchMany_*, *_OtherAndMatchRow_*); without a matching row, the cells hold
//! only rows sorting after the linked value (*_OtherRows_*), so a table whose rows all miss the link and include one sorting
//! before it keeps main's path (`measured_rows`).
//!
//! Not served, because the runner stops before the part call and so takes main's path there: OpenNew + New(), where main's
//! SetValue inserts no row for a host table without the OnRename of the cells that measured that focus (`new_row_focus.rs`),
//! and a matching row after OpenNew, where main refuses a new unsaved host whose part shows rows of the blank key.
//!
//! A blank value typed, a property but ApplicationArea on a control of either page, a host page laid out otherwise than one
//! group of No. and Name followed by the part (`host_layout_is`), a part page that is not a repeater with the one column
//! "Line No." (`part_layout_is`), a host table that does not hold exactly one row at the call, or a stored row with a blank key
//! after OpenEdit is no cell and keeps main's path.
//!
//! The part's area decides: the same part in the FactBoxes saves nothing at Visible() and Close saves the edit
//! (FactBoxLinked_*: `read_log` = `[]`), which is main's path. Every other fact the cells hold fixed is required by equality
//! (`linked_part_call_saves`), and a shape outside it keeps main's path: in `first_part_access` a first call that is not a
//! field read saves nothing, and a first field read saves on a Document and refuses elsewhere.
//!
//! The host and part tables must read line for line as the probe's (`tables_are`): their trigger bodies and field properties
//! decide what the save writes and logs, and a failing, writing or otherwise different trigger is no cell, so it keeps main's
//! path. So do the declarations of what the triggers call (`callees_measured`): the probe's log of corpus PR 2245 and the
//! shared trace of the file as it is now (codeunit 53001 "SH Trace"). The save itself is `save_host_edit_at_part_call` (`part_call_saves_host_edit.rs`), the one entry point of the
//! save at a part's first call, linked or not.

use super::new_host_part_bodies::{LOG_ADD, fields_plain, unlinked_controls_plain};
use super::part_call_save_pins::LOG;
use super::part_call_saves_host_edit::NAME;
use super::pinned_body::{Callees, Names, callee_declarations_are, callees_are_or_trace, table_is};
use super::pinned_shape::{PartStep, PinnedPart, TestCall};
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether call `m` on `target` of part `child` (on the part itself when `target` is `None`) is a first call corpus PRs
    /// 2245, 2508 and 2723 measure saving the edit of `host`, every fact the cells hold by equality:
    /// - the call: Visible(), Editable(), First(), Last() or New() of the part, or Value() of a field of it
    ///   (`*_Linked_*_Part{Visible,Editable,First,Last,New}`, `*_Linked_*_ColumnValue`). A field read on a Document keeps
    ///   `first_part_access`'s pinned save (corpus:"LT QI SP Tests"/QI_HostPlain_ChangedValue), so it is not taken here;
    /// - the host: a ListPlus, a Card or a Document, opened by the test, not modally and not as a lookup; the calls on it and
    ///   its part since it opened are one SetValue of a field control, with no database write between the calls
    ///   (`measured_steps`); its edit is that one Text field outside the key,
    ///   to a value that is not blank (`one_text_field_edited`); its Rec has no filter and no marks; its table holds that one row
    ///   at the call (`source_table_holds`), with a non-blank key after OpenEdit;
    /// - the two tables: line for line those of the probe, the trigger bodies and field properties included (`tables_are`);
    /// - the host page: no trigger, one group holding the fields No. and Name, then this one part outside it, no system part,
    ///   control add-in or action, no property but ApplicationArea on a control (`part_pages_are`, `host_layout_is`,
    ///   `unlinked_controls_plain`);
    /// - the part control: in the content area, no trigger, no property but ApplicationArea and SubPageLink; the link is one
    ///   entry `PartField = field(HostKey)` from the first field of the part's key to the host table's one key field, with no
    ///   SubPageView and no Provider (`key_link`);
    /// - the part: a ListPart over a stored table, with no trigger, page extension or subscriber (`part_pages_are`), its page a
    ///   repeater with the one column "Line No." and nothing else (`part_layout_is`), no property but ApplicationArea on a control
    ///   (`unlinked_controls_plain`); its rows as a row cell holds them (`measured_rows`).
    ///
    /// Two facts have no neighbor test because no test can build them: a Provider on the part names a second part, which
    /// `part_pages_are` refuses, and marks on the host's Rec need a call a TestPage does not have, from a host page with no
    /// trigger that was not run modally.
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
        let (doc_field, line_field) = {
            let prec = self.page_rec(child);
            let t = self.table(&prec)?;
            match t.keys[0].as_slice() {
                &[doc, line] => (doc, line),
                _ => return Ok(false),
            }
        };
        {
            let engine = self.engine();
            let part_page = child.borrow().object as usize;
            if !unlinked_controls_plain(&engine, o)
                || !unlinked_controls_plain(&engine, part_page)
                || !host_layout_is(page_of(&engine, host), host_key_field)
                || !part_layout_is(page_of(&engine, child), line_field)
            {
                return Ok(false);
            }
            let Some(idx) = child.borrow().host.as_ref().map(|(_, i)| *i) else {
                return Ok(false);
            };
            if !key_link(&page_of(&engine, host).controls[idx], host_key_field, doc_field) {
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
        if !self.part_pages_are(child, &pin)? {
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
        if !tables_are(&self.engine(), host_table, part_table) {
            return Ok(false);
        }
        let linked = hrec.borrow().fields[host_key_field].clone();
        // OpenEdit opens the stored row H1; a stored row with a blank key is no cell. OpenNew inserts the blank key.
        let key_measured = mode == PageMode::New || matches!(&linked, Value::Code(k) if !k.is_empty());
        if !key_measured || !self.source_table_holds(host, 1) {
            return Ok(false);
        }
        self.measured_rows(child, doc_field, &linked)
    }

    /// Whether the rows of the part table (`doc_field` is its link field, `linked` the host's key value) are those of a cell
    /// of corpus PRs 2245, 2508 and 2723: some row matches the link, or every row sorts after `linked` (none at all
    /// included).
    fn measured_rows(&mut self, child: &St, doc_field: usize, linked: &Value) -> Result<bool, Signal> {
        let prec = self.page_rec(child);
        let table = self.table(&prec)?.object;
        let every_row = Rc::new(RefCell::new(self.fresh_record(table, false)));
        let rows = self.gate_read(|s| s.view_rows(&every_row, usize::MAX))?;
        let mut all_after = true;
        for row in &rows {
            if Self::same_values(std::slice::from_ref(&row[doc_field]), std::slice::from_ref(linked)) {
                return Ok(true);
            }
            all_after &= ops::compare(&row[doc_field], linked)?.is_gt();
        }
        Ok(all_after)
    }

    /// Whether the test's calls on `host` and its part `child` since the host opened are those of a route corpus PRs 2245,
    /// 2508 and 2723 measure, the running call on the part last:
    /// - OpenNew, then one SetValue of a field control of the host, which inserted the row OpenNew started
    ///   (`*_Linked_OpenNew_*`: `PageMode::New`, `draft_from_open`);
    /// - OpenEdit on the stored host, then that SetValue (`*_Linked_OpenEdit_HostRow_*`: `PageMode::Edit` on a row neither
    ///   OpenEdit nor New() started). New() after OpenEdit and OpenEdit on an empty table are no cell, and OpenNew + New()
    ///   is not served (module header).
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
            _ => false,
        };
        route && !failed
    }
}

/// Whether part control `c` stands in the content area, declares no trigger and no property but ApplicationArea and
/// SubPageLink, and links the part by one entry `PartField = field(HostField)` with no SubPageView, Provider or constant,
/// from `part_key_first` (the first field of the part table's key) to `host_key` (the host table's one key field): the part
/// control of every host page of corpus PR 2245 (`part(Lines; "LPS Lines") { SubPageLink = "Doc No." = field("No."); }`).
fn key_link(c: &ir::Control, host_key: usize, part_key_first: usize) -> bool {
    let Some(link) = c.part_link.as_ref() else {
        return false;
    };
    let one_key_entry =
        matches!(link.entries.as_slice(), [ir::LinkEntry::Field(p, h)] if *p == part_key_first && *h == host_key);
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

/// Whether `page` lays out as the host pages of the cells, control for control: a `group(General)` holding the fields of
/// Rec `No.` (`key_field`) and `Name`, then the part directly in the content area, and nothing else (no system part,
/// control add-in or action, which the test client lists as no control).
fn host_layout_is(page: &ir::Page, key_field: usize) -> bool {
    let shows = |c: &ir::Control, field: usize| {
        c.kind == al_ir::ControlKind::Field
            && c.parent == Some(0)
            && matches!(c.binding, ir::Binding::Field(f) if f == field)
    };
    page.dropped_parts == 0
        && page.action_areas.is_empty()
        && matches!(page.controls.as_slice(), [group, key, name, part]
            if group.kind == al_ir::ControlKind::Group
                && group.parent.is_none()
                && !group.fixed_or_grid
                && shows(key, key_field)
                && shows(name, NAME)
                && part.kind == al_ir::ControlKind::Part
                && part.parent.is_none())
}

/// Whether `page` lays out as the part page of every cell, `repeater(Rows) { field("Line No."; ..) }` and nothing else:
/// the one column, bound to `line_field` (the part table's second key field), is the one a Value() read takes.
fn part_layout_is(page: &ir::Page, line_field: usize) -> bool {
    page.dropped_parts == 0
        && page.action_areas.is_empty()
        && matches!(page.controls.as_slice(), [rows, column]
            if rows.kind == al_ir::ControlKind::Repeater
                && column.kind == al_ir::ControlKind::Field
                && column.parent == Some(0)
                && matches!(column.binding, ir::Binding::Field(f) if f == line_field))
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

/// The table's own `Show`, the other procedure the host table's triggers call (`«H»` is the host table), and its
/// declaration.
const SHOW_SIGNATURE: &str = "\"«H»\".Show(): Text";
const SHOW: &str = "\"«H»\".Show: begin exit(((Rec.\"No.\" + '/') + Rec.\"Name\")); end";

/// The declaration of the log codeunit of corpus PR 2245 (62942 "LPS Log"), whose object is `LOG`.
const LOG_SIGNATURE: &str = "\"«L»\".Add(Entry: Text)";

/// Whether the procedures the host table's triggers call are the table's `Show` and the Add of one of the two logs the probe
/// has used, each by body and by declaration (`host` and `part` are the tables of the pages): the codeunit 62942 "LPS Log"
/// of corpus PR 2245 (`LOG_ADD`, `LOG`), or the shared trace, whose body and declarations `trace_log_routine` compares.
fn callees_measured(engine: &crate::Engine, callees: &Callees, host: usize, part: usize, names: &mut Names) -> bool {
    let tables = [host, part];
    let signatures = [LOG_SIGNATURE, SHOW_SIGNATURE];
    callees_are_or_trace(engine, &tables, callees, &[LOG_ADD[0], SHOW], names)
        && callee_declarations_are(engine, host, Some(&tables), callees, &signatures, &[LOG, &[]], names)
}

/// Whether host table `host` and part table `part` (object indexes) read line for line as the probe's (`HOST_TABLE`,
/// `PART_TABLE`), their fields declare no property but DataClassification (an InitValue, NotBlank or TableRelation is no
/// cell), nothing subscribes to their events, and the host triggers call only a log's Add and the table's Show
/// (`callees_measured`).
fn tables_are(engine: &crate::Engine, host: usize, part: usize) -> bool {
    let (mut host_callees, mut part_callees) = (Vec::new(), Vec::new());
    let mut names = Names::default();
    let program = &engine.program;
    fields_plain(program, host)
        && fields_plain(program, part)
        && table_is(engine, host, &HOST_TABLE, &mut host_callees, &mut names)
        && table_is(engine, part, &PART_TABLE, &mut part_callees, &mut Names::default())
        && part_callees.is_empty()
        && callees_measured(engine, &host_callees, host, part, &mut names)
}
