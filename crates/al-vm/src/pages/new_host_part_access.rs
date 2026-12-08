//! The insert of a TestPage's new host that the first call on one of its parts makes (`new_host_on_part_access`, called by
//! `first_part_access` in `parts.rs` for every test call on a part). A host the test opened with OpenNew stands on a new,
//! unsaved record; BC inserts it (the page's OnInsertRecord, then the table's OnInsert, with nothing typed) at the first call
//! that reaches one of its parts:
//! - a part linked by a field: a read of a part field, the part's `First()`, `Visible()` or `Editable()`, on a Document or a
//!   Card host (pages/parts/PartLineBeforeHostKey.al QH_* and R6920_*_OpenNew_*; the doc comment of `new_host_on_part_access`);
//! - a part without a link (no SubPageLink entry and no Provider): `Visible()`, `Editable()` or `First()` of the part, or
//!   `Visible()` or `Value()` of one of its columns, on a ListPlus, a Card or a Document host (corpus PR 2042,
//!   pages/parts/NewHostUnlinkedPartRead.al, and corpus PR 2048, pages/parts/NewHostUnlinkedPartShapes.al;
//!   `unlinked_insert_call`, `unlinked_part_read_measured`). The same calls on other pages refuse; any other first call keeps
//!   main's behavior (no insert). It runs through assumption `new-host-unlinked-part-read` until a corpus bump pins the
//!   probes.
//!
//! An insert that `Visible()` or `Editable()` of a field-linked part tried and that failed is swallowed (`part_insert_swallowed.rs`).

use super::pinned_shape::PinnedPart;
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// A call reaches part `child` of a Document host that is a new, unsaved record: a read of a part field, the part's First,
    /// Visible() or Editable() inserts the host (page OnInsertRecord and table OnInsert, nothing typed), and the parts link to it and read their rows
    /// again, with or without rows of the blank key (pages/parts/PartLineBeforeHostKey.al:1967
    /// QH_BlankRows_ReadPart_Stored, :2032 QH_NoRows_ReadPartControl, :2057 QH_OtherKeyRows_ReadPartControl, :2083
    /// QH_BlankRows_PartFirst, :2142 QH_BlankRows_ReadPartControlTwice_TraceHost). Pinned for a field-linked part of a host
    /// nothing was typed into, reached the first time; any other call on such a part while it shows rows of the blank key is
    /// refused. A part without a link: `unlinked_insert_call`, `unlinked_part_first_call`. `target` is the control of the part the call was made
    /// on (`None` for a call on the part itself). `Ok(true)`: the call was handled here.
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
        // After a swallowed insert nothing tries again (`part_insert_swallowed.rs`; corpus:"LT DL Tests" R7031_* `editable_log = []`).
        if !new_host || !self.has_source(host) || host.borrow().part_insert_swallowed {
            return Ok(false);
        }
        let shows_rows = host.borrow().new_host_part_rows;
        let o = host.borrow().object as usize;
        let engine = self.engine();
        let idx = child.borrow().host.as_ref().map(|(_, c)| *c);
        let link = idx.and_then(|i| page_of(&engine, host).controls[i].part_link.as_ref());
        let field_linked = link.is_some_and(|l| l.entries.iter().any(|e| matches!(e, ir::LinkEntry::Field(..))));
        let unlinked = link.is_none_or(|l| l.entries.is_empty() && l.provider.is_none());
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
        let pinned_call = field_read || matches!(m, PageMethod::First | PageMethod::Visible | PageMethod::Editable);
        let host_type = self.engine.object_facts[o].page_type.clone();
        if !matches!(host_type, Some(al_ir::PageType::Document | al_ir::PageType::Card)) || !field_linked {
            if shows_rows {
                return unsupported(format!(
                    "{m} on a part while its new host shows rows of the blank key in another part (not pinned)"
                ));
            }
            return Ok(false);
        }
        if !pinned_call || reached_before || host.borrow().dirty {
            if shows_rows {
                return unsupported(format!(
                    "{m} on a part whose new, unsaved host shows rows of the blank key, other than a first field read or First of a host nothing was typed into (not pinned)"
                ));
            }
            // Kept, not pinned: a call other than a field read or First on the part of a new host whose part shows no rows
            // inserts nothing, as before (the write paths save the host themselves: `save_unsaved_host_first`).
            return Ok(false);
        }
        self.insert_new_host_for_part(host, m, true)
    }

    /// The insert of new host `host` that call `m` on one of its parts makes; `field_linked`: the part is linked by a field.
    /// Answers `Ok(true)` (the call was handled).
    fn insert_new_host_for_part(&mut self, host: &St, m: PageMethod, field_linked: bool) -> Result<bool, Signal> {
        let used = self.ret_used;
        let writes = self.write_mark();
        let fields = self.page_rec(host).borrow().fields.clone();
        host.borrow_mut().dirty = true;
        let r = self.save_row(host);
        self.ret_used = used;
        match r {
            // A failed insert that Visible() or Editable() of a field-linked part tried is swallowed (`part_insert_swallowed.rs`;
            // corpus:"LT DL Tests" R7031_*).
            Err(Signal::Error(e)) if field_linked && matches!(m, PageMethod::Visible | PageMethod::Editable) => {
                self.swallow_part_prop_insert(host, m, &e, writes, &fields)?;
                return Ok(true);
            }
            // Corpus PR 2042 measures no failing insert for a part without a link.
            Err(Signal::Error(_)) if !field_linked => {
                return unsupported(format!(
                    "a failed insert of a new host that {m}() of a part without a link tried (not pinned)"
                ));
            }
            r => r?,
        }
        host.borrow_mut().new_host_part_rows = false;
        // corpus:"LT Y80 NH Tests" Y80_NH_{Card,Doc}_*: `read log at open` = `HI:|;LN:;LN:;LN:`.
        let stored = !host.borrow().draft;
        host.borrow_mut().host_stored_blank_key = stored;
        Ok(true)
    }

    /// Whether `m` (on the part itself when `target` is `None`, else on its control `target`) is a first call on a part without
    /// a link at which BC inserts the new host: `Visible()`, `Editable()` and `First()` of the part, `Visible()` and `Value()` of
    /// a column (corpus PR 2042 NewHostUnlinkedPartRead.al :204 _ListPlus_PartVisible, :221 _ListPlus_PartEditable, :274
    /// _Card_PartVisible, :310 _Document_PartVisible; corpus PR 2048 NewHostUnlinkedPartShapes.al _Card_PartEditable,
    /// _Document_PartEditable, _{ListPlus,Card,Document}_ColumnVisible, _ColumnValue and _PartFirst: `[H.OnInsert:/;]` and 1
    /// host row right after the call). Kept as on main, not pinned: any other first call inserts nothing (a SetValue saves the
    /// host on its own write path, `save_unsaved_host_first`; corpus:"LT Y80 CC Tests"/Y80_CC_Doc_OpenNew reads Caption() of
    /// part columns on such a host and observes no row).
    fn unlinked_insert_call(m: PageMethod, target: Option<&ControlTarget>, field_read: bool) -> bool {
        match target {
            None => matches!(m, PageMethod::Visible | PageMethod::Editable | PageMethod::First),
            Some(ControlTarget::Control(_)) => field_read || m == PageMethod::Visible,
            Some(_) => false,
        }
    }

    /// A first call on part `child`, which has no link, at which BC inserts the new host (`unlinked_insert_call`), while the
    /// host is a new, unsaved record nothing was typed into: on the measured pages (`unlinked_part_read_measured`) it inserts
    /// the host through assumption `new-host-unlinked-part-read`; on any other pages it is refused. `on_part`: the call is on
    /// the part itself, not on one of its columns.
    fn unlinked_part_first_call(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        on_part: bool,
    ) -> Result<bool, Signal> {
        // A part that shows a row: Visible() of the part on a ListPlus and a Document host (corpus PR 2048
        // _ListPlus_LineExists_PartVisible, _Document_LineExists_PartVisible: the host inserted, the part still on its row).
        let rows_measured = on_part && m == PageMethod::Visible;
        if !self.unlinked_part_read_measured(host, child, rows_measured)? {
            return unsupported(format!(
                "{m}() of a part without a link, the first call on it, while its host is a new, unsaved record, on pages other than the measured ones (not pinned)"
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewHostUnlinkedPartRead);
        self.insert_new_host_for_part(host, m, false)
    }

    /// The pages corpus PR 2042 (pages/parts/NewHostUnlinkedPartRead.al, codeunit "LT NU Tests") and corpus PR 2048
    /// (pages/parts/NewHostUnlinkedPartShapes.al, codeunit "LT NX Tests") measure, the same on every supported major, every
    /// fact required:
    /// - a ListPlus, a Card or a Document host, and the pages (`part_pages_are`): the host declares no trigger and no property
    ///   but the plain ones, and its controls are groups, fields of Rec without a trigger and this one part; the part is a
    ///   ListPart with no trigger and no property but the plain ones, over a stored table, with a repeater of fields of Rec
    ///   without a trigger; no page extension, table extension of the part's table or subscriber; the part's Rec has no
    ///   filter and no marks;
    /// - the part control: in the page's content, not its FactBoxes (a FactBox CardPart's Visible() inserts nothing, corpus PR
    ///   2048 NewHostUnlinkedFactBox_Card_PartVisible); no SubPageLink, SubPageView or Provider, no trigger, and no property
    ///   but ApplicationArea;
    /// - the part shows no row, or (with `rows_measured`) a row on a ListPlus or a Document host.
    fn unlinked_part_read_measured(&self, host: &St, child: &St, rows_measured: bool) -> Result<bool, Signal> {
        let o = host.borrow().object as usize;
        let host_type = self.engine.object_facts[o].page_type.clone();
        let Some(host_type) = host_type.filter(|t| {
            matches!(
                t,
                al_ir::PageType::ListPlus | al_ir::PageType::Card | al_ir::PageType::Document
            )
        }) else {
            return Ok(false);
        };
        let declaration = child.borrow().host.as_ref().is_some_and(|(_, i)| {
            let engine = self.engine();
            let c = &page_of(&engine, host).controls[*i];
            !c.factbox
                && c.part_link.as_ref().is_none_or(|l| *l == ir::PartLink::default())
                && c.triggers.is_empty()
                && c.ext_triggers.is_empty()
                && c.props.iter().all(|(name, _)| name == "applicationarea")
        });
        let no_row = {
            let c = child.borrow();
            c.cursor != Cursor::Row && c.window.is_empty()
        };
        let rows_ok = no_row || (rows_measured && host_type != al_ir::PageType::Card);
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
            sibling_parts: false,
            user_filter: false,
        };
        Ok(declaration && rows_ok && self.part_pages_are(child, &pin)?)
    }
}
