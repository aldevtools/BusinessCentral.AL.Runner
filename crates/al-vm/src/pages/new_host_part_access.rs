//! The insert of a TestPage's new host that the first call on one of its parts makes (`new_host_on_part_access`, called by
//! `first_part_access` in `parts.rs` for every test call on a part). A host the test opened with OpenNew stands on a new,
//! unsaved record; BC inserts it (the page's OnInsertRecord, then the table's OnInsert, with nothing typed) at the first call
//! that reaches one of its parts:
//! - a part linked by a field: a read of a part field, the part's `First()`, `Visible()` or `Editable()`, on a Document or a
//!   Card host (pages/parts/PartLineBeforeHostKey.al QH_* and R6920_*_OpenNew_*; the doc comment of `new_host_on_part_access`);
//! - a part without a link (no SubPageLink entry and no Provider): `Visible()` or `Editable()` of the part itself on a ListPlus,
//!   a Card or a Document host (corpus PR 2042, pages/parts/NewHostUnlinkedPartRead.al; `unlinked_part_read_measured` has the
//!   measured shape). It runs through assumption `new-host-unlinked-part-read` until a corpus bump pins the probe.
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
    /// refused. A part without a link: `unlinked_part_read_measured`. `target` is the control of the part the call was made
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
        let part_prop_read = matches!(m, PageMethod::Visible | PageMethod::Editable) && target.is_none();
        if unlinked && part_prop_read && !shows_rows && !reached_before && !host.borrow().dirty {
            if !self.unlinked_part_read_measured(host, child)? {
                return unsupported(format!(
                    "{m}() of a part without a link, the first call on it, while its host is a new, unsaved record, on pages other than the measured ones (not pinned)"
                ));
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewHostUnlinkedPartRead);
            return self.insert_new_host_for_part(host, m, false);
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

    /// The shape corpus PR 2042 measures (pages/parts/NewHostUnlinkedPartRead.al, codeunit "LT NU Tests": `[H.OnInsert:;]` and
    /// 1 host row right after the read, nothing more at Close, on BC 27.5, 28.5 and 29.0): a ListPlus (:204
    /// NewHostUnlinkedPart_ListPlus_PartVisible, :221 _ListPlus_PartEditable), a Card (:274 _Card_PartVisible) or a Document
    /// (:310 _Document_PartVisible) host, every fact required:
    /// - the pages (`part_pages_are`): the host declares no trigger and no property but the plain ones, and its controls are
    ///   groups, fields of Rec without a trigger and this one part; the part is a ListPart with no trigger and no property but
    ///   the plain ones, over a stored table, with a repeater of fields of Rec without a trigger; no page extension, table
    ///   extension of the part's table or subscriber; the part's Rec has no filter and no marks;
    /// - the part control: no SubPageLink, SubPageView or Provider, no trigger, and no property but ApplicationArea;
    /// - the part shows no row (the probe's lines table is empty).
    fn unlinked_part_read_measured(&self, host: &St, child: &St) -> Result<bool, Signal> {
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
            c.part_link.as_ref().is_none_or(|l| *l == ir::PartLink::default())
                && c.triggers.is_empty()
                && c.ext_triggers.is_empty()
                && c.props.iter().all(|(name, _)| name == "applicationarea")
        });
        let no_row = {
            let c = child.borrow();
            c.cursor != Cursor::Row && c.window.is_empty()
        };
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
        Ok(declaration && no_row && self.part_pages_are(child, &pin)?)
    }
}
