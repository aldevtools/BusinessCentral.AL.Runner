//! The line a ListPart stands on when its host links it by one Code key (al-runner issue 7380; BC 28.5, assumption
//! `blank-enum-new-line-empty-values`, corpus PR 2668 "EBN Enum Blank Rule Tests"). The rule holds for one shape
//! (`key_linked_part`): a Card and a ListPart with AutoSplitKey and DelayedInsert where neither page nor table runs code.
//! 1. The part shows the lines under its host's key when the host's record is stored. A header whose key the test typed
//!    under OpenNew is stored at the first step on the part, not when the key is typed (`store_typed_header`). Without a
//!    stored header (none exists, or the typed key is taken) the part shows no stored line, also when lines with that key
//!    exist (`move_without_header`).
//! 2. A blank new line follows the lines under OpenEdit, and under OpenNew when the typed key was free. A part opened for view
//!    and one under a taken key have none: New() there raises DB:ClientInsertDenied (`new_denied_by_header`).
//! 3. A part without a stored header under OpenView or a taken key stands on no line: a write raises TestRowNotFound and a
//!    read gives '' (`control_without_line`).
//!
//! What a write of the blank member does on the line the part stands on is `blank_enum_rows.rs`. Close after a taken key was not
//! measured: the header stays typed and unsaved, so Close keeps its own answer.

use super::pinned_shape::{PartStep, PinnedPart, TestCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::value::RtType;

/// The ListPart and its Card of the pin (corpus:page:"ENB Line Part" ListPart 62431 with AutoSplitKey and DelayedInsert,
/// no trigger, controls over fields of Rec; corpus:page:"ENB Head Card" Card 62432 with a field and the part, `SubPageLink = "Head No." =
/// field("No.")`).
const PART_PAGES: PinnedPart = PinnedPart {
    host_type: ir::PageType::Card,
    host_triggers: &[],
    part_triggers: &[],
    part_properties: &["autosplitkey", "delayedinsert"],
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

/// How the test opened the Card of a ListPart (`Session::host_open`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum HostOpen {
    Edit,
    View,
    NewHeader,
}

/// The record of the host, as the part's lines depend on it.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Header {
    /// The host stands on a stored record.
    Stored,
    /// OpenEdit or OpenView over a table without a record.
    Absent,
    /// OpenNew, only the key typed, not stored yet, and no stored record holds that key.
    TypedFree,
    /// The same with the key of a stored record: the insert cannot succeed.
    TypedTaken,
}

/// A part of the measured shape (`Session::key_linked_part`).
pub(super) struct KeyLinkedPart {
    pub(super) host: St,
    pub(super) open: HostOpen,
    pub(super) header: Header,
    /// The field index of the host table's key.
    pub(super) key: usize,
}

impl KeyLinkedPart {
    /// Part `st` stands on no line, and New() is denied there (rule points 2 and 3): under a taken key, and under OpenView when it
    /// shows no stored line, with or without a stored header.
    fn without_line(&self, st: &St) -> bool {
        self.header == Header::TypedTaken || (self.open == HostOpen::View && st.borrow().cursor == Cursor::None)
    }
}

impl Session {
    /// The Card that hosts part `st` and how the test opened it, when both pages are those of `PART_PAGES` with
    /// AutoSplitKey = true and DelayedInsert = true (:84-:89) and the Card's table runs no code (:36-:46); `None` for any other part.
    pub(super) fn measured_part_pages(&self, st: &St) -> Result<Option<(St, HostOpen)>, Signal> {
        let (host, Some(_)) = Self::tree_root(st) else {
            return Ok(None);
        };
        let Some(open) = Self::host_open(&host) else {
            return Ok(None);
        };
        if !self.has_source(st)
            || !self.has_source(&host)
            || !self.page_property_true(st, "AutoSplitKey")
            || !self.page_property_true(st, "DelayedInsert")
            || !self.part_pages_are(st, &PART_PAGES)?
        {
            return Ok(None);
        }
        let host_table = self.table(&self.page_rec(&host))?.object as usize;
        Ok(self.table_code_is(host_table, &[]).then_some((host, open)))
    }

    /// Part `st` in the shape the rule was measured on, every fact required: `measured_part_pages`; the link of
    /// `code_key_linked`; a line table that runs no code when a line is stored or its link field is set; and a header in one of
    /// the states of `Header` (`header_state`).
    pub(super) fn key_linked_part(&mut self, st: &St) -> Result<Option<KeyLinkedPart>, Signal> {
        let Some((host, open)) = self.measured_part_pages(st)? else {
            return Ok(None);
        };
        let Some((key, link)) = self.code_key_linked(st, &host)? else {
            return Ok(None);
        };
        let table = self.table(&self.page_rec(st))?.object as usize;
        if !self.table_runs_no_code_for(table, link) {
            return Ok(None);
        }
        let header = self.header_state(st, &host, open, key)?;
        Ok(header.map(|header| KeyLinkedPart {
            host,
            open,
            header,
            key,
        }))
    }

    /// How the test opened the Card that hosts the part, `None` when it opened it any other way: OpenEdit; OpenView; OpenNew
    /// by the test, not modal, on a top-level host.
    fn host_open(host: &St) -> Option<HostOpen> {
        let h = host.borrow();
        if h.test_open_edit() {
            Some(HostOpen::Edit)
        } else if h.test_open_view() {
            Some(HostOpen::View)
        } else {
            (h.opened_new_by_test() && h.host.is_none() && !h.modal).then_some(HostOpen::NewHeader)
        }
    }

    /// The state of the host's record, `None` for one that was not measured. Under OpenNew an unsaved record counts only when the
    /// test's one call on the host and its other parts is a write into the control of the key that raised no error.
    fn header_state(&mut self, st: &St, host: &St, open: HostOpen, key: usize) -> Result<Option<Header>, Signal> {
        if open != HostOpen::NewHeader {
            let absent = self.part_host_shows_no_row(st, open == HostOpen::View);
            return Ok(Some(if absent { Header::Absent } else { Header::Stored }));
        }
        if !host.borrow().draft {
            return Ok(Some(Header::Stored));
        }
        let Some(steps) = Self::part_steps(st) else {
            return Ok(None);
        };
        let only_key_typed = matches!(steps.split_first(), Some((PartStep::Host(TestCall::Write(typed)), rest))
            if page_of(&self.engine(), host).controls[*typed].binding == ir::Binding::Field(key)
                && rest.iter().all(|s| matches!(s, PartStep::Own(_) | PartStep::OwnNo(_))))
            && !host.borrow().tree_calls.iter().any(|c| c.part.is_none() && c.failed);
        if !only_key_typed {
            return Ok(None);
        }
        let taken = self.stored_row(&self.page_rec(host))?.is_some();
        Ok(Some(if taken { Header::TypedTaken } else { Header::TypedFree }))
    }

    /// The field index of the host table's key and of the line's link field, when the host table and the part's link have the
    /// pin's shape: the key is one Code field without property, InitValue, TableRelation or AutoIncrement (:67-:69 `Code[20]`),
    /// and the part's only link entry reads that field (:127 `SubPageLink = "Head No." = field("No.")`).
    fn code_key_linked(&self, st: &St, host: &St) -> Result<Option<(usize, usize)>, Signal> {
        let engine = self.engine();
        let (_, Some(part_ctl)) = Self::tree_root(st) else {
            return Ok(None);
        };
        let host_table = self.table(&self.page_rec(host))?;
        let [key] = host_table.keys[0].as_slice() else {
            return Ok(None);
        };
        let key_field = engine.program.objects[host_table.object as usize]
            .table
            .as_ref()
            .map(|t| &t.fields[*key]);
        let key_pinned = key_field.is_some_and(|f| {
            matches!(f.ty, RtType::Code(_))
                && f.properties.is_empty()
                && f.init.is_none()
                && f.init_text.is_none()
                && !f.auto_increment
                && !f.relation
        });
        let page = page_of(&engine, host);
        let link = page.controls[part_ctl].part_link.as_ref().map(|l| l.entries.as_slice());
        Ok(match link {
            Some([ir::LinkEntry::Field(own, of)]) if of == key && key_pinned => Some((*key, *own)),
            _ => None,
        })
    }

    /// Whether the store holds one header, the host's own with a key that is not blank, and how many lines it holds under the
    /// part's link. The corpus pins that merged so far have one such header; other headers are measured under the assumption.
    pub(super) fn header_and_lines(&mut self, st: &St, part: &KeyLinkedPart) -> Result<(bool, i32), Signal> {
        let rec = self.page_rec(st);
        let filters = rec.borrow().filters.to_vec();
        let lines = self.stored_rows_passing(&rec, filters)?;
        let head = self.page_rec(&part.host);
        let blank = matches!(&head.borrow().fields[part.key], Value::Code(k) if k.is_empty());
        let one = !blank && self.stored_row(&head)?.is_some() && self.stored_rows_passing(&head, Vec::new())? == 1;
        Ok((one, lines))
    }

    /// Whether the host of part `st` stands on no stored record, or the part on no line: the cheap question before
    /// `key_linked_part`.
    fn may_lack_line(st: &St) -> bool {
        let (host, idx) = Self::tree_root(st);
        let h = host.borrow();
        idx.is_some() && (h.draft || h.cursor == Cursor::None || st.borrow().cursor == Cursor::None)
    }

    /// The first step on the part of a header whose key the test typed under OpenNew stores the header (rule point 1): a move, New(),
    /// a write, or the read of a part field. New() and a write store it on their own path (`save_unsaved_host_first`), but not
    /// beside a stored header with the blank key a new header starts with (`draft_stored`). Previous as the first step was
    /// not measured. One header without lines is what corpus:"EBN Enum Blank OpenNew Tests" pins, whatever the store holds beyond that is
    /// the assumption's.
    pub(super) fn store_typed_header(&mut self, st: &St, m: PageMethod) -> Result<(), Signal> {
        use PageMethod::{First, Last, New, Next, SetValue, Value as ReadOrWrite};
        if !matches!(m, First | Last | Next | New | SetValue | ReadOrWrite) || !Self::may_lack_line(st) {
            return Ok(());
        }
        let Some(part) = self.key_linked_part(st)? else {
            return Ok(());
        };
        let stores_itself = matches!(m, New | SetValue) && !part.host.borrow().draft_stored;
        if part.header != Header::TypedFree || stores_itself {
            return Ok(());
        }
        let used = self.ret_used;
        let saved = self.save_row(&part.host);
        self.ret_used = used;
        saved?;
        if self.header_and_lines(st, &part)? != (true, 0) {
            assume(Assumption::BlankEnumNewLineEmptyValues);
        }
        Ok(())
    }

    /// First, Last, Next or Previous on a part whose host has no stored header while lines with its key are stored: the part shows
    /// none of them, so the move answers No and the part stays where it is (rule points 1 and 3). `None`: another part, or
    /// no such line, where the move finds nothing on its own path. Next on the blank new line looks for no line there either.
    pub(super) fn move_without_header(&mut self, st: &St, how: PageMethod) -> Result<Option<Value>, Signal> {
        let moves = matches!(
            how,
            PageMethod::First | PageMethod::Last | PageMethod::Next | PageMethod::Previous
        );
        if !moves || st.borrow().dirty || !Self::may_lack_line(st) {
            return Ok(None);
        }
        let Some(part) = self.key_linked_part(st)? else {
            return Ok(None);
        };
        let hides = part.without_line(st) || (part.header == Header::Absent && how != PageMethod::Next);
        if !hides || self.header_and_lines(st, &part)?.1 == 0 {
            return Ok(None);
        }
        assume(Assumption::BlankEnumNewLineEmptyValues);
        Ok(Some(Value::Boolean(false)))
    }

    /// New() on a part that has no new line: DB:ClientInsertDenied under OpenView, with or without a header, and under a taken key
    /// (rule point 2).
    pub(super) fn new_denied_by_header(&mut self, st: &St, m: PageMethod) -> Result<(), Signal> {
        let (host, idx) = Self::tree_root(st);
        if m != PageMethod::New || idx.is_none() || !(host.borrow().test_open_view() || Self::may_lack_line(st)) {
            return Ok(());
        }
        let Some(part) = self.key_linked_part(st)? else {
            return Ok(());
        };
        if part.open != HostOpen::View && !part.without_line(st) {
            return Ok(());
        }
        assume(Assumption::BlankEnumNewLineEmptyValues);
        Err(self.new_denied_error(st)?)
    }

    /// A read of a control's value, or a write of one (`given`: with an argument), on a part that stands on no line (rule
    /// point 3). `None`: another call, a part that stands on a line, or one that is no part of the shape.
    pub(super) fn control_without_line(
        &mut self,
        st: &St,
        m: PageMethod,
        given: bool,
    ) -> Result<Option<Value>, Signal> {
        let write = given && matches!(m, PageMethod::SetValue | PageMethod::Value);
        if !(write || (m == PageMethod::Value && !given)) || !Self::may_lack_line(st) {
            return Ok(None);
        }
        let Some(part) = self.key_linked_part(st)? else {
            return Ok(None);
        };
        if !part.without_line(st) {
            return Ok(None);
        }
        assume(Assumption::BlankEnumNewLineEmptyValues);
        if write {
            return Err(row_not_found());
        }
        Ok(Some(Value::Text("".into())))
    }
}
