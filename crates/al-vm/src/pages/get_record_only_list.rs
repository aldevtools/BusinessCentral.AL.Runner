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
    /// - the page type: Worksheet, List, Card or ListPlus. A Card and a ListPlus only with a start row, which they
    ///   read besides the rows of their view (`get_record_only_card.rs`).
    ///
    /// The number of rows (1 to 45), the page's extensions (none, one, two), `InsertAllowed` and LookupMode give the same reads
    /// in every cell and are not read here. From the blank row of a view left without rows a page that offers the new line stays
    /// on that line, a Worksheet and a List stand on the last row (`validate_refresh_start`, `get_record_only_from_blank_row`); a Card
    /// and a ListPlus on no row are refused (`get_record_only_validate_refresh`).
    pub(super) fn get_record_only_cell(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.get_record_only_triggers(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let object = st.borrow().object as usize;
        let page_type = matches!(
            self.engine().object_facts[object].page_type,
            Some(
                al_ir::PageType::Worksheet | al_ir::PageType::List | al_ir::PageType::Card | al_ir::PageType::ListPlus
            )
        );
        let page = page_type && {
            let s = st.borrow();
            s.modal && s.host.is_none() && s.parts.is_empty() && s.hidden_parts.is_empty() && rec.borrow().temporary
        };
        if !page || self.engine().events.any_subscriber_of(object) {
            return Ok(false);
        }
        let table = self.table(&rec)?;
        let r = rec.borrow();
        let view = Self::primary_key_view(&r) && Self::group_0_on_stored_fields(&table, &r.filters);
        drop(r);
        // A row that is gone from a view that still fills a load is in no cell.
        let on_row = st.borrow().cursor == Cursor::Row;
        if !view || (on_row && self.stored_row(&rec)?.is_none() && fills_a_load(self.view_row_count(st)? as usize)) {
            return Ok(false);
        }
        Ok(!self.get_record_only_reads_start_row(st) || self.get_record_only_card_view(st, &rec)?)
    }

    /// The cells `refresh_after_validate_filter` serves. A Card or a ListPlus only where it stands on a row when the filters
    /// change: on none, BC reads rows at the open and before the change that the runner does not (corpus pull request 2703,
    /// H1_norow_clear, H1_norow_insmatch, H1_norow_reset), so it keeps the refusal of every page that shows no row.
    pub(super) fn get_record_only_validate_refresh(&mut self, st: &St) -> Result<bool, Signal> {
        let card = self.get_record_only_reads_start_row(st);
        Ok((!card || st.borrow().cursor == Cursor::Row) && self.get_record_only_cell(st)?)
    }

    /// Every filter of `filters` stands in filter group 0 on a stored field: the filters the WR cells set.
    pub(super) fn group_0_on_stored_fields(table: &al_data::TableDef, filters: &[FieldFilter]) -> bool {
        filters.iter().all(|f| f.group == 0 && table.fields[f.field].stored)
    }

    /// The page reads the row it shows (one OnAfterGetRecord) when it holds no edit, stands on a stored row and its last
    /// OnAfterGetRecord ran for another row (`holds_read_row`); `true` when it read. The one owner of that rule. Its callers say on which page and before which call: `validate_view_read_row` (ListValidateFilterRefresh.al:832, :1003, :1037, :1381, :1397, :1413) and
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
        if self.holds_read_row(st, &rec)? {
            return Ok(false);
        }
        self.populate_current(st)?;
        Ok(true)
    }

    /// Whether the last OnAfterGetRecord of page `st` ran for the row `rec` stands on.
    fn holds_read_row(&mut self, st: &St, rec: &Rc<RefCell<RecordState>>) -> Result<bool, Signal> {
        let key = self.row_key(rec)?;
        Ok(st.borrow().agr_row.as_ref().is_some_and(|k| Self::same_key(k, &key)))
    }

    /// The late read after a GoToKey moved a list without OnAfterGetCurrRecord, before an action, at OK of a lookup page and
    /// at Close: the page reads its row, as before this module, except that the read of a row the client already holds is left
    /// out where the probe measured that (assumption `list-validate-filter-get-record-only`): on the page of
    /// `get_record_only_cell`, and at Close (`close`) on the stored list of `goto_close_list`.
    pub(super) fn read_after_goto_move(&mut self, st: &St, close: bool) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(());
        }
        if self.holds_read_row(st, &rec)? && (self.get_record_only_cell(st)? || close && self.goto_close_list(st)?) {
            assume(Assumption::ListValidateFilterGetRecordOnly);
            return Ok(());
        }
        self.populate_current(st)
    }

    /// The read of Close after a GoToKey moved a list without OnAfterGetCurrRecord. A GoToKey that read nothing (`quiet`):
    /// `read_after_goto_move`. After one that loaded rows the list of `goto_close_list` reads the row it stands on unless the
    /// load ended on it (corpus pull request 2703, "LT WR3 H5 View Tests" and "LT WR3 H5 Edit Tests": H5_45_middle
    /// `go:A19..A40 close:A23`, H5_45_far `close:A44`, against H5_45_last `go:A19..A40 A39..A45 close:`); every other list reads
    /// nothing, as before.
    ///
    /// The read after a loading GoToKey is a chain of pinned steps, so it sets no assumption (CLAUDE.md rule 3):
    /// - Close reads a row the last OnAfterGetRecord did not run for: corpus:"LT QG GoToKey Next Call"/Plain_GoToKey_ThenClose
    ///   (QgGoToKeyNextCall.al:278);
    /// - which row a loading GoToKey reads last: codeunit 68335;
    /// - the real chain: the 28 H5 cells of corpus pull request 2703.
    pub(super) fn read_at_close_after_goto(&mut self, st: &St, quiet: bool) -> Result<(), Signal> {
        if quiet {
            return self.read_after_goto_move(st, true);
        }
        if self.goto_close_list(st)? {
            self.read_unread_row(st)?;
        }
        Ok(())
    }

    /// The block a GoToKey that found its row ends with: `block`, the one it read, or, when it found the row among the rows
    /// held, the one that starts there on the list of `goto_close_list`, onto the last row of a full load with more rows after
    /// it (corpus pull request 2703, "LT WR3 H5 View Tests": H5_21_far `go:A19 A20 A21`, against H5_20_last `go:` and
    /// H5_21_middle `go:`).
    pub(super) fn goto_block_with_held_row(
        &mut self,
        st: &St,
        block: &mut Option<(bool, Vec<Value>)>,
    ) -> Result<Option<(bool, Vec<Value>)>, Signal> {
        if block.is_none() {
            let key = self.row_key(&self.page_rec(st))?;
            let at_last = {
                let s = st.borrow();
                s.window.at(&key).is_some_and(|at| s.window.loads_on_at(at))
            };
            if at_last && self.goto_close_list(st)? && self.view_row_count(st)? as usize > st.borrow().window.len() {
                assume(Assumption::ListValidateFilterGetRecordOnly);
                *block = Some((true, key));
            }
        }
        Ok(block.clone())
    }

    /// Whether page `st` is the list of the H5 cells (page "P2 AGR"), every fact by equality: a List page over a stored table
    /// that the test opened with OpenEdit or OpenView, with OnAfterGetRecord only (`get_record_only_triggers`), no part, no
    /// page extension, no subscriber, Editable and InsertAllowed left as declared by default, Rec on the unfiltered primary
    /// key ascending without marks, and no earlier test call but the open, GoToKey, Last, a value read and the Close
    /// (an action between keeps main's read: corpus:"ARPM Precompiled Tests"/PrecompiledRunPageModeView_OpensTheTargetReadOnly). After Last under OpenEdit the page reads at Close as before (H5_agr_edit_20 `close=ok::A1`;
    /// under OpenView it reads nothing, H5_agr_view_20).
    fn goto_close_list(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.get_record_only_triggers(st) {
            return Ok(false);
        }
        let object = st.borrow().object as usize;
        let rec = self.page_rec(st);
        let opened = {
            let s = st.borrow();
            let open = s.test_open_view() || s.test_open_edit() && !self.called_last_before(st);
            let calls = !s.tree_calls_unknown
                && s.tree_calls.iter().all(|c| {
                    c.part.is_none()
                        && matches!(
                            c.call,
                            TestCall::Read
                                | TestCall::Page(
                                    PageMethod::OpenEdit
                                        | PageMethod::OpenView
                                        | PageMethod::GoToKey
                                        | PageMethod::Last
                                        | PageMethod::Close
                                )
                        )
                });
            open && calls && s.parts.is_empty() && s.hidden_parts.is_empty() && !rec.borrow().temporary
        };
        let page = opened
            && self.engine().object_facts[object].page_type == Some(al_ir::PageType::List)
            && page_of(&self.engine(), st).extensions.is_empty()
            && !self.engine().events.any_subscriber_of(object)
            && !self.page_property_is(st, "Editable", "false")
            && !self.page_property_is(st, "InsertAllowed", "false");
        let r = rec.borrow();
        Ok(page && Self::primary_key_view(&r) && r.filters.is_empty())
    }

    /// The page declares OnAfterGetRecord and none of OnAfterGetCurrRecord, OnNewRecord, OnFindRecord and OnNextRecord (own or
    /// from an extension), over a source table.
    fn get_record_only_triggers(&self, st: &St) -> bool {
        let triggers = [
            "onaftergetrecord",
            "onaftergetcurrrecord",
            "onnewrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .map(|t| self.declares_or_ext_declares(st, t));
        triggers == [true, false, false, false, false] && self.has_source(st)
    }

    /// Rec's view is the primary key ascending, without marks, in filter group 0.
    fn primary_key_view(r: &RecordState) -> bool {
        r.marks.is_empty()
            && !r.marked_only
            && r.key == 0
            && r.adhoc.is_none()
            && r.ascending
            && r.field_descending == 0
            && r.filter_group == 0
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
    /// `B1 B1 B2 B3 B4 B5 B1`). A view of one row reads the same on both routes (WR_W_Lookup_OrdP2DateTwo `A3 A3`, H3_1_Open)
    /// and `read_page_again` keeps the read of its window there, unflagged, as it does on every other list.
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
