//! A List opened with OpenEdit on an empty view, on its untouched new-row line, whose header control sets a filter and calls
//! `CurrPage.Update` (al-runner issue 11888): the page reads the rows of the new view as when it opens, then shows its new-row
//! line once. After `CurrPage.SaveRecord` or `CurrPage.Update(true)` it leaves the line and stays on the first row. An action
//! on that line reads the blank Rec before its trigger, and after it the first row, the rows as when the page opens and the
//! line once.
//!
//! Pinned by the QV_Edit_* tests of codeunit 78862 (pages/list-order/AiListOrderTests.al:1885-2180, pages in
//! QvUpdateEmptyValidate.al:27-416). Assumption `list-header-filter-new-line` (corpus pull requests 2830 and 2850)
//! holds the new view without rows, a further SetValue of the control on that line (the same filter too), a SetValue without
//! a refresh there (`plain_set_value`), the action, the reads of
//! First on a page with OnAfterGetRecord and OnAfterGetCurrRecord, `Close` on that line and the read `Close` makes after
//! First. On a line below rows the id is taken where code or an answer can see the line: `code_reads_row` for a header
//! SetValue and for `Close`, else owed to the next call that sees it (`FilterLine::owes_id`). A step on the line without a
//! rule, a value typed there above all, starts on the row the page stood on before these rules and takes no id
//! (`leave_filter_line`); it refuses on a page that refused the first filter before these rules
//! (`FilterLine::main_refuses`). A row trigger of a page extension
//! or a subscriber counts as the page's own (`runs_row_trigger`) and takes the assumption id. Entry points:
//! `filter_refresh_from_new_line` (by `refresh_after_validate_filter`),
//! `filter_line_call_begins`, `filter_line_call_ends` (by `dirty_step.rs`), `filter_line_before_save` (by `save_record_now`),
//! `filter_line_before_action`,
//! `filter_line_after_action` (by `actions.rs`), `first_off_filter_line` (by `page_move_inner`), `end_filter_line` (by
//! `land_on_new_line_staged`), `filter_line_row_read_at_test_close` (by `close_with`). Last, Previous, `New()` and the
//! moves between held rows are in `moves.rs`; the moves after `CurrPage.SaveRecord` alone stored the line of an action
//! are in `client_list.rs`. The first filter on the row the page opened on is in `opened_row.rs`.

use super::empty_after_action::SettledRow;
use super::pinned_shape::TestCall;
use super::refresh_new_line::MoreCalls;
use super::*;
use crate::pages::state::{CurrPageSave, ValidateStart};
use crate::state::WriteLogMark;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_builtins::value::{OwnRead, RecordState, RolledRead, VersionEntry};

mod action;
mod assigned;
mod client_list;
mod left_rows;
mod long_view;
mod long_view_steps;
mod moves;
mod opened_fill;
mod opened_row;
mod read_rule;

use client_list::ClientList;
use left_rows::StoredAt;
use long_view::EndsAbove;

type Key = Vec<Value>;

/// The client of the page after a header control's filter that `filter_refresh_from_new_line` served
/// (`PageState::filter_line`). `None` as a `Key` is the new-row line. The rows the client holds, with the values it
/// showed for them, are `PageState::window`.
#[derive(Clone, Debug)]
pub struct FilterLine {
    /// The first header filter came on the row the page opened on, not on a new-row line (`opened_row.rs`).
    opened: bool,
    /// Such a page came back to a row from the new-row line: its later fills are those of any long view.
    back_from_line: bool,
    /// The filters of the view it opened with then.
    opening_filters: Vec<FieldFilter>,
    /// `Refresh::held` and `Refresh::above_before` of the last fill of `opened_fill.rs`.
    held_end: bool,
    above_before: Option<usize>,
    /// The row the page stands on.
    cursor: Option<Key>,
    /// The row the server read last.
    server: Option<Key>,
    /// The row the last fill began with.
    bookmark: Option<Key>,
    /// The last fill left a load above the top row held (`client_load_above`).
    load_above: bool,
    /// `CurrPage.SaveRecord` stored the line and the page has not read its list since: the list it moves in.
    list: Option<ClientList>,
    /// The last refresh left the page on a row, and no move went since but Next, or Previous after it (`long_view.rs`).
    long_view: bool,
    /// Next went since a header filter on the line left the page on that row; later refreshes keep it (`long_view.rs`).
    moved_next: bool,
    /// A later fill than the header filter's first one replaced the rows the page holds: a delete then has no rule.
    refilled: bool,
    /// An action raised an error and the page has not read itself again since; watches its table.
    after_error: Option<Rc<crate::table_watch::TableWatch>>,
    /// An action with RunObject ran a page. Only reads, Close and an action have a cell after it; the action clears this.
    ran_object: bool,
    /// The page after the last action that stored the line (`left_rows.rs`).
    stored_at: Option<StoredAt>,
    /// Where the page stood before these rules.
    stood: Stood,
    /// The page refused the first filter with rows before these rules (`UPDATE_ON_NO_ROW`), so a step without a rule
    /// refuses too.
    main_refuses: bool,
    /// Every filter since the open only changed values, on a page that opened on its first row: `filter_fill` then has an
    /// answer for every view (corpus PR 3099).
    value_changes: bool,
    /// A SetValue or an action began and no rule served it yet.
    running: bool,
    /// The page stands on the line where it stood on a row before these rules (`below_rows`), and nothing saw that yet: after
    /// a SetValue without a refresh (`plain_set_value`), or a refresh of `id_or_owed`. The next call that sees the line takes
    /// the id; a step without a rule leaves the line and takes none, except on a line of `New()` (`typed_value_sees_start` for a typed value).
    owes_id: bool,
    /// The write log when the last call ended.
    writes: WriteLogMark,
    /// Rec and its filters when the trigger of an action, or a SetValue on the line, began.
    at_call: Option<CallStart>,
}

/// Where a page stood before these rules while it shows the new-row line now.
#[derive(Clone, Debug)]
enum Stood {
    /// On its new-row line too: no view had a row yet.
    Line,
    /// On its new-row line too, which `New()` started (`filter_line_new`) from this row; `None`: from the line.
    Started(Option<Key>),
    /// On this row: in the first view with rows the row nearest the blank Rec (`nearest_row`, the last one of a descending
    /// view), then the row it settled on after an action (`settled_row`).
    Row(Rc<RowStand>),
    /// Nowhere: a later filter took that row out of the view, which a page with both read triggers refused
    /// (`settle_list_off_its_row`).
    Refused,
}

/// Rec, xRec and the page as they stand on a row the page read: `Session::stand_on` takes them, `Session::put_back` brings
/// them back. The key of the row above a new line (`PageState::lower_key`) is not here: every new line sets it anew.
#[derive(Debug)]
struct RowStand {
    /// A record that read the row, with the values the page showed for it.
    rec: Rec,
    xrec: Vec<Value>,
    agcr_xrec: Option<Vec<Value>>,
    agcr_after_new: bool,
}

impl RowStand {
    /// `to` holds the row as its read left it: the buffer and every fact a read sets. The rest is `to`'s own and stays: its
    /// view (filters, key, `Mark`s), its load list, its table globals. A clone of a record state drops `is_dirty_base`,
    /// `own_read` and `rolled_read` and marks `version_entry` as a clone's, so they are copied one by one.
    fn give_row(&self, to: &mut RecordState) {
        let row = self.rec.borrow();
        to.take_buffer(&row, al_builtins::marks::Transfer::PageRun);
        to.position = row.position.clone();
        to.load.buffer = row.load.buffer.clone();
        to.load.partial = row.load.partial;
        to.row_origin = row.row_origin;
        to.row_source = row.row_source;
        to.failed_insert_id = row.failed_insert_id;
        to.is_dirty_base = row.is_dirty_base.copy();
        to.version_entry = VersionEntry(row.version_entry.0.clone());
        to.own_read = OwnRead(row.own_read.0.clone());
        to.rolled_read = RolledRead(row.rolled_read.0.clone());
    }
}

impl FilterLine {
    /// The state before the first refresh, on the line of a view without rows.
    fn on_empty_view(writes: WriteLogMark) -> Self {
        Self {
            opened: false,
            opening_filters: Vec::new(),
            held_end: false,
            above_before: None,
            cursor: None,
            server: None,
            bookmark: None,
            load_above: false,
            list: None,
            long_view: false,
            moved_next: false,
            refilled: false,
            back_from_line: false,
            after_error: None,
            ran_object: false,
            stored_at: None,
            stood: Stood::Line,
            main_refuses: false,
            value_changes: false,
            running: false,
            owes_id: false,
            writes,
            at_call: None,
        }
    }

    /// Before these rules the page did not stand on the line here: it stood on a row, or it had refused.
    fn below_rows(&self) -> bool {
        matches!(self.stood, Stood::Row(_) | Stood::Refused)
    }

    /// The page went from the line to a row.
    pub(super) fn on_row(&self) -> bool {
        self.cursor.is_some()
    }

    /// Before these rules the page refused an earlier step.
    fn main_refused(&self) -> bool {
        self.main_refuses || matches!(self.stood, Stood::Refused)
    }

    /// Whether the server stands on the row, or the line, the page stands on.
    fn server_on_cursor(&self) -> bool {
        match (&self.server, &self.cursor) {
            (Some(s), Some(c)) => Session::same_key(s, c),
            (s, c) => s.is_none() && c.is_none(),
        }
    }
}

/// The rows of a view around the row a fill begins with, as far as its loads reach.
struct ClientView {
    rows: Vec<Vec<Value>>,
    /// Their primary keys.
    keys: Vec<Key>,
    /// Those the client read, with the values it holds for them.
    held: Vec<Option<WindowRow>>,
    /// The row the fill begins with.
    at: usize,
    /// `rows` begins with the first row of the view.
    from_start: bool,
    /// The fill ends with the rows above its row (`loads_end_above`).
    ends: Option<EndsAbove>,
}

/// Rec's fields and filters when a call began, and what page code asked of `CurrPage` in it since, in order.
#[derive(Clone, Debug)]
struct CallStart {
    fields: Vec<Value>,
    filters: Vec<FieldFilter>,
    saves: Vec<CurrPageSave>,
    /// The row a save of an action stored from the line (`assigned.rs`).
    stored: Option<Vec<Value>>,
    /// What an action on a row of a long view does to the page's table (`long_view.rs`).
    watch: Option<Rc<crate::table_watch::TableWatch>>,
    /// That row was the first of the view.
    first: bool,
    /// The key and MarkedOnly of the view.
    view: (usize, bool),
}

/// Where an action on the line left the page (`Session::filter_line_after_action`).
pub(super) enum AfterFilterLine {
    /// A rule served the refresh: the action is done.
    Served,
    /// On the line, as after any action on a new-row line.
    OnLine,
    /// On the row it stood on before these rules: the action goes on as one that began on that row
    /// (`Session::filter_line_row_start`).
    OnRow,
}

/// A filter on one value: a single value, or a range with two equal ends.
fn one_value(expr: &FilterExpr) -> bool {
    match expr {
        FilterExpr::Eq(_) => true,
        FilterExpr::Range(Some(a), Some(b)) => Session::same_values(std::slice::from_ref(a), std::slice::from_ref(b)),
        _ => false,
    }
}

/// The keys of the rows the page holds, in their order.
pub(super) fn held_keys(st: &St) -> Vec<Key> {
    st.borrow().window.iter().map(|w| w.key.clone()).collect()
}

impl CallStart {
    fn of(rec: &crate::records::Rec) -> Self {
        let r = rec.borrow();
        Self {
            fields: r.fields.to_vec(),
            filters: r.filters.to_vec(),
            saves: Vec::new(),
            stored: None,
            watch: None,
            first: false,
            view: (r.key, r.marked_only),
        }
    }
}

/// `CurrPage.Update` on a page that shows no stored row, and every step `filter_new_line.rs` does not serve from there.
pub(super) const UPDATE_ON_NO_ROW: &str = "CurrPage.Update on a page that shows no row (empty view or new line) while its view has rows (which row it shows then is not pinned)";

/// The methods of `CurrPage` that hand its row to the code.
const ROW_OF_PAGE: [al_builtins::builtin_id::BuiltinId; 2] = [
    al_builtins::builtin_id::BuiltinId::must("Page.GetRecord#1"),
    al_builtins::builtin_id::BuiltinId::must("Page.SetSelectionFilter#1"),
];

/// The triggers of a row and of the new-row line.
const ROW_TRIGGERS: [&str; 3] = ["onaftergetcurrrecord", "onaftergetrecord", "onnewrecord"];

/// A step without a rule on a page that no longer stands on the line, or whose action ran there, the state already taken off
/// the page: refused on a page of `FilterLine::main_refuses`, else it goes on from where the page stands.
fn no_rule(line: &FilterLine) -> Result<(), Signal> {
    if line.main_refuses {
        return unsupported(UPDATE_ON_NO_ROW);
    }
    Ok(())
}

impl Session {
    /// A call of the test on the page of `FilterLine`. Value reads go through, and on the line so do `Visible()`, `Enabled()`
    /// and `Editable()` of a control or an action, which run no trigger and move nothing (corpus pull request 2865,
    /// codeunit 83939 "HFP Tests"). The calls with a rule:
    /// - Close, wherever the page stands (Close on the line runs no trigger, corpus pull request 2850,
    ///   RecNew_ThreeRows_Close);
    /// - OK, which closes the page the same way (BC 28.5, some of these cells are in corpus pull request 2937: the `_OK` cells);
    /// - on the line: Next, First, and a SetValue or an action, which `filter_line_call_ends` takes as without a rule when
    ///   nothing served it; on the line `New()` started no SetValue;
    /// - on a row of such a page: Next, First and Previous (QV_Edit_G2_RecNew_Save_Four, _UpdateTrue_Four, and corpus pull
    ///   request 2914, the F, L, A, N, M and E cells);
    /// - Last, wherever `filter_line_move_rule` has one, Previous on the line where it has one, and `New()` on a line below
    ///   rows, and on a row of a page of `FilterLine::main_refuses` (`filter_line_new`);
    /// - on the row where a refresh left the page in a view of 40 rows or more, before any move: `Visible()`, `Enabled()`,
    ///   `Editable()` and an action (`long_view.rs`).
    ///
    /// Every other call has no rule (`leave_filter_line`), a SetValue of a field's control among them: the value goes into the
    /// row the page stood on before these rules. So has a move or a Close after a write to the page's table on a page of
    /// `FilterLine::main_refuses`.
    pub(super) fn filter_line_call_begins(
        &mut self,
        st: &St,
        call: Option<TestCall>,
        control: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        use PageMethod::{Close, Editable, Enabled, First, Invoke, Last, New, Next, OK, Previous, Visible};
        if call.is_none() && Self::closed_after_store(st) {
            return Ok(());
        }
        if !st.borrow().open {
            st.borrow_mut().filter_line = None;
        }
        let Some(mut line) = st.borrow().filter_line.clone() else {
            return Ok(());
        };
        let call = match (call, control) {
            (None, _) => return Ok(()),
            (Some(TestCall::Other(Invoke)), Some(ControlTarget::BuiltIn(name))) if name.eq_ignore_ascii_case("ok") => {
                TestCall::Page(Close)
            }
            (Some(call), _) => call,
        };
        if line.running {
            return self.leave_filter_line(st);
        }
        // `P.OK()` only gives the handle whose `Invoke()` closes the page.
        if call == TestCall::Page(OK) {
            return Ok(());
        }
        let on_line = line.cursor.is_none();
        let types_field = matches!(call, TestCall::Write(i)
            if matches!(page_of(&self.engine(), st).controls[i].binding, ir::Binding::Field(_)));
        let on_control = matches!(control, Some(ControlTarget::Control(_)));
        let property_read = on_control && matches!(call, TestCall::Other(Editable | Enabled | Visible));
        let invokes = on_control && call == TestCall::Other(Invoke);
        let closes = call == TestCall::Page(Close);
        let sets_var = on_control && matches!(call, TestCall::Write(_)) && !types_field;
        if line.opened_row_left() && !line.answered_off_row(call, invokes || sets_var, property_read) {
            return self.leave_filter_line(st);
        }
        let after_error_unruled =
            line.after_error.is_some() && !self.call_after_error_ruled(&line, property_read || invokes || closes);
        let after_object_unruled = line.ran_object && !property_read && !invokes && !closes;
        if (after_error_unruled || after_object_unruled) && !Self::call_reads_row(call) {
            return self.leave_filter_line(st);
        }
        // Without the error rule this call had no line to work with.
        if line.after_error.is_some() {
            assume(Assumption::ListFilterRefreshLongViewCalls);
        }
        if property_read && self.on_long_view(st, &line)? {
            assume(Assumption::ListFilterRefreshLongViewCalls);
            return Ok(());
        }
        let property_read = property_read && on_line;
        if Self::call_reads_row(call) || property_read {
            // A line below rows: before these rules the page stood on a row there, or refused.
            if line.owes_id || (property_read && line.below_rows()) {
                assume(Assumption::ListHeaderFilterNewLine);
            }
            return Ok(());
        }
        let list_move = line.list.is_some() && matches!(call, TestCall::Page(First | Last | Next | Previous));
        if call != TestCall::Page(Close) && !list_move && self.held_row_left(st, &line)? {
            return self.step_after_store(st, &line, call);
        }
        let own_list = line.list.is_some() && line.stored_own_key();
        let change = matches!(call, TestCall::Write(_) | TestCall::Other(Invoke));
        if change && line.moved_next && !self.long_view_goes_to_moved_row(st, &mut line)? {
            return self.leave_filter_line(st);
        }
        let ruled = match call {
            TestCall::Page(Close) => true,
            TestCall::Page(New) if on_line => matches!(line.stood, Stood::Row(_)),
            // On a row other pages start the new row from there without these rules.
            TestCall::Page(New) => line.main_refuses,
            TestCall::Page(how @ (First | Last | Next | Previous)) if line.list.is_some() => {
                if !Self::list_serves(st, &line, how) {
                    return unsupported(UPDATE_ON_NO_ROW);
                }
                !self.list_leaves(st, &line, how)?
            }
            TestCall::Page(how) if how == Last || (how == Previous && on_line) => {
                self.filter_line_move_rule(st, &line, how)?.is_some()
            }
            // On a row: the pinned page declares its triggers itself (QvUpdateEmptyValidate.al:27-416).
            TestCall::Page(Next | First | Previous) => {
                on_line
                    || !line.main_refuses
                    || ROW_TRIGGERS.map(|t| self.declares(st, t)) == ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t))
            }
            TestCall::Write(_) if matches!(line.stood, Stood::Started(_)) => false,
            _ if change && !on_line => on_control && !types_field && self.long_view_call_ruled(st, &line, invokes)?,
            _ => on_line && change && !types_field && !own_list && on_control,
        };
        // The id New() owes: every step takes it, one that leaves the line as well, and a typed value where code can see it.
        let unseen_value = match call {
            TestCall::Write(i) if types_field => !self.typed_value_sees_start(st, i)?,
            _ => false,
        };
        if on_line && matches!(line.stood, Stood::Started(_)) && line.owes_id && !unseen_value {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        // The list of `client_list.rs` stays as it is after any write.
        let written = line.main_refuses
            && !change
            && line.list.is_none()
            && self.other_table_writes_since(line.writes, table).is_none();
        // On the line of a list a step without a rule has no row to go back to. `New()` right after the action is measured from
        // the line and from the stored row (the x_ cells with a New), not on a page of `main_refuses`.
        let new_refused = line.main_refuses && call == TestCall::Page(New);
        if line.list.is_some() && (new_refused || !ruled && (on_line || own_list)) {
            return self.step_after_store(st, &line, call);
        }
        if !ruled || written {
            return self.leave_filter_line(st);
        }
        // Where the step's answer differs from the one on the row: code of the SetValue or of the close that reads the row
        // (Close runs no row trigger on either), a step after one the page refused, a move off the line.
        let differs = on_line
            && line.below_rows()
            && match call {
                TestCall::Write(i) => self.validate_reads_row(st, i),
                TestCall::Page(Close) => line.main_refused() || self.close_reads_row(st),
                // Next answers from the line, where the page stood on a row before these rules.
                TestCall::Page(Next) => true,
                // `filter_line_move` takes it, where the row of the move can be seen to differ.
                TestCall::Page(Last) => false,
                _ => line.owes_id && !change,
            };
        if differs {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        if !on_line && change {
            assume(Assumption::ListFilterRefreshLongViewCalls);
            if matches!(call, TestCall::Write(_)) {
                self.long_view_server_to_row(st)?;
            }
        }
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.long_view_at_call(call);
            line.ran_object &= !invokes;
            line.running = change;
            line.at_call = matches!(call, TestCall::Write(_)).then(|| CallStart::of(&rec));
        }
        Ok(())
    }

    /// Page code called `CurrPage.SaveRecord` or `CurrPage.Update` in the running call (`CallStart::saves`).
    pub(super) fn note_filter_line_save(st: &St, save: CurrPageSave) {
        if let Some(call) = st.borrow_mut().filter_line.as_mut().and_then(|l| l.at_call.as_mut()) {
            call.saves.push(save);
        }
    }

    /// That call ended without an error.
    pub(super) fn filter_line_call_ends(&mut self, st: &St) -> Result<(), Signal> {
        let running = st.borrow().filter_line.as_ref().is_some_and(|l| l.running);
        if running && !self.plain_set_value(st)? {
            return self.leave_filter_line(st);
        }
        let line = st.borrow().filter_line.clone();
        let long_view = line.map_or(Ok(false), |l| self.on_long_view(st, &l))?;
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.long_view = long_view;
            line.owes_id |= running && line.below_rows();
            line.running = false;
            line.at_call = None;
            line.writes = self.tx.write_log_mark();
        }
        Ok(())
    }

    /// Whether the call was a SetValue of a header control that asked for no refresh and changed neither Rec, its filters nor
    /// the page's table: the page stands on the line as before it (`list-header-filter-new-line`, the `Plain` cells). Below
    /// rows the page stood on a row there before these rules, so the line then owes the id (`FilterLine::owes_id`).
    fn plain_set_value(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(line) = st.borrow().filter_line.clone() else {
            return Ok(false);
        };
        let Some(start) = &line.at_call else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        // A SetValue whose code changes only a FlowField or a FlowFilter field of Rec has no cell.
        Ok(self.line_as_before_call(st, start)?
            && Self::same_values(&start.fields, &rec.borrow().fields)
            && start.saves.is_empty()
            && !st.borrow().refresh.asked()
            && self.other_table_writes_since(line.writes, table).is_some())
    }

    /// Whether the page stands untouched on the new-row line, with the stored fields of Rec and its filters as when the call
    /// began. An action that calculates or assigns FlowFields and FlowFilter fields alone did nothing to the line (BC 28.5,
    /// corpus-pr2937:"NLF FlowField Tests").
    fn line_as_before_call(&self, st: &St, start: &CallStart) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        Ok(Self::on_untyped_new_line(st)
            && crate::records::same_filters(&start.filters, &r.filters)
            && self.same_stored_fields(&rec, &r.fields, &start.fields)?)
    }

    /// `CurrPage.SaveRecord` or `CurrPage.Update(true)` in the OnValidate of a SetValue on the line, before the save. Below rows
    /// they have a rule only on a page of `FilterLine::main_refuses` (`client_after_save`).
    pub(super) fn filter_line_before_save(&mut self, st: &St) -> Result<(), Signal> {
        let leaves = {
            let s = st.borrow();
            s.control_onvalidate.is_some()
                && s.filter_line
                    .as_ref()
                    .is_some_and(|l| l.running && !l.opened && !l.main_refuses && l.below_rows())
        };
        if leaves { self.leave_filter_line(st) } else { Ok(()) }
    }

    /// A step that no rule serves: the state comes off the page. A page of `FilterLine::main_refuses` refuses. Every other page
    /// leaves the line for the row it stood on before these rules (`FilterLine::stood`), and the step starts there. When
    /// the step is a SetValue whose code already ran, Rec keeps what that code did to it: the stored row it moved Rec
    /// onto, else the fields it changed. A page that already left the line, or whose view has no row, stays where it is, and so
    /// does one that stored the line with its own key (`step_after_store`).
    fn leave_filter_line(&mut self, st: &St) -> Result<(), Signal> {
        let Some(line) = st.borrow_mut().filter_line.take() else {
            return Ok(());
        };
        no_rule(&line)?;
        if line.stored_own_key() {
            return Ok(());
        }
        let row = match line.stood {
            _ if line.cursor.is_some() => return Ok(()),
            Stood::Line => return Ok(()),
            Stood::Started(_) => {
                st.borrow_mut().placeholder_line = false;
                return Ok(());
            }
            Stood::Refused => return unsupported(UPDATE_ON_NO_ROW),
            Stood::Row(row) => row,
        };
        self.put_back(st, &row, line.at_call)
    }

    /// The page as it stood on `row`, before it went to the line. Rec keeps the view that page code gave it on the line, and
    /// what the code of the call that began at `call` did to its fields.
    fn put_back(&mut self, st: &St, row: &RowStand, call: Option<CallStart>) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let now = rec.borrow().fields.to_vec();
        let moved = match &call {
            Some(start) => {
                let table = self.table(&rec)?;
                !Self::same_key(&table.primary_key(&start.fields), &table.primary_key(&now))
                    && self.stored_row(&rec)?.is_some()
            }
            None => false,
        };
        if !moved {
            let mut r = rec.borrow_mut();
            // Code on the line that set a filter made Rec forget the row it read, as it does on the row.
            let forgot = r.position.is_none();
            row.give_row(&mut r);
            if forgot {
                r.position = None;
            }
            let start = call.map_or_else(|| now.clone(), |c| c.fields);
            for (at, (was, value)) in start.iter().zip(now).enumerate() {
                if !crate::hostvalues::same_value(was, &value) {
                    r.before_field_write();
                    r.fields[at] = value;
                }
            }
        }
        self.set_xrec_fields(st, row.xrec.clone());
        self.xrec_measured(st);
        let mut s = st.borrow_mut();
        s.agcr_xrec = row.agcr_xrec.clone();
        s.agcr_after_new = row.agcr_after_new;
        s.cursor = Cursor::Row;
        s.draft = false;
        s.placeholder_line = false;
        Ok(())
    }

    /// The row with key `key` of the rows the page holds, as the page stood on it before these rules: a record reads it as the refresh of
    /// such a page does (`reread_view_from_row`), and the values are the ones the page shows. `current`: the page stands on
    /// that row now, so what OnAfterGetCurrRecord did to Rec counts too.
    fn stand_on(&mut self, st: &St, key: &Key, current: bool) -> Result<Option<RowStand>, Signal> {
        let page = self.page_rec(st);
        let shown = match self.shown_of(st, key) {
            Some(shown) => shown,
            None => match self.row_in_view(&page, key)? {
                Some(row) => row.borrow().fields.to_vec(),
                None => return Ok(None),
            },
        };
        let shown = if current { page.borrow().fields.to_vec() } else { shown };
        let rec = Rc::new(RefCell::new(page.borrow().working_copy()));
        rec.borrow_mut().fields = shown.clone().into();
        let mut key = self.row_key(&rec)?;
        self.ret_used = true;
        self.record_op(al_builtins::record_op::RecordOp::Get, &rec, &mut key)?;
        {
            let mut r = rec.borrow_mut();
            if !Self::same_values(&r.fields, &shown) {
                r.before_field_write();
                r.fields = shown.clone().into();
            }
        }
        let s = st.borrow();
        let agcr_xrec = s
            .agcr_xrec
            .as_ref()
            .map(|x| if current { x.clone() } else { shown.clone() });
        let agcr_after_new = s.agcr_after_new;
        drop(s);
        let xrec = if current { self.page_xrec_fields(st) } else { shown };
        Ok(Some(RowStand {
            rec,
            xrec,
            agcr_xrec,
            agcr_after_new,
        }))
    }

    /// The page lands on a new-row line on another way than `client_line`, which takes the state off the page first.
    pub(super) fn end_filter_line(&self, st: &St) -> Result<(), Signal> {
        match st.borrow_mut().filter_line.take() {
            Some(line) => no_rule(&line),
            None => Ok(()),
        }
    }

    /// The refresh of the measured pages; `false` for every other page, state or call, which keeps its refresh.
    /// - the page: a List with DelayedInsert, without AutoSplitKey (corpus:"LT Y50 NL Tests", with AutoSplitKey, leaves the
    ///   line), over a database table, opened by the test with OpenEdit, no part, no OnFindRecord or OnNextRecord;
    /// - the row triggers it declares (OnAfterGetCurrRecord, OnAfterGetRecord, OnNewRecord): any set;
    /// - the test's calls since the open: value reads and the running SetValue of a page variable's control, each after no or
    ///   one DeleteAll of another table (`Log.Clear()` before the SetValue and on the line after it, AiListOrderTests.al:1898,
    ///   :1902); on the line of an earlier such refresh the calls `filter_line_call_begins` lets through;
    /// - that OnValidate changed the values of the filters and not their fields or groups, each a single value on a field
    ///   outside the primary key, moved Rec by no record call, assigned no field of Rec and wrote nothing to the store but
    ///   Inserts into other tables;
    /// - its calls: `Update(false)` alone; or, on the pinned page (OnAfterGetRecord and OnNewRecord), SaveRecord then
    ///   `Update(false)`, or `Update(true)` alone, to a view with rows.
    ///
    /// - on the line of an earlier such refresh, also an OnValidate that leaves the filters as they were; and, when that refresh
    ///   filled rows, one that removes all filters.
    ///
    /// On the line of an earlier such refresh, a refresh these rules do not serve is a step without a rule
    /// (`leave_filter_line`).
    pub(super) fn filter_refresh_from_new_line(
        &mut self,
        st: &St,
        start: &ValidateStart,
        without_curr: bool,
    ) -> Result<bool, Signal> {
        if self.opened_row_refresh(st, start, without_curr)? || self.filter_line_refresh(st, start, without_curr)? {
            return Ok(true);
        }
        self.leave_filter_line(st)?;
        Ok(false)
    }

    fn filter_line_refresh(&mut self, st: &St, start: &ValidateStart, without_curr: bool) -> Result<bool, Signal> {
        use CurrPageSave::{SaveRecord, Update};
        let on_row = Self::on_long_view_call(st);
        let on_line = {
            let s = st.borrow();
            s.open
                && s.test_open_edit()
                && (on_row || (s.cursor == Cursor::NewLine && s.placeholder_line && s.new_line))
                && !s.dirty
                && (s.window.is_empty() || s.filter_line.is_some())
                && s.parts.is_empty()
                && s.hidden_parts.is_empty()
        };
        let Some(ran) = start.ran.as_ref().filter(|_| on_line && !without_curr) else {
            return Ok(false);
        };
        let object = st.borrow().object as usize;
        let page_ok = self.engine().object_facts[object].page_type == Some(al_ir::PageType::List)
            && self.has_source(st)
            && self.page_property_true(st, "DelayedInsert")
            && !self.page_property_true(st, "AutoSplitKey");
        // The page's own triggers decide what it did before these rules; what runs decides the steps.
        let own = ROW_TRIGGERS.map(|t| self.declares(st, t));
        let [curr, get, new] = ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t));
        let [find, next] = ["onfindrecord", "onnextrecord"].map(|t| self.declares(st, t));
        let stays = match (ran.saves.as_slice(), (curr, get, new)) {
            ([Update(false)], _) => true,
            ([SaveRecord, Update(false)] | [Update(true)], (false, true, true)) => false,
            _ => return Ok(false),
        };
        // On the line of an earlier such refresh, or the row it left the page on, the state is the history of the calls.
        let again = on_row || self.on_filter_line(st);
        if !page_ok
            || find
            || next
            || !(again || self.var_control_written_after(st, false, MoreCalls::OtherTableDeleted))
        {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let now = rec.borrow().filters.to_vec();
        let table = self.table(&rec)?;
        let key = &table.keys[0];
        // The log Inserts of the cells' OnValidate (`Log.Add`, pages/list-order/AiFixtures.al:41).
        let only_logged = self
            .other_table_writes_since(ran.record_writes, table.object)
            .is_some_and(|w| self.only_single_inserts(w, ran.changes));
        // A filter the OnValidate left as it was may have any form (BC 28.5, some of these cells are in corpus pull request 2937:
        // the b_VN, b_VB, b_ON and b_OB cells: a SourceTableView filter, and one of OnOpenPage next to it, change nothing).
        let same_filter_before = |f: &FieldFilter| crate::records::has_filter(&start.filters, f);
        // From the row of a long view also a range with both ends, to a view that has rows.
        let measured = |f: &FieldFilter| one_value(&f.expr) || same_filter_before(f);
        let bounded = |f: &FieldFilter| matches!(f.expr, FilterExpr::Range(Some(_), Some(_)));
        // The Clear cells of `list-header-filter-new-line`.
        let filled = st.borrow().filter_line.as_ref().is_some_and(|l| l.bookmark.is_some());
        // From the row of a long view, to a view with rows, the filter may also go to another field of its group (corpus PR 3080,
        // the second filters).
        let same_places = |any_field: bool| {
            (!now.is_empty() || (again && filled))
                && (now.is_empty() || now.len() == start.filters.len())
                && now.iter().all(|a| {
                    let mut before = start.filters.iter();
                    before.any(|b| a.group == b.group && (any_field || a.field == b.field))
                })
        };
        if rec.borrow().temporary
            || ran.positioned.is_some()
            || !same_places(on_row)
            || !only_logged
            || !Self::same_values(&start.fields, &rec.borrow().fields)
            || !now
                .iter()
                .all(|f| !key.contains(&f.field) && (measured(f) || (on_row && bounded(f))))
            || (!again && crate::records::same_filters(&start.filters, &now))
        {
            return Ok(false);
        }
        let rows = self.view_row_count(st)?;
        // Not measured: a view without rows after SaveRecord or `Update(true)`, and one with rows from the row of a long view.
        // The page keeps its refresh.
        if rows > 0 && on_row && stays {
            let served = self.long_view_filtered_again(st, &start.filters);
            return self.torn_down_on_error(st, served);
        }
        let measured_view = same_places(false) && now.iter().all(measured);
        if (rows == 0 && !stays) || (rows > 0 && on_row) || !measured_view {
            return Ok(false);
        }
        let earlier = st.borrow_mut().filter_line.take();
        let held = !st.borrow().window.is_empty();
        let mut line = earlier
            .clone()
            .unwrap_or_else(|| FilterLine::on_empty_view(self.tx.write_log_mark()));
        line.refilled |= earlier.is_some();
        let served = if stays {
            self.client_refresh(st, &mut line, false)
        } else {
            self.client_after_save(st, &mut line)
        };
        if !self.torn_down_on_error(st, served)? {
            st.borrow_mut().filter_line = earlier;
            return Ok(false);
        }
        // Codeunit 78862 pins the first filter with rows on its four trigger sets, in the primary key, ascending. A view
        // without rows on a line that held none reads as it did before this refresh on a page without row triggers, with
        // OnAfterGetRecord alone, with both read triggers or with all three (the `_NoRow*` tests of
        // tests/neighbors/list-new-line-refresh give the same text on both binaries), so it takes no id there either.
        // On its pages only the page's own bodies run: a body of a page extension or a subscriber takes the id, also next to
        // a trigger the page declares itself.
        let own_set = own == [curr, get, new] && !self.others_run_row_triggers(st);
        let pinned_set = own_set
            && matches!(
                (curr, get, new),
                (true, false, false) | (false, true, false) | (false, true, true) | (true, true, true)
            )
            // The xRec a row trigger reads there has no pin.
            && !self.row_triggers_read_xrec(st);
        let unchanged = own_set
            && rows == 0
            && matches!(
                (curr, get, new),
                (false, false, false) | (false, true, false) | (true, true, false) | (true, true, true)
            )
            && !held;
        let pinned_view = {
            let r = rec.borrow();
            // The rows of codeunit 78862's views; no page there has a SourceTableView, or marks.
            r.key == 0
                && r.ascending
                && r.field_descending == 0
                && matches!(rows, 1 | 2 | 4)
                && !r.marked_only
                && now.iter().all(|f| one_value(&f.expr))
                && !self.engine().object_facts[object].has_source_table_view
        };
        line.long_view &= rows > 0;
        line.main_refuses |= rows > 0 && !(own[0] && own[1]);
        if !(unchanged || (rows > 0 && !again && pinned_set && pinned_view)) {
            self.id_or_owed(st, &mut line);
        }
        line.running = false;
        st.borrow_mut().filter_line = Some(line);
        Ok(true)
    }

    /// Whether row trigger `name` (lower case) runs code on the page: its own trigger, a page extension's, or a subscriber
    /// of its event (`list-header-filter-new-line`: the RecNewExtCurr, CurrExtGet, BareExtGet, RecNewExtTwo and RecNewSubCurr
    /// cells show the steps of the page that declares that trigger itself).
    fn runs_row_trigger(&self, st: &St, name: &str) -> bool {
        let object = st.borrow().object as usize;
        self.declares_or_ext_declares(st, name) || self.engine().events.is_subscribed(object, &format!("{name}event"))
    }

    /// Whether a page extension has a body for a row trigger of the page, or a subscriber listens to one's event.
    fn others_run_row_triggers(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let extended = page_of(&engine, st)
            .ext_triggers
            .iter()
            .any(|(n, ..)| ROW_TRIGGERS.contains(&n.as_str()));
        extended || Self::row_triggers_subscribed(&engine, object)
    }

    fn row_triggers_subscribed(engine: &crate::Engine, object: usize) -> bool {
        ROW_TRIGGERS
            .iter()
            .any(|t| engine.events.is_subscribed(object, &format!("{t}event")))
    }

    /// A refresh no pin shows takes the id, except where nothing saw a difference yet: the page did not refuse before these
    /// rules, no row trigger has a statement, and nothing subscribes to one. The next call that sees the line takes it then.
    fn id_or_owed(&self, st: &St, line: &mut FilterLine) {
        if self.line_unseen(st, line) {
            line.owes_id = line.below_rows();
        } else {
            assume(Assumption::ListHeaderFilterNewLine);
        }
    }

    /// Whether no code of the page can see a step of these rules: it did not refuse before them, every row trigger has an
    /// empty body or is missing, and nothing subscribes to one.
    fn line_unseen(&self, st: &St, line: &FilterLine) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let empty = |&(o, r): &(usize, usize)| {
            let body = engine.program.objects[o].routines[r].body.stmts();
            body.iter().all(|s| matches!(s, ir::Stmt::Pos(..)))
        };
        !line.main_refused()
            && self.page_code(st, &ROW_TRIGGERS).iter().all(empty)
            && !Self::row_triggers_subscribed(&engine, object)
    }

    /// The triggers `names` (lower case) of the page and its extensions, as (object, routine).
    fn page_code(&self, st: &St, names: &[&str]) -> Vec<(usize, usize)> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let own = page.triggers.iter().map(|(n, r)| (n, object, *r));
        own.chain(page.ext_triggers.iter().map(|(n, e, r)| (n, *e, *r)))
            .filter(|(n, ..)| names.contains(&n.as_str()))
            .map(|(_, o, r)| (o, r))
            .collect()
    }

    /// Whether the code a SetValue of control `i`, bound to a variable, runs reads the row Rec holds.
    fn validate_reads_row(&self, st: &St, i: usize) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let control = &page_of(&engine, st).controls[i];
        let own = ["__sourceset", "onvalidate"].into_iter();
        let own = own
            .filter_map(|t| control.trigger(t))
            .map(|r| (control.owner.unwrap_or(object), r));
        let ext = control.ext_triggers.iter();
        let ext = ext.filter(|(n, ..)| n == "onbeforevalidate" || n == "onaftervalidate");
        self.code_reads_row(st, own.chain(ext.map(|(_, e, r)| (*e, *r))).collect())
    }

    /// Whether the code of a new record reads the row Rec or xRec holds. A subscriber of its event gets both.
    fn new_record_reads_row(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine().events.is_subscribed(object, "onnewrecordevent")
            || self.code_reads_row(st, self.page_code(st, &["onnewrecord"]))
    }

    /// Whether a row trigger of the page, or a procedure it runs, names xRec.
    fn row_triggers_read_xrec(&self, st: &St) -> bool {
        use super::validate_xrec::{expr_names_slot, page_code_any};
        let engine = self.engine();
        let objects = &engine.program.objects;
        let base = st.borrow().object as usize;
        let code = self.page_code(st, &ROW_TRIGGERS);
        page_code_any(&engine.program, base, code, &|o, x| {
            expr_names_slot(x, objects[o].xrec_slot, objects[base].xrec_slot)
        })
    }

    /// Whether the code of a close reads the row Rec holds. A subscriber of its events gets Rec.
    fn close_reads_row(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let events = ["onqueryclosepageevent", "onclosepageevent"];
        events.iter().any(|e| self.engine().events.is_subscribed(object, e))
            || self.code_reads_row(st, self.page_code(st, &["onqueryclosepage", "onclosepage"]))
    }

    /// Whether `code` can see which row Rec holds: it names Rec or xRec, or asks the page for its row. A call on Rec that sets
    /// or reads only its filters or its key sees none, and `CurrPage.Update` and `CurrPage.SaveRecord` hand none to the code.
    fn code_reads_row(&self, st: &St, code: Vec<(usize, usize)>) -> bool {
        use super::validate_xrec::{expr_names_slot, page_code_any};
        use al_builtins::record_op::RecordOp as Op;
        let engine = self.engine();
        let objects = &engine.program.objects;
        let base = st.borrow().object as usize;
        page_code_any(&engine.program, base, code, &|o, x| {
            let names = |x: &ir::Expr| {
                expr_names_slot(x, objects[o].rec_slot, objects[base].rec_slot)
                    || expr_names_slot(x, objects[o].xrec_slot, objects[base].xrec_slot)
            };
            match x {
                ir::Expr::Builtin { id, .. } if ROW_OF_PAGE.contains(id) => true,
                ir::Expr::Builtin {
                    id,
                    receiver: Some(on),
                    args,
                    ..
                } if matches!(**on, ir::Arg::Ref(ir::Place::Global(_) | ir::Place::BaseGlobal(_)))
                    && matches!(
                        Op::from_name(id.method()),
                        Some(
                            Op::SetRange
                                | Op::SetFilter
                                | Op::Reset
                                | Op::SetView
                                | Op::CopyFilters
                                | Op::FilterGroup
                                | Op::SetCurrentKey
                                | Op::SetAscending
                                | Op::GetFilter
                                | Op::GetFilters
                                | Op::HasFilter
                        )
                    ) =>
                {
                    args.iter()
                        .any(|a| matches!(a, ir::Arg::Ref(p) if names(&ir::Expr::Load(p.clone()))))
                }
                x => names(x),
            }
        })
    }

    /// OnAfterGetRecord for one stored row: the server stands on it. The page shows its line until the fill is done, so it is
    /// put on the row for the read: what its page variables hold then is noted for that row (`note_row_vars`).
    fn client_read(&mut self, st: &St, line: &mut FilterLine, row: &[Value]) -> Result<WindowRow, Signal> {
        let rec = self.page_rec(st);
        let on_row = |cursor, draft| {
            let mut s = st.borrow_mut();
            (
                std::mem::replace(&mut s.cursor, cursor),
                std::mem::replace(&mut s.draft, draft),
            )
        };
        let (cursor, draft) = on_row(Cursor::Row, false);
        let read = self.read_refilled_row(st, &rec, row);
        on_row(cursor, draft);
        let read = read?;
        line.server = Some(read.key.clone());
        Ok(read)
    }

    /// The server stands on row `i` of the view: it reads the row unless it read it last.
    fn client_stand(&mut self, st: &St, line: &mut FilterLine, view: &mut ClientView, i: usize) -> Result<(), Signal> {
        if !line.server.as_ref().is_some_and(|s| Self::same_key(s, &view.keys[i])) {
            view.held[i] = Some(self.client_read(st, line, &view.rows[i])?);
        }
        Ok(())
    }

    /// One load: the server stands on row `from`, then reads up to `rows` rows after it (`step` 1) or before it (-1).
    /// Gives the last row it reached. A load without a row leaves the server where it stood.
    fn client_load(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        view: &mut ClientView,
        (from, step): (usize, isize),
        rows: usize,
    ) -> Result<usize, Signal> {
        let stood = line.server.clone();
        self.client_stand(st, line, view, from)?;
        let mut last = from;
        for _ in 0..rows {
            let Some(i) = last.checked_add_signed(step).filter(|&i| i < view.rows.len()) else {
                break;
            };
            view.held[i] = Some(self.client_read(st, line, &view.rows[i])?);
            last = i;
        }
        if last == from {
            line.server = stood;
        }
        Ok(last)
    }

    /// The client fills its rows from row `view.at` (corpus pull request 2914, the F, L, A, N and M cells): a load that begins
    /// with that row; a load before it; when the view has more rows before these, from that row a second load before them; when
    /// it has more rows after the first load, from that row a second load after them. A second load before that is full leaves
    /// a third one: `loads_all` (after an action, or `long_view_filtered_again` to the direct next row) it runs here (not
    /// after Next), else `FilterLine::load_above` holds it. `ClientView::ends` ends the fill earlier. `false`: the second load
    /// after was full too, or left out, so the client does not know the end of the view.
    fn client_fill(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        view: &mut ClientView,
        loads_all: bool,
    ) -> Result<bool, Signal> {
        let at = view.at;
        let mut last = view.rows.len().min(at + load_size()) - 1;
        for i in at..=last {
            view.held[i] = Some(self.client_read(st, line, &view.rows[i])?);
        }
        self.client_stand(st, line, view, at)?;
        let mut top = self.client_load(st, line, view, (at, -1), load_size())?;
        line.load_above = false;
        if top > 0 && matches!(view.ends, None | Some(EndsAbove::SecondLoad)) {
            self.client_stand(st, line, view, at)?;
            let first = top;
            let loads = if view.ends.is_some() { 2 } else { 1 };
            let rows = loads * load_size();
            top = self.client_load(st, line, view, (first, -1), rows)?;
            let full = view.ends.is_none() && first - top == load_size();
            if full && loads_all && !line.moved_next {
                self.client_stand(st, line, view, at)?;
                top = self.client_load(st, line, view, (top, -1), load_size())?;
            } else {
                line.load_above = full && !loads_all;
            }
        }
        let mut to_end = true;
        if matches!(view.ends, Some(EndsAbove::FirstLoad | EndsAbove::SecondLoad)) {
            assume(Assumption::ListFilterRefreshLongViewCalls);
            to_end = false;
        } else if last + 1 < view.rows.len() {
            self.client_stand(st, line, view, at)?;
            let first = last;
            last = self.client_load(st, line, view, (first, 1), load_size())?;
            to_end = last - first < load_size();
        }
        Self::client_holds(st, line, view, (top, last), to_end);
        Ok(to_end)
    }

    /// The end of a fill from row `view.at`: the client holds the rows it read of `top` to `last`.
    fn client_holds(st: &St, line: &mut FilterLine, view: &ClientView, (top, last): (usize, usize), to_end: bool) {
        line.bookmark = Some(view.keys[view.at].clone());
        line.list = None;
        let from_start = view.from_start && top == 0;
        let held = view.held[top..=last].iter().flatten().cloned().collect();
        let mut s = st.borrow_mut();
        super::refill::hold_refilled_rows(&mut s, held, from_start && to_end);
        s.window.from_start = from_start;
        s.window.eof = to_end;
    }

    /// The load above the top row held that the last fill left (`FilterLine::load_above`). Rec and xRec stay as they are.
    fn client_load_above(&mut self, st: &St, line: &mut FilterLine) -> Result<(), Signal> {
        let top = st.borrow().window.first().map(|w| w.key.clone());
        let Some(top) = top.filter(|_| std::mem::take(&mut line.load_above)) else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let Some(top) = self.row_in_view(&rec, &top)? else {
            return Ok(());
        };
        let mut view = self.client_view(&top)?;
        let at = view.at;
        let copy = rec.borrow().working_copy();
        let (kept, xrec) = (rec.replace(copy), self.page_xrec_fields(st));
        let first = self.client_load(st, line, &mut view, (at, -1), load_size());
        rec.replace(kept);
        self.set_xrec_fields(st, xrec);
        let first = first?;
        let mut s = st.borrow_mut();
        let mut rows: Vec<WindowRow> = view.held[first..=at].iter().flatten().cloned().collect();
        let again = usize::from(view.held[at].is_some());
        rows.extend(s.window.iter().skip(again).cloned());
        s.window.set_rows(rows);
        s.window.from_start = view.from_start && first == 0;
        s.window.whole = s.window.from_start && s.window.eof;
        Ok(())
    }

    /// The page stands on `row`. With OnAfterGetCurrRecord the server reads the row when it stands on another one, reads it
    /// once more (twice in a key other than the primary key) and runs the trigger; without it the page shows the values it
    /// holds and reads nothing.
    fn client_current(&mut self, st: &St, line: &mut FilterLine, row: &[Value]) -> Result<(), Signal> {
        let before = self.xrec_before_move(st);
        let rec = self.page_rec(st);
        let key = self.table(&rec)?.primary_key(row);
        line.cursor = Some(key.clone());
        st.borrow_mut().cursor = Cursor::Row;
        if !self.runs_row_trigger(st, "onaftergetcurrrecord") {
            let shown = self.shown_of(st, &key).unwrap_or_else(|| row.to_vec());
            rec.borrow_mut().fields = shown.into();
            self.set_xrec(st);
            return Ok(());
        }
        if !line.server_on_cursor() {
            self.client_read(st, line, row)?;
        }
        if rec.borrow().key != 0 {
            self.client_read(st, line, row)?;
        }
        let read = self.client_read(st, line, row)?;
        // On a row OnAfterGetCurrRecord sees the row that was the current one before, also when the line showed in between.
        st.borrow_mut().agcr_after_new = false;
        if let Some(w) = st.borrow_mut().window.iter_mut().find(|w| Self::same_key(&w.key, &key)) {
            *w = read;
        }
        self.current_record_trigger(st, before)
    }

    /// The page shows its new-row line: OnNewRecord, whose xRec is the last row of the view (`filter_line_last_row`), then
    /// OnAfterGetCurrRecord for the blank Rec. The next OnAfterGetRecord sees the line as xRec, a blank row (corpus pull request
    /// 2937). The state is off the page here, so `end_filter_line` does not see it.
    fn client_line(&mut self, st: &St, line: &mut FilterLine) -> Result<(), Signal> {
        if let Some((_, last)) = self.filter_line_last_row(st)? {
            self.set_xrec_fields(st, last);
        }
        self.land_on_new_line(st)?;
        let on_line = self.page_rec(st).borrow().fields.to_vec();
        st.borrow_mut().agr_xrec = Some(on_line);
        (line.cursor, line.server) = (None, None);
        Ok(())
    }

    /// The last row of the view (`last_row_of_view`), held by the page or not, with the values the page shows for a row it holds.
    fn filter_line_last_row(&mut self, st: &St) -> Result<Option<(Key, Vec<Value>)>, Signal> {
        let Some(last) = self.last_row_of_view(st)? else {
            return Ok(None);
        };
        let key = self.table(&self.page_rec(st))?.primary_key(&last);
        let shown = self.shown_of(st, &key).unwrap_or(last);
        Ok(Some((key, shown)))
    }

    /// The values the page shows for the row with key `key`, when it holds that row.
    fn shown_of(&self, st: &St, key: &Key) -> Option<Vec<Value>> {
        let s = st.borrow();
        let held = s.window.iter().find(|w| Self::same_key(&w.key, key));
        held.map(|w| w.shown.clone())
    }

    /// The rows of the view around the row `on` stands on: before it up to one more than three loads, from it on two loads.
    fn client_view(&mut self, on: &Rec) -> Result<ClientView, Signal> {
        let before = 3 * load_size() + 1;
        let mut rows = self.rows_from(on, -1, before + 1)?;
        let from_start = rows.len() <= before;
        rows.reverse();
        let at = rows.len() - 1;
        rows.extend(self.rows_from(on, 1, 2 * load_size())?.into_iter().skip(1));
        let table = self.table(on)?;
        Ok(ClientView {
            keys: rows.iter().map(|r| table.primary_key(r)).collect(),
            held: vec![None; rows.len()],
            rows,
            at,
            from_start,
            ends: None,
        })
    }

    /// A copy of `rec` on the row with primary key `key`; `None` when the view does not hold that row.
    pub(super) fn row_in_view(&mut self, rec: &Rec, key: &Key) -> Result<Option<Rec>, Signal> {
        use al_builtins::record_op::RecordOp::Find;
        let Some(probe) = self.row_by_key(rec, key)? else {
            return Ok(None);
        };
        self.ret_used = true;
        let found = self.record_op(Find, &probe, &mut [Value::Text("=".into())])?;
        Ok(matches!(found, Value::Boolean(true)).then_some(probe))
    }

    /// A copy of `rec` on the stored row with primary key `key`, in the view or not.
    fn row_by_key(&mut self, rec: &Rec, key: &Key) -> Result<Option<Rec>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        let stored = self.record_op(al_builtins::record_op::RecordOp::Get, &probe, &mut key.clone())?;
        Ok(matches!(stored, Value::Boolean(true)).then_some(probe))
    }

    fn off_the_line(st: &St) {
        Self::leaves_line(st);
        st.borrow_mut().window.clear();
    }

    fn leaves_line(st: &St) {
        let mut s = st.borrow_mut();
        s.draft = false;
        s.dirty = false;
        s.placeholder_line = false;
        s.focus = None;
        s.focus_in_row = false;
    }

    /// The refresh from the line. A view without rows shows the line twice (corpus pull request 2830,
    /// RecNew_Edit_FromNewLine_NoRow_None). Else, when the row the last fill began with is in the view, the page reads it
    /// once and fills from it; when it is not, the page fills from the row nearest the blank Rec in the view's order. Then
    /// that row is the current one, then the line shows once; after a later header filter the load above comes last. A page
    /// that does not know the end of the view stays on that row. `false`, before anything ran: no rule. That is
    /// a row the page stood on before these rules that the fill does not read, and a key other
    /// than the primary key whose earlier row left the view. `after_action`: the refresh after an action, not after a header filter (`stood_in`).
    fn client_refresh(&mut self, st: &St, line: &mut FilterLine, after_action: bool) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let Some(nearest) = self.nearest_row(&rec)? else {
            // The page reads a row of the earlier view first (the _3_PickX cells): no rule.
            if line.main_refuses && line.bookmark.is_some() && rec.borrow().key != 0 {
                return Ok(false);
            }
            self.show_new_line_of_empty_view(st, true, false)?;
            (line.cursor, line.server, line.list) = (None, None, None);
            if line.below_rows() {
                line.stood = Stood::Refused;
            }
            return Ok(true);
        };
        let marked = match line.bookmark.clone() {
            Some(key) => self.row_in_view(&rec, &key)?,
            None => None,
        };
        if marked.is_none() && line.bookmark.is_some() && rec.borrow().key != 0 {
            return Ok(false);
        }
        let mut view = self.client_view(marked.as_ref().unwrap_or(&nearest))?;
        // In another key an insert above has no cell: the page fills as before this rule.
        if (after_action && self.has_long_view_row_triggers(st) && self.in_plain_primary_key(st)) || line.opened {
            view.ends = self.loads_end_above(st, line, &view);
        }
        line.refilled |= after_action;
        let at = view.at;
        let stood = self.stood_in(&rec, line, after_action)?;
        let read = &view.keys[at.saturating_sub(2 * load_size())..];
        if stood
            .as_ref()
            .is_some_and(|k| !read.iter().any(|x| Self::same_key(x, k)))
        {
            return Ok(false);
        }
        let later = line.bookmark.is_some() && !after_action;
        // Before these rules the page refused a Rec that left the view, settling on its first row with a full load from
        // there (`refresh_after_validate_filter`): its later steps stay refused.
        let first = self.row_key(&nearest)?;
        line.main_refuses |= fills_a_load(view.rows.len())
            && ["onaftergetrecord", "onaftergetcurrrecord"]
                .iter()
                .all(|t| self.declares(st, t))
            && view.from_start
            && Self::same_key(&first, &view.keys[0])
            && !matches!(self.settled_row(&rec)?, SettledRow::InView);
        Self::off_the_line(st);
        if marked.is_some() {
            self.client_stand(st, line, &mut view, at)?;
        }
        let to_end = self.client_fill(st, line, &mut view, after_action)?;
        self.client_current(st, line, &view.rows[at])?;
        if !to_end {
            // Before these rules the page refused a view with this many rows after the row it stays on.
            line.main_refuses = true;
            // A load above that is still to come has no cell with a call after it.
            line.long_view = !line.load_above;
            line.writes = self.tx.write_log_mark();
            st.borrow_mut().refresh.cancel();
            return Ok(true);
        }
        // An action on a line that held no row left the page on that line (the `NoRow_Add*` cells).
        if !after_action || line.below_rows() {
            let stand = match stood {
                Some(row) => self.stand_on(st, &row, Self::same_key(&row, &view.keys[at]))?,
                None => None,
            };
            // Rec goes to the line as `New()` takes it off the row: the row it read stays the one it read.
            if let Some(row) = &stand {
                row.give_row(&mut rec.borrow_mut());
            }
            line.stood = stand.map_or(Stood::Refused, |row| Stood::Row(Rc::new(row)));
        }
        self.client_line(st, line)?;
        if later {
            self.client_load_above(st, line)?;
        }
        st.borrow_mut().refresh.cancel();
        Ok(true)
    }

    /// The row nearest the blank Rec `rec`, in the order of the view: `Find('=><')`. `None`: the view has no row.
    fn nearest_row(&mut self, rec: &Rec) -> Result<Option<Rec>, Signal> {
        self.find_row(rec, "=><")
    }

    /// A copy of `rec` on the row of the view that `Find(which)` goes to.
    fn find_row(&mut self, rec: &Rec, which: &str) -> Result<Option<Rec>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        let found = self.record_op(
            al_builtins::record_op::RecordOp::Find,
            &probe,
            &mut [Value::Text(which.into())],
        )?;
        Ok(matches!(found, Value::Boolean(true)).then_some(probe))
    }

    /// The key of the row of the new view the page stood on before these rules (`FilterLine::stood`);
    /// `None`: it refused.
    fn stood_in(&mut self, rec: &Rec, line: &FilterLine, after_action: bool) -> Result<Option<Key>, Signal> {
        let row = match &line.stood {
            Stood::Line | Stood::Started(_) => return self.nearest_row(rec)?.map(|row| self.row_key(&row)).transpose(),
            Stood::Refused => return Ok(None),
            Stood::Row(row) => row.rec.borrow().fields.clone(),
        };
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        probe.borrow_mut().fields = row;
        match self.settled_row(&probe)? {
            SettledRow::InView => {}
            SettledRow::Moved(fields) if after_action => probe.borrow_mut().fields = fields,
            _ => return Ok(None),
        }
        self.row_key(&probe).map(Some)
    }

    /// The page leaves the line for `row` and stays there: it reads the row once with the values `first_read` gives, fills
    /// from it and makes it the current one.
    fn client_stays_on(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        row: &Rec,
        first_read: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        let mut view = self.client_view(row)?;
        let at = view.at;
        Self::off_the_line(st);
        if let Some(values) = first_read {
            let stored = std::mem::replace(&mut view.rows[at], values);
            self.client_stand(st, line, &mut view, at)?;
            view.rows[at] = stored;
        }
        self.client_fill(st, line, &mut view, true)?;
        self.client_current(st, line, &view.rows[at])?;
        st.borrow_mut().refresh.cancel();
        Ok(())
    }

    /// After SaveRecord or `Update(true)` on the line: the page fills from the first row, without the read of the row the
    /// last fill began with, and stays on it (QV_Edit_G2_RecNew_Save_Four, _UpdateTrue_Four). `false`, before anything
    /// ran: no rule, which is a first row other than the one the last fill began with.
    fn client_after_save(&mut self, st: &St, line: &mut FilterLine) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let Some(first) = self.view_rows(&rec, 1)?.pop() else {
            return Ok(false);
        };
        let key = self.table(&rec)?.primary_key(&first);
        if line.bookmark.as_ref().is_some_and(|mark| !Self::same_key(&key, mark)) {
            return Ok(false);
        }
        let Some(first) = self.row_in_view(&rec, &key)? else {
            return Ok(false);
        };
        self.client_stays_on(st, line, &first, None)?;
        Ok(true)
    }

    /// Whether the page still stands untouched on the line of `filter_line`.
    pub(super) fn on_filter_line(&self, st: &St) -> bool {
        // A page opened for view shows no line (`opened_row.rs`).
        let no_line = |l: &FilterLine| l.opened && st.borrow().cursor == Cursor::None;
        let s = st.borrow();
        let line = s.filter_line.as_ref().filter(|l| l.cursor.is_none());
        line.is_some_and(|l| no_line(l) || Self::on_untyped_new_line(st))
    }

    /// Whether the page stands on a new-row line that holds no typed value.
    fn on_untyped_new_line(st: &St) -> bool {
        let s = st.borrow();
        s.cursor == Cursor::NewLine && s.placeholder_line && !s.dirty
    }

    /// First on the row the last fill began with, which is the first of the view: nothing runs (corpus pull request 2914,
    /// Both_F40, Both_L40 and Both_M40Top `true,K001:`).
    fn first_on_filled_row(&mut self, st: &St) -> Result<bool, Signal> {
        let start = match &st.borrow().filter_line {
            Some(line) if line.cursor.is_some() => line.bookmark.clone(),
            _ => None,
        };
        let Some(start) = start.filter(|_| st.borrow().cursor == Cursor::Row) else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        if !Self::same_key(&self.row_key(&rec)?, &start) {
            return Ok(false);
        }
        let first = self.view_rows(&rec, 1)?.pop();
        let table = self.table(&rec)?;
        Ok(first.is_some_and(|row| Self::same_key(&table.primary_key(&row), &start)))
    }

    /// First from the line landed on the first row: whether the page declares OnAfterGetRecord and OnAfterGetCurrRecord and so
    /// read it as First off the line `New()` starts does (`read_row_off_new_line`). The step from this line: codeunit 78862,
    /// QV_Edit_G2_Both_Four `first` = Yes and the first row; corpus pull request 2830 shows its reads, `R:B1;R:B1;C:B1`.
    /// A page with OnAfterGetRecord and without OnAfterGetCurrRecord reads that row at Close
    /// (`filter_line_row_read_at_test_close`).
    pub(super) fn first_off_filter_line(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.on_filter_line(st) {
            return Ok(false);
        }
        let Some(mut line) = st.borrow_mut().filter_line.take() else {
            return Ok(false);
        };
        let both = ["onaftergetrecord", "onaftergetcurrrecord"].map(|t| self.runs_row_trigger(st, t)) == [true, true];
        if both || line.load_above {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        self.client_load_above(st, &mut line)?;
        if both {
            self.first_held_row(st)?;
        }
        let key = self.row_key(&self.page_rec(st))?;
        line.cursor = Some(key.clone());
        if both {
            let reads = if line.server_on_cursor() { 1 } else { 2 };
            self.read_row_off_line(st, reads)?;
            line.server = Some(key);
        }
        st.borrow_mut().filter_line = Some(line);
        Ok(both)
    }

    /// First off the line goes to the first row the page holds that the view still has, not to one stored before it since (the
    /// cells Both_Three_TestAddA0_First_Next, _TestAddZ1_, _TestDelB1_ and _TestModB1_). Rec stands on the view's first row.
    fn first_held_row(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        // A page whose top row held is not the first of its view knows no first row.
        if !st.borrow().window.from_start {
            return Ok(());
        }
        for mut key in held_keys(st) {
            if self.row_in_view(&rec, &key)?.is_some() {
                self.ret_used = true;
                self.record_op(al_builtins::record_op::RecordOp::Get, &rec, &mut key)?;
                return Ok(());
            }
        }
        Ok(())
    }

    /// `TestPage.Close()` (`test_close`) on a row the server does not stand on, after First off the line and value reads:
    /// OnAfterGetRecord runs for that row (corpus pull request 2830, RecNew_Edit_FromNewLine_* `stored` ends `:R:A1;`,
    /// `:R:B1;`, `:R:Z1;`, and corpus pull request 2850, Rec_ThreeRows_First_Close). A page with OnAfterGetCurrRecord read
    /// nothing there.
    pub(in crate::pages) fn filter_line_row_read_at_test_close(
        &mut self,
        st: &St,
        test_close: bool,
    ) -> Result<(), Signal> {
        let due = test_close
            && st.borrow().cursor == Cursor::Row
            && ["onaftergetcurrrecord", "onaftergetrecord"].map(|t| self.runs_row_trigger(st, t)) == [false, true];
        let Some(mut line) = st.borrow_mut().filter_line.take().filter(|_| due) else {
            return Ok(());
        };
        // Next from the row after `Update(true)` moved the page on (the cell RecNew_Three_UpdT3_First_Next).
        let cursor = self.row_key(&self.page_rec(st))?;
        line.cursor = Some(cursor.clone());
        if line.server_on_cursor() {
            st.borrow_mut().filter_line = Some(line);
            return Ok(());
        }
        let Some(row) = self.row_in_view(&self.page_rec(st), &cursor)? else {
            return no_rule(&line);
        };
        let row = row.borrow().fields.to_vec();
        assume(Assumption::ListHeaderFilterNewLine);
        let r = self.client_read(st, &mut line, &row).map(|_| ());
        self.torn_down_on_error(st, r)?;
        st.borrow_mut().filter_line = Some(line);
        Ok(())
    }
}
