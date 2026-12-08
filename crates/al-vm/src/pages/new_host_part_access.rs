//! The insert of a TestPage's new host that the first call on one of its parts makes (`new_host_on_part_access`, called by
//! `first_part_access` in `parts.rs` for every test call on a part). A host the test opened with OpenNew stands on a new,
//! unsaved record; BC inserts it (the page's OnInsertRecord, then the table's OnInsert, with nothing typed) at the first call
//! that reaches one of its parts:
//! - a part linked by a field: a read of a part field, the part's `First()`, `Visible()` or `Editable()`, on a Document or a
//!   Card host (pages/parts/PartLineBeforeHostKey.al QH_* and R6920_*_OpenNew_*; the doc comment of `new_host_on_part_access`);
//! - a part without a link (no SubPageLink entry and no Provider): `Visible()`, `Editable()`, `First()` or `Last()` of the
//!   part, or `Visible()`, `Editable()` or `Value()` of one of its columns, on a ListPlus, a Card or a Document host, and
//!   nothing at `Visible()` of a part in the FactBoxes (corpus PR 2042, pages/parts/NewHostUnlinkedPartRead.al, and corpus
//!   PR 2048, pages/parts/NewHostUnlinkedPartShapes.al;
//!   `unlinked_insert_call`, `unlinked_first_call_measured`). The same calls on other pages refuse; any other first call keeps
//!   main's behavior (no insert). It runs through assumption `new-host-unlinked-part-read` until a corpus bump pins the
//!   probes.
//!
//! An insert that `Visible()` or `Editable()` of a field-linked part tried and that failed is swallowed (`part_insert_swallowed.rs`).

use super::pinned_shape::PinnedPart;
use super::*;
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
        // A part without a link reads nothing again after the insert (`insert_draft`).
        self.pages.insert_keeps_parts = !field_linked;
        let r = self.save_row(host);
        self.pages.insert_keeps_parts = false;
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
            Some(ControlTarget::Control(_)) => field_read || matches!(m, PageMethod::Visible | PageMethod::Editable),
            Some(_) => false,
        }
    }

    /// A first call on part `child`, which has no link, at which BC inserts the new host (`unlinked_insert_call`), while the
    /// host is a new, unsaved record nothing was typed into: on the measured pages (`unlinked_first_call_measured`) it inserts
    /// the host, or nothing for a part in the FactBoxes, through assumption `new-host-unlinked-part-read`; on any other pages
    /// it is refused. `on_part`: the call is on the part itself, not on one of its columns.
    fn unlinked_part_first_call(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        on_part: bool,
    ) -> Result<bool, Signal> {
        // The probes open the host with OpenNew only; a new row that New() or OpenEdit on an empty table started is not measured.
        if !host.borrow().draft_from_open {
            return unsupported(format!(
                "{m}() of a part without a link or of one of its columns, the first call on it, while its host is a new row OpenNew did not start (not pinned)"
            ));
        }
        let measured = self.unlinked_first_call_measured(host, child, on_part && m == PageMethod::Visible)?;
        if measured == UnlinkedFirstCall::Unmeasured {
            return unsupported(format!(
                "{m}() of a part without a link or of one of its columns, the first call on it, while its host is a new, unsaved record, on pages other than the measured ones (not pinned)"
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewHostUnlinkedPartRead);
        if measured == UnlinkedFirstCall::InsertsNothing {
            return Ok(false);
        }
        self.insert_new_host_for_part(host, m, false)
    }

    /// What the first call on part `child` does on the pages corpus PR 2042 (pages/parts/NewHostUnlinkedPartRead.al, codeunit
    /// "LT NU Tests") and corpus PR 2048 (pages/parts/NewHostUnlinkedPartShapes.al, codeunit "LT NX Tests") measure, the same
    /// on every supported major, every fact required:
    /// - a ListPlus, a Card or a Document host, and the pages (`part_pages_are`): the host declares no trigger and no property
    ///   but the plain ones, and its controls are groups, fields of Rec without a trigger and this one part; the part is a
    ///   ListPart with no trigger and no property but the plain ones, over a stored table, with a repeater of fields of Rec
    ///   without a trigger; no page extension, table extension of the part's table or subscriber; the part's Rec has no
    ///   filter and no marks;
    /// - the part control: no SubPageLink, SubPageView or Provider, no trigger, and no property but ApplicationArea;
    /// - the part shows no row.
    ///
    /// `Visible()` of the part (`visible_of_part`) is measured on more pages:
    /// - a part that shows a row, on a ListPlus or a Document host (_ListPlus_LineExists_PartVisible,
    ///   _Document_LineExists_PartVisible: the host inserted, the part still on its row);
    /// - with no row, on a ListPlus or a Document host whose page triggers are among `TRACED_HOST_TRIGGERS` and whose part's
    ///   among `TRACED_PART_TRIGGERS` (_TracedListPlus_PartVisible, _TracedDocument_PartVisible: `[P.OnInsertRecord:;H.OnInsert:/;]`
    ///   at the call, no other trigger);
    /// - a CardPart in the content of a Card host (NewHostUnlinkedCardPart_Card_PartVisible: `[H.OnInsert:/;]`);
    /// - with no row, on a ListPlus host with no trigger, a part control whose only other property is a SubPageView
    ///   (NewHostViewOnlyPart_ListPlus_PartVisible, `where(Note = const('A'))`: `[H.OnInsert:/;]`); what the view keeps or
    ///   sorts does not matter while the part shows no row;
    /// - a CardPart or a ListPart in the FactBoxes of a Card host: no insert (NewHostUnlinkedFactBox_Card_PartVisible,
    ///   NewHostUnlinkedListFactBox_Card_PartVisible: `[]` at the call and at Close, 0 host rows).
    fn unlinked_first_call_measured(
        &self,
        host: &St,
        child: &St,
        visible_of_part: bool,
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
        // (factbox, view): whether the part control stands in the FactBoxes, and whether it declares a SubPageView.
        let control = child.borrow().host.as_ref().and_then(|(_, i)| {
            let engine = self.engine();
            let c = &page_of(&engine, host).controls[*i];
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
        });
        let Some((factbox, view)) = control else {
            return Ok(UnlinkedFirstCall::Unmeasured);
        };
        if view && !(visible_of_part && list_plus && no_row && !factbox) {
            return Ok(UnlinkedFirstCall::Unmeasured);
        }
        let traced = visible_of_part && !card && no_row && !view;
        let shape_ok = if factbox {
            visible_of_part && card && no_row
        } else {
            no_row || (visible_of_part && !card)
        };
        let pin = PinnedPart {
            host_type,
            host_triggers: if traced { &TRACED_HOST_TRIGGERS } else { &[] },
            part_triggers: if traced { &TRACED_PART_TRIGGERS } else { &[] },
            part_properties: &[],
            part_variable_controls: false,
            part_variable_validate: false,
            part_field_validate_update: false,
            part_expression_controls: false,
            unlinked: true,
            card_part: visible_of_part && card,
            view_filter: view,
            sibling_parts: false,
            user_filter: false,
        };
        Ok(if !shape_ok || !self.part_pages_are(child, &pin)? {
            UnlinkedFirstCall::Unmeasured
        } else if factbox {
            UnlinkedFirstCall::InsertsNothing
        } else {
            UnlinkedFirstCall::Inserts
        })
    }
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
