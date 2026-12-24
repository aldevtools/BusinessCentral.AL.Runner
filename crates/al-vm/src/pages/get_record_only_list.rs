//! The modal list with OnAfterGetRecord only (al-runner issue 6924): the page facts of the cell of assumption
//! `list-validate-filter-get-record-only` (`get_record_only_cell`), and the one owner of the client's late read of the shown
//! row (`read_unread_row`): the test client runs OnAfterGetRecord for the row it shows before a SetValue, before an action and
//! at Close when the page's last OnAfterGetRecord ran for another row (`PageState::agr_row`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether page `st` is the page of the WR cells of corpus pull request 2571 (WrTests.al, variants W, X, L and LX), every
    /// fact by equality with the probe:
    /// - the page: OnAfterGetRecord and none of OnAfterGetCurrRecord, OnNewRecord, OnFindRecord and OnNextRecord (own or from
    ///   an extension), no part, no subscriber; run modally over a temporary record;
    /// - Rec's view: the primary key ascending, no mark, filter group 0, every filter in filter group 0 on a stored field;
    /// - the page type: Worksheet or List, or a Card or ListPlus whose record holds no filter. A Card or ListPlus with a filter
    ///   reads the first row of the table once more before its rows, so it keeps main's answer.
    ///
    /// The number of rows (1 to 45), the page's extensions (none, one, two), `InsertAllowed` and LookupMode give the same reads
    /// in every cell and are not read here; what a page that offers the new line shows from the blank row is
    /// `get_record_only_line_stays`.
    pub(super) fn get_record_only_cell(&mut self, st: &St) -> Result<bool, Signal> {
        let triggers = [
            "onaftergetrecord",
            "onaftergetcurrrecord",
            "onnewrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .map(|t| self.declares_or_ext_declares(st, t));
        if triggers != [true, false, false, false, false] || !self.has_source(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let object = st.borrow().object as usize;
        let page_type = match self.engine().object_facts[object].page_type {
            Some(al_ir::PageType::Worksheet | al_ir::PageType::List) => true,
            Some(al_ir::PageType::Card | al_ir::PageType::ListPlus) => rec.borrow().filters.is_empty(),
            _ => false,
        };
        let page = page_type && {
            let s = st.borrow();
            s.modal && s.host.is_none() && s.parts.is_empty() && s.hidden_parts.is_empty() && rec.borrow().temporary
        };
        if !page || self.engine().events.any_subscriber_of(object) {
            return Ok(false);
        }
        let table = self.table(&rec)?;
        let view = {
            let r = rec.borrow();
            r.marks.is_empty()
                && !r.marked_only
                && r.key == 0
                && r.adhoc.is_none()
                && r.ascending
                && r.field_descending == 0
                && r.filter_group == 0
                && Self::group_0_on_stored_fields(&table, &r.filters)
        };
        Ok(view)
    }

    /// Every filter of `filters` stands in filter group 0 on a stored field: the filters the WR cells set.
    pub(super) fn group_0_on_stored_fields(table: &al_data::TableDef, filters: &[FieldFilter]) -> bool {
        filters.iter().all(|f| f.group == 0 && table.fields[f.field].stored)
    }

    /// The page reads the row it shows (one OnAfterGetRecord) when it holds no edit, stands on a stored row and its last
    /// OnAfterGetRecord ran for another row, or a Last went over the new line (`last_over_new_line`); `true` when it read. The
    /// one owner of that rule. Its callers say on which page and before which call: `validate_view_read_row` (ListValidateFilterRefresh.al:832, :1003, :1037, :1381, :1397, :1413) and
    /// `get_record_only_read_row`.
    pub(super) fn read_unread_row(&mut self, st: &St) -> Result<bool, Signal> {
        let shape = {
            let s = st.borrow();
            !s.dirty && !s.draft && s.cursor == Cursor::Row && s.open
        };
        let rec = self.page_rec(st);
        if !shape || self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        let held = st.borrow().agr_row.as_ref().is_some_and(|k| Self::same_key(k, &key));
        if held && !self.last_over_new_line(st) {
            return Ok(false);
        }
        self.populate_current(st)?;
        Ok(true)
    }

    /// Whether the test called Last on a list that shows the new line: the page opened by the test for edit, neither
    /// `Editable = false` nor `InsertAllowed = false`. Last goes over the new line there (OnAfterGetCurrRecord runs for it
    /// first), and the client then holds no row it read, also not the first one. A list opened for view and a modal list with
    /// `InsertAllowed = false` show no new line, and their Close reads nothing.
    fn last_over_new_line(&self, st: &St) -> bool {
        st.borrow().test_open_edit()
            && !self.page_property_is(st, "Editable", "false")
            && !self.page_property_is(st, "InsertAllowed", "false")
            && self.called_last_before(st)
    }

    /// `read_unread_row` on the page of `get_record_only_cell`, before the calls the WR cells measure it at: a SetValue (of a
    /// header field and of a repeater field), an action, and Close (corpus pull request 2571, WrTests.al, variant W:
    /// WR_W_Lookup_MidOrdP2 `all=A3:A3 [A3`, WR_W_Lookup_Clear run 2 `res=LookupOK:B5` after the rows walk, WR_W_Lookup_OrdP2
    /// run 1 `res=` empty, the action's log having ended on the shown row). GoToKey, Next, First and the walk over the rows read
    /// nothing there.
    pub(super) fn get_record_only_read_row(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let reads = matches!(
            call,
            Some(TestCall::Write(_) | TestCall::Other(PageMethod::Invoke) | TestCall::Page(PageMethod::Close))
        );
        if !reads || !st.borrow().open || !self.get_record_only_cell(st)? {
            return Ok(());
        }
        if self.read_unread_row(st)? {
            assume(Assumption::ListValidateFilterGetRecordOnly);
        }
        Ok(())
    }

    /// Whether an action on page `st` reads the rows as from a later row also when the page stands on the first row of its
    /// view: on the page of `get_record_only_cell` (WrTests.al, variant W: WR_W_Lookup_OrdP2 `all=` after the action
    /// `B1 B1 B2 B3 B4 B5 B1`, the one-row view of WR_W_Lookup_OrdP2DateTwo `A3 A3`). Every other list keeps the read of its
    /// window (`read_page_again`).
    pub(super) fn get_record_only_rereads(&mut self, st: &St) -> Result<bool, Signal> {
        let cell = self.get_record_only_cell(st)?;
        if cell {
            assume(Assumption::ListValidateFilterGetRecordOnly);
        }
        Ok(cell)
    }

    /// Whether the read of the window ends with its rows, without the read of the first row again: on the page of
    /// `get_record_only_cell`, when a filter of the test page reads the view again from its first row (`opening` outside the
    /// open's own read; WrTests.al, variant W: WR_W_Lookup_FsItem `fsno:I3=ok:A3:A3 B3`, WR_W_Lookup_FsDocClear
    /// `fsdoc:P2=ok:B1:B1 B2 B3 B4 B5`, against the open `O A1 .. B5 A1`).
    pub(super) fn get_record_only_filter_refill(&mut self, st: &St, opening: bool) -> Result<bool, Signal> {
        let refill = {
            let s = st.borrow();
            opening && !s.open_read && s.open
        };
        Ok(refill && self.get_record_only_rereads(st)?)
    }

    /// Whether the refresh after the header OnValidate, from the blank row of a view left without rows to a view with rows
    /// again, stands on the last row of the view and reads the rows upwards from it: on the page of `get_record_only_cell`
    /// (WrTests.al, variant W: WR_W_Lookup_OrdNoneBlank `ord:=ok:B5:[ ] B5 B4 B3 B2 B1 A5 A4 A3 A2 A1`, then
    /// `next=No:B5:`; the same in variant X). A page with both row triggers stands on the first row (`row_from_blank_row`).
    pub(super) fn get_record_only_from_blank_row(&mut self, st: &St) -> Result<bool, Signal> {
        let blank = {
            let s = st.borrow();
            s.cursor == Cursor::None && s.window.is_empty() && !s.dirty && !s.draft
        };
        Ok(blank && self.get_record_only_rereads(st)?)
    }

    /// Whether the page of `get_record_only_cell` offers the new line (no `InsertAllowed = false`): from the blank row of a view left without rows BC keeps
    /// that line when the view has rows again (value blank, Next No), which the runner does not build, so the refresh keeps
    /// main's answer there.
    pub(super) fn get_record_only_line_stays(&mut self, st: &St) -> Result<bool, Signal> {
        Ok(!self.page_property_is(st, "InsertAllowed", "false") && self.get_record_only_cell(st)?)
    }

    /// Whether the refresh after the header OnValidate leaves the next refresh its reads: on the page of
    /// `get_record_only_cell` the second header OnValidate in a row reads the view again (WrTests.al, variant W:
    /// WR_W_Lookup_OrdP2Blank `ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1`, then `ord:=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1`;
    /// the same in variant X). On every other list the note of `read_list_again_from_row_in_view` stays.
    pub(super) fn get_record_only_next_refresh_reads(&mut self, st: &St) -> Result<bool, Signal> {
        self.get_record_only_rereads(st)
    }

    /// Whether SetValue of control `idx` ends with TestRowNotFound after the control's OnValidate ran with the entry: a control
    /// in the repeater bound to a page variable, on the page of `get_record_only_cell` while it shows the blank row of a view
    /// without rows (corpus pull request 2571, the TrySelect step after two Next calls that answered No:
    /// WR_W_NoLookup_OrdNone, WR_L_Lookup_OrdNone and WR_LX_Lookup_OrdNone `sel=TestRowNotFound::v:`, then `got=,`: the
    /// OnValidate logged and stored the blank row). A control bound to a field of Rec raises before its validation:
    /// `shows_no_row`.
    pub(super) fn get_record_only_no_row(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let var_in_repeater = {
            let engine = self.engine();
            matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Var(_)) && self.in_repeater(st, idx)
        };
        let blank = {
            let s = st.borrow();
            s.cursor == Cursor::None && s.window.is_empty() && !s.dirty && !s.draft && !s.gone_blank_shows_line
        };
        if !var_in_repeater || !blank || !self.has_source(st) || self.view_row_count(st)? != 0 {
            return Ok(false);
        }
        self.get_record_only_rereads(st)
    }
}
