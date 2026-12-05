//! A list page that shows no row (view-mode lists, and the pinned edit-mode Worksheet), and the `CurrPage.Update` after a
//! move that fills it: the client reads the page as when it opens and the first row of the new view becomes current. Entry
//! points: `empty_list_view` before the move and `update_on_empty_list_view` after it, called by `action_invoke_body`
//! (actions.rs) around an action's trigger and by `control_set_value` (controls.rs, `refresh_after_control_validate`)
//! around a control's OnValidate (`EmptyViewMove`).

use super::pinned_shape::{NextEnd, PinnedEnd, Reads, capital_word, open_page_filters_then_find, own_table_code};
use super::*;
use al_builtins::page_op::PageMethod;

/// What the page lets through after a Lookup's OnValidate left it showing no row (`update_on_empty_list_view`): reads, one
/// Next (`next_after_empty_view_lookup`) and Close.
const LOOKUP_HELD: PinnedEnd = PinnedEnd {
    reason: "a call of the test after a Lookup's CurrPage.Update(false) on a list that shows no row, other than a read, one \
             Next, then First, and Close (not measured)",
    reads: Reads::Any,
    caption: false,
    part_reads: false,
    one_action: false,
    first_ends: false,
    part_visible: false,
    part_moves: false,
    no_writes: false,
    next: NextEnd::Once,
    close: true,
    ok: false,
    walk: false,
};

/// Where the `CurrPage.Update` that `update_on_empty_list_view` answers was called from.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum EmptyViewMove {
    /// An action's OnAction (`action_invoke_body`).
    Action,
    /// The OnValidate of control `usize`, run by the test's SetValue (`control_set_value`).
    ControlValidate(usize),
}

impl Session {
    /// A list opened for view that shows no row (its view was empty), with or without OnFindRecord and OnNextRecord, or the
    /// pinned Worksheet opened for edit (`empty_edit_worksheet`).
    pub(super) fn empty_list_view(&mut self, st: &St) -> Result<bool, Signal> {
        let shape = {
            let s = st.borrow();
            s.open
                && s.host.is_none()
                && s.parts.is_empty()
                && s.window.is_empty()
                && !s.dirty
                && s.cursor == Cursor::None
        };
        if !shape || !self.is_list(st) || !self.has_source(st) || self.is_request_page(st) {
            return Ok(false);
        }
        let mode = st.borrow().mode;
        match mode {
            PageMode::View => Ok(true),
            PageMode::Edit => self.empty_edit_worksheet(st),
            _ => Ok(false),
        }
    }

    /// After an action on a list opened for view that showed no row, which changed the filters so the view has rows and
    /// called `CurrPage.Update(false)`, while Rec stands on no row of the view: the client fills the page as when it opens,
    /// from the first row of the new view, which becomes current; a page with OnFindRecord asks `=><` and then `=`
    /// (pages/list-order/AiListOrderTests.al QP_EmptyView_UpdateFalse_ShowAll_Nav, _ShowFromThree_Nav, _ShowAll_Plain,
    /// _ShowFromThree_Plain; pages 87158, 87159 in QpUpdateEmptyList.al; the traces equal the open traces of :105 and :265).
    /// Pinned for views of 4 and 6 rows that the window holds. A view of one row is `empty_page_after_action`'s; Update(true),
    /// no Update, or Rec on a row of the view go on as before. On the blank row an earlier action left (`empty_after_action`)
    /// Update(true) fills the page the same way, read as at open from the first row (pages/actions/ActionFilterEmptyView.al
    /// Action_NoRowsLeft_ThenCleared_UpdateTrue `cleared` `[1|1]:a0;u0;R1;R2;R3;R4;R1;R1;C1`, as _UpdateFalse).
    /// The pinned Worksheet opened for edit (`empty_edit_worksheet`) is filled the same way by Update(false) when the action
    /// stored the one row of its view and left Rec as `empty_edit_worksheet_kept` requires (pages/currpage/SelectionFilterNoRow.al:372
    /// TestPage_Update_NewWorksheetRow_IsSelectable and :385 TestPage_First_AfterWorksheetUpdate_FindsImportedRow: the
    /// action after it selects that row, and First() finds it). After that fill the test may read values, invoke one action,
    /// move with First (which ends the limit) and close the page, as those two tests do (`PinnedEnd`).
    ///
    /// The same move from the OnValidate of a control the test's SetValue or Lookup ran (`EmptyViewMove::ControlValidate`) is
    /// served only where `control_validate_measured` holds; after a Lookup the page is not filled (`LOOKUP_HELD`).
    pub(super) fn update_on_empty_list_view(&mut self, st: &St, from: EmptyViewMove) -> Result<bool, Signal> {
        {
            let s = st.borrow();
            if !(s.open
                && s.refresh.asked_by_update()
                && (s.refresh.update_false() || s.empty_after_action)
                && !s.dirty
                && s.cursor == Cursor::None)
            {
                return Ok(false);
            }
        }
        let n = self.view_row_count(st)?;
        let mode = st.borrow().mode;
        match (from, mode) {
            (EmptyViewMove::ControlValidate(idx), _) => {
                if !self.control_validate_measured(st, idx, n) {
                    return Ok(false);
                }
            }
            (EmptyViewMove::Action, PageMode::Edit) => {
                if !(n == 1 && st.borrow().refresh.update_false() && self.empty_edit_worksheet_kept(st)?) {
                    return Ok(false);
                }
            }
            _ if n < 2 => return Ok(false),
            _ => {}
        }
        let rec = self.page_rec(st);
        let row = self.stored_row(&rec)?;
        let on_row = al_builtins::filter::passing(&rec.borrow().filters, row)?.is_some();
        if on_row {
            return Ok(false);
        }
        if from == EmptyViewMove::Action && n > 6 {
            return unsupported(
                "CurrPage.Update(false) after an action on a list opened for view that showed no row, whose new view has more than 6 rows (the fill is pinned for 4 and 6)",
            );
        }
        {
            let mut s = st.borrow_mut();
            s.refresh.cancel_update();
            s.empty_after_action = false;
            // `run_refresh` does not run after this fill: what it would have taken goes here.
            s.filters_before_validate = None;
        }
        if matches!(from, EmptyViewMove::ControlValidate(_)) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::EmptyViewHeaderValidateUpdate);
            // A TestPage Lookup wrote the control: the page is not filled, it shows no row and runs no OnAfterGetCurrRecord
            // (open corpus PR 1972, QvEmptyViewCells.al QV_View_G0_Curr_Lookup_Two `update` L;A:filter;A:done, `current` '').
            if st.borrow().lookup_setting_value {
                st.borrow_mut().pinned_end = Some(LOOKUP_HELD);
                return Ok(true);
            }
        }
        self.page_first_row(st)?;
        if mode == PageMode::Edit {
            st.borrow_mut().pinned_end = Some(PinnedEnd {
                reason: "a call of the test after the refresh of an empty Worksheet opened for edit, other than a read, one \
                         action, First and Close (not pinned)",
                reads: Reads::Any,
                caption: false,
                part_reads: false,
                one_action: true,
                first_ends: true,
                part_visible: false,
                part_moves: false,
                no_writes: false,
                next: NextEnd::Refused,
                close: true,
                ok: false,
                walk: false,
            });
        }
        Ok(true)
    }

    /// The one Next after a Lookup left the page showing no row (`LOOKUP_HELD`): it answers No and the page lands on the first
    /// row of the view, which runs OnAfterGetCurrRecord; then First ends the limit (open corpus PR 1972, QvEmptyViewCells.al
    /// QV_View_G0_Curr_Lookup_Two `next` No|R1002|C:R1002, `first` Yes|R1002). `None`: not that Next.
    pub(super) fn next_after_empty_view_lookup(&mut self, st: &St, name: PageMethod) -> Result<Option<Value>, Signal> {
        let taken = PinnedEnd {
            next: NextEnd::Taken,
            ..LOOKUP_HELD
        };
        if !(name == PageMethod::Next && st.borrow().pinned_end == Some(taken)) {
            return Ok(None);
        }
        self.page_first_row(st)?;
        st.borrow_mut().pinned_end = Some(PinnedEnd {
            first_ends: true,
            next: NextEnd::Refused,
            ..LOOKUP_HELD
        });
        Ok(Some(Value::Boolean(false)))
    }

    /// The refresh after the OnValidate of control `idx` that the test's SetValue ran (`control_set_value_now`): the fill of a
    /// list that showed no row before it (`empty_view`, `update_on_empty_list_view`), else the host's answer to its part's
    /// `CurrPage.Update` (`host_after_part_update`), else `run_refresh`.
    pub(super) fn refresh_after_control_validate(
        &mut self,
        st: &St,
        idx: usize,
        empty_view: bool,
        update_asked: bool,
    ) -> Result<(), Signal> {
        if empty_view && self.update_on_empty_list_view(st, EmptyViewMove::ControlValidate(idx))? {
            return Ok(());
        }
        if !(update_asked && self.host_after_part_update(st)?) {
            self.run_refresh(st)?;
        }
        Ok(())
    }

    /// The move from a control's OnValidate that `update_on_empty_list_view` serves, every fact by equality with the cells of
    /// open corpus pull request 1962 (pages/list-order/AiListOrderTests.al QV_View_G0_Curr_Four, _Two, _One, QV_View_G0_Curr_Save_Two,
    /// QV_View_G2_Curr_Two; page 76873 in QvUpdateEmptyValidate.al) and 1972 (pages/list-order/QvEmptyViewCells.al
    /// QV_View_G0_Curr_Many, _Stored_Two, _Lookup_Two; page 87341), assumption `empty-view-header-validate-update`:
    /// - a page of PageType List over a database table, opened for view (`empty_list_view` holds before the SetValue or
    ///   Lookup: no part, no host, no row shown);
    /// - the control is the page's own (no page extension declares it or adds a trigger to it), bound to a page variable
    ///   (`Binding::Var`), and its OnValidate called `CurrPage.Update(false)`;
    /// - of the row triggers (`ROW_TRIGGERS`) the page and its page extensions declare exactly OnAfterGetCurrRecord;
    /// - Rec holds no marks, is not MarkedOnly, and its filters are all in filter group 0, or all in filter group 2;
    /// - the view has at least one row (1, 2, 4 and 25 measured; the rule is the same for each).
    ///
    /// OpenEdit (the new line), OnAfterGetRecord alone and the other trigger sets fail the first Verify of their cells in the
    /// corpus CI and are not served: the refresh runs as before.
    fn control_validate_measured(&self, st: &St, idx: usize, n: i32) -> bool {
        const ROW_TRIGGERS: [&str; 5] = [
            "onaftergetrecord",
            "onaftergetcurrrecord",
            "onnewrecord",
            "onfindrecord",
            "onnextrecord",
        ];
        let declared: Vec<&str> = ROW_TRIGGERS
            .into_iter()
            .filter(|t| self.declares_or_ext_declares(st, t))
            .collect();
        let (view, update_false) = {
            let s = st.borrow();
            (s.mode == PageMode::View, s.refresh.update_false())
        };
        let (list, var_control) = {
            let engine = self.engine();
            let object = st.borrow().object as usize;
            (engine.object_facts[object].page_type == Some(ir::PageType::List), {
                let c = &page_of(&engine, st).controls[idx];
                matches!(c.binding, ir::Binding::Var(_)) && c.owner.is_none() && c.ext_triggers.is_empty()
            })
        };
        let rec = self.page_rec(st);
        let r = rec.borrow();
        let one_group =
            matches!(r.filters.first().map(|f| f.group), Some(g @ (0 | 2)) if r.filters.iter().all(|f| f.group == g));
        let rec_ok = !r.temporary && r.marks.is_empty() && !r.marked_only && one_group;
        view && update_false && list && var_control && declared == ["onaftergetcurrrecord"] && rec_ok && n >= 1
    }

    /// The Worksheet of SelectionFilterNoRow.al:372 (page 67996) opened for edit by the test page and showing no row, every
    /// fact required: not modal, not run by a handler, no draft, no part; it declares OnOpenPage and no other trigger, no
    /// property but the plain ones, SourceTableView, DelayedInsert = true and InsertAllowed = false, and has no page extension
    /// and no event subscriber; OnOpenPage is `open_page_filters_then_find`; Rec is a stored table filtered as
    /// `empty_edit_worksheet_filters` requires, in filter group 0, whose code is `refresh_sheet_table_code`; the view is
    /// empty and the table holds one row, the one the filters hide (SelectionFilterNoRow.al:401-405 `Initialize`: Entry No.
    /// 1, HIDDEN).
    fn empty_edit_worksheet(&mut self, st: &St) -> Result<bool, Signal> {
        let object = {
            let s = st.borrow();
            if s.modal || s.typed_handler || s.draft || !s.hidden_parts.is_empty() {
                return Ok(false);
            }
            s.object as usize
        };
        if self.engine.object_facts[object].page_type != Some(ir::PageType::Worksheet)
            || !self.declares(st, "onopenpage")
            || !self.page_declares_within(
                st,
                &["onopenpage"],
                &["sourcetableview", "delayedinsert", "insertallowed"],
            )
            || !open_page_filters_then_find(&self.engine.program, object, page_of(&self.engine, st))
            || !flag_denied(&self.engine, object, "InsertAllowed")?
            || !effective_prop(&self.engine, object, "DelayedInsert")?.is_some_and(|v| v.eq_ignore_ascii_case("true"))
            || self.page_rec(st).borrow().temporary
            || self.page_rec(st).borrow().filter_group != 0
            || !self.empty_edit_worksheet_filters(st)?
            || !self.refresh_sheet_table_code(st)
        {
            return Ok(false);
        }
        Ok(self.view_row_count(st)? == 0 && self.stored_rows_passing(&self.page_rec(st), Vec::new())? == 1)
    }

    /// After the action on the pinned Worksheet: Rec as the action of page 67996 leaves it, which does not touch Rec
    /// (SelectionFilterNoRow.al ImportRow): its filters, key and order as before the action (`view_before_action`), filter
    /// group 0, and the blank primary key OnOpenPage's `FindFirst` left on no row.
    fn empty_edit_worksheet_kept(&mut self, st: &St) -> Result<bool, Signal> {
        let Some((filters, key, adhoc, ascending)) = st.borrow().view_before_action.clone() else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let initial = self.initial_fields(table.object as usize);
        let r = rec.borrow();
        Ok(crate::records::same_filters(&filters, &r.filters)
            && key == r.key
            && adhoc == r.adhoc.as_ref().map(|(_, f)| f.clone())
            && ascending == r.ascending
            && r.filter_group == 0
            && Self::same_key(&table.primary_key(&r.fields), &table.primary_key(&initial)))
    }

    /// Rec's filters are the two of page 67996 (SelectionFilterNoRow.al): the SourceTableView of one `const` condition and
    /// OnOpenPage's `SetRange` of one `capital_word` Text or Code value on another field that is not in the primary key, both in
    /// filter group 2. No marks. The primary key is one field (ALTUniversal.al `key(PK; "Entry No.")`).
    fn empty_edit_worksheet_filters(&mut self, st: &St) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let Some(raw) = self.engine.program.objects[object]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("SourceTableView"))
            .map(|(_, v)| v.clone())
        else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        if table.keys[0].len() != 1 {
            return Ok(false);
        }
        let Some(view_field) = crate::views::single_where_const(&table, &crate::views::property_view(&raw)) else {
            return Ok(false);
        };
        let r = rec.borrow();
        let [a, b] = r.filters.as_slice() else {
            return Ok(false);
        };
        let set_range = |f: &al_builtins::filter::FieldFilter| {
            f.field != view_field
                && !table.keys[0].contains(&f.field)
                && matches!(&f.expr, al_builtins::filter::FilterExpr::Range(Some(lo), Some(hi))
                    if matches!((lo, hi), (Value::Text(a), Value::Text(b)) | (Value::Code(a), Value::Code(b)) if capital_word(a) && a == b))
        };
        let pair = (a.field == view_field && set_range(b)) || (b.field == view_field && set_range(a));
        Ok(pair && a.group == 2 && b.group == 2 && r.marks.is_empty() && !r.marked_only)
    }

    /// The code the source table of page 67996 can run in the corpus run of SelectionFilterNoRow.al:372, every fact
    /// required: table "ALT Universal" (_fixtures/tables/ALTUniversal.al:1) declares no trigger and no procedure; its one
    /// table extension (_fixtures/tables/ALTUniversalValidated.TableExt.al:5) declares one routine, the OnValidate of a field
    /// it adds; its one event subscriber (_fixtures/events/ALTManualTableEventSubscriber.al:28) is of OnAfterInsertEvent, in
    /// a codeunit with EventSubscriberInstance = Manual that has no bound instance.
    fn refresh_sheet_table_code(&mut self, st: &St) -> bool {
        let table = self.page_rec(st).borrow().table as usize;
        let engine = self.engine();
        let program = &engine.program;
        let own = own_table_code(&program.objects[table]) == (Vec::new(), false);
        let extension_ok = match program.objects[table].table.as_ref().map(|t| t.extensions.as_slice()) {
            Some([ext]) => matches!(program.objects[*ext].routines.as_slice(),
                [r] if r.is_trigger && r.field.is_some() && r.name.eq_ignore_ascii_case("onvalidate")),
            _ => false,
        };
        let mut events = engine
            .events
            .subscribers
            .iter()
            .filter(|((o, _), v)| *o == table && !v.is_empty());
        let subscriber = match (events.next(), events.next()) {
            (Some(((_, event), subscribers)), None) => match subscribers.as_slice() {
                [s] if event == "onafterinsertevent" && s.manual => Some(s.object),
                _ => None,
            },
            _ => None,
        };
        let no_missing = !engine.events.missing.keys().any(|(o, _)| *o == table);
        drop(engine);
        own && extension_ok && no_missing && subscriber.is_some_and(|cu| self.bound_instances(cu).is_empty())
    }
}
