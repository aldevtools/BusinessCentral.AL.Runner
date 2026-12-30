//! When a page reads its row again: the reads of an action that did not call `CurrPage.Update` (`read_page_again`), a real
//! View/Edit switch (`switch_mode_and_read`), and the row another page's action or OnValidate changed
//! (`action_beside_other_pages`, `validate_beside_other_pages`; al-runner issues 12427 and 12428). Whether that code changed
//! the row is asked of the table: the stored row before the trigger against the one after the action. Cell names (C01, S10,
//! ...) are the tests of the corpus pull request the assumption `testpage-row-reread` cites.

use super::parts::LINK_GROUP;
use super::state::RowGoneBy;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;
use al_ir::PageType;

impl Session {
    /// The reads of the row before the trigger of an action that reads rows. `true`: the row was gone and was read
    /// (`gone_row_before_action`), so the refresh after the action starts from it.
    pub(super) fn read_row_before_action(
        &mut self,
        st: &St,
        read_after_goto: bool,
        read_unread_row: bool,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_some() {
            // A GoToKey that moved a list without OnAfterGetCurrRecord: the row is read once more first
            // (corpus:"LT AI List Update Order"/Keep_Nav, corpus:"LT AI List Update Order"/Keep_Plain, corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_FindOnly, corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_Plain `R:R1002;R:R1002;A:...`; corpus:"LT QG GoToKey Next Call").
            if read_after_goto {
                self.read_after_goto_move(st, false)?;
            }
            // A later row the client reached by `Next` alone (`note_client_row_at_action`).
            if read_unread_row {
                self.populate_current(st)?;
            }
            self.sync_marked_row(st)?;
            self.populate_current(st)?;
            return Ok(false);
        }
        let gone = self.gone_row_before_action(st)?;
        if gone {
            assume(Assumption::ListValidateFilterGetRecordOnly);
            self.populate_current(st)?;
        }
        Ok(gone)
    }

    /// Whether the page stands on a row that is no longer stored while its view still holds rows, before an action: the client
    /// reads that row once more before the action, and not after it (corpus pull request 2703, "LT WR3 H3 Ws Tests":
    /// H3_noupd_delcur_middle `all=B1:A5 S(..) B1..B5 B1 A4..A1`; H3_noupd_delcur_only, no row left: `all=:S()`).
    fn gone_row_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        // A page without a repeater keeps its answer (al-runner issue 11845).
        if !self.is_list(st) || self.stored_row(&rec)?.is_some() || !self.get_record_only_cell(st)? {
            return Ok(false);
        }
        Ok(self.view_row_count(st)? > 0)
    }

    /// The refresh after that action, as after a header OnValidate that deleted the row (H3_delcur_middle): `false` when the
    /// action put the row back or left the view without rows, the caller goes on.
    pub(super) fn refresh_from_gone_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().open || !self.gone_row_before_action(st)? {
            return Ok(false);
        }
        assume(Assumption::ListValidateFilterGetRecordOnly);
        self.reread_view_after_filter(st, false, false)?;
        Ok(true)
    }

    /// The reads of an action that did not call `CurrPage.Update`, before the refresh's own (see
    /// `action_invoke`).
    pub(super) fn read_page_again(&mut self, st: &St) -> Result<(), Signal> {
        if !st.borrow().open || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(());
        }
        if !self.is_list(st) {
            return self.populate_current(st);
        }
        let key = self.row_key(&rec)?;
        // A list part with one row, without OnAfterGetCurrRecord: the row is read once more before the refresh's own read (misc/
        // corpus:"LT PnG New Record"/PartPendingNewRowSavedBeforeAction: `Part.AGR` twice after the action). More rows are not pinned.
        if st.borrow().host.is_some() && !self.declares(st, "onaftergetcurrrecord") {
            let alone = {
                self.ret_used = true;
                let after = matches!(self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(1)])?, Value::Integer(n) if n != 0);
                let mut pk = key.clone();
                self.ret_used = true;
                self.record_op(RecordOp::Get, &rec, &mut pk)?;
                self.ret_used = true;
                let before = matches!(self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(-1)])?, Value::Integer(n) if n != 0);
                let mut pk = key.clone();
                self.ret_used = true;
                self.record_op(RecordOp::Get, &rec, &mut pk)?;
                !after && !before
            };
            if alone {
                return self.populate_current(st);
            }
            return Ok(());
        }
        if self.declares(st, "onaftergetcurrrecord") && self.declares(st, "onaftergetrecord") {
            return self.read_list_again_from_row(st, &rec, &key);
        }
        if !self.stands_on_first_of_view(st, &rec, &key)?
            || self.view_row_count(st)? > 1 && self.get_record_only_rereads(st)?
        {
            return self.read_list_again_from_row(st, &rec, &key);
        }
        st.borrow_mut().landing_first = true;
        let r = self.populate_window(st);
        st.borrow_mut().landing_first = false;
        r?;
        st.borrow_mut().window.from_start = true;
        Ok(())
    }

    /// The built-in View or Edit that really changes the mode of `st`: a typed value is saved, then the page and its parts read
    /// their current row again (`TestPageRowReread`: C01 to C03, U02, D01, D03, L01, L06). A typed value whose stored row
    /// changed under the page is not saved and nothing is read (U03).
    pub(super) fn switch_mode_and_read(&mut self, st: &St, mode: PageMode) -> Result<Value, Signal> {
        // BC fails inside itself on a StandardDialog (D_Dialog*, F2, F4 to F6) and with a part of PageType Card or Worksheet
        // (`Server page is already open.`, no corpus case): the mode switches only, as before.
        let fails_as_part = |p: &St| matches!(self.page_type(p), Some(PageType::Card | PageType::Worksheet));
        if self.page_type(st) == Some(&PageType::StandardDialog)
            || st.borrow().parts.iter().any(|(_, p)| fails_as_part(p))
        {
            return self.switch_mode(st, mode);
        }
        let typed = st.borrow().dirty;
        if typed && !self.typed_row_as_read(st)? {
            return self.switch_mode(st, mode);
        }
        if typed {
            assume(Assumption::TestPageRowReread);
            self.save_row(st)?;
        }
        let v = self.switch_mode(st, mode)?;
        // A list reads itself and its parts in the content area (A_Modal_Kept, A_Open_LineChanged, A_Place_BodyCard). A FactBox
        // runs no trigger and shows no changed row (A_Place_FactLines, B1 to B6).
        let tree = if self.is_list_page(st) {
            let mut pages = vec![st.clone()];
            pages.extend(self.content_parts(st));
            pages
        } else {
            super::shown::shown_tree(st)
        };
        // A ListPart or List without rows runs its OnAfterGetCurrRecord, of the page and of its extensions, before the page
        // reads its row (DocWithoutLines_View, E_ExtOnly_Empty, E_Both_Empty, C_List, C_ListPart); a CardPart does not
        // (E_ExtCardPart_Empty, F7_PageCardPart_Empty, C_CardPart).
        for p in tree.iter().filter(|p| !Rc::ptr_eq(p, st)) {
            if p.borrow().cursor != Cursor::Row
                && self.shows_list(p)
                && self.declares_or_extended(p, "onaftergetcurrrecord")
            {
                assume(Assumption::TestPageRowReread);
                self.current_record_trigger(p, None)?;
            }
        }
        for p in tree {
            if self.read_current_row_again(&p, RowGoneBy::View)? {
                p.borrow_mut().mode_actions.note_row_read();
            }
        }
        Ok(v)
    }

    /// The parts of `st` in its content area, in the order of the controls; the others are FactBoxes.
    pub(super) fn content_parts(&self, st: &St) -> Vec<St> {
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let s = st.borrow();
        let mut parts: Vec<_> = s.parts.iter().filter(|(i, _)| !controls[*i].factbox).collect();
        parts.sort_by_key(|(i, _)| *i);
        parts.into_iter().map(|(_, p)| p.clone()).collect()
    }

    /// The only part kind the cells have beside a gone row: a ListPart on a stored source, with no `Provider` link.
    fn measured_part(&self, host: &St, part: &St) -> bool {
        let listpart = matches!(self.page_type(part), Some(PageType::Other(t)) if t == "listpart");
        let engine = self.engine();
        let provider = part.borrow().host.as_ref().is_some_and(|&(_, i)| {
            let link = page_of(&engine, host).controls[i].part_link.as_ref();
            link.is_some_and(|l| l.provider.is_some())
        });
        listpart && !provider && !self.page_rec(part).borrow().temporary
    }

    /// Whether every linked part of the list `st` finds a row under its link once the list stands on `row`.
    pub(super) fn parts_have_rows_at(&mut self, st: &St, row: &[Value]) -> Result<bool, Signal> {
        let engine = self.engine();
        let list = self.page_rec(st);
        let parts = st.borrow().parts.clone();
        let shown = std::mem::replace(&mut list.borrow_mut().fields, row.to_vec().into());
        let mut all = Ok(true);
        for (control, part) in parts {
            let Some(link) = page_of(&engine, st).controls[control].part_link.as_ref() else {
                continue;
            };
            let found = self
                .link_filters(st, control, &part, link)
                .and_then(|(filters, fields)| {
                    let probe = Rc::new(RefCell::new(self.page_rec(&part).borrow().clone()));
                    {
                        let mut p = probe.borrow_mut();
                        p.filters
                            .retain(|f| f.group != LINK_GROUP || !fields.contains(&f.field));
                        p.filters.extend(filters);
                    }
                    self.ret_used = true;
                    self.record_op(RecordOp::Count, &probe, &mut [])
                });
            all = found.map(|n| !matches!(n, Value::Integer(0)));
            if !matches!(all, Ok(true)) {
                break;
            }
        }
        list.borrow_mut().fields = shown;
        all
    }

    /// Whether the part `p` is a page of PageType List or ListPart.
    fn shows_list(&self, p: &St) -> bool {
        match self.page_type(p) {
            Some(PageType::List) => true,
            Some(PageType::Other(t)) => t == "listpart",
            _ => false,
        }
    }

    /// Runs action `idx` of `st` as `action_invoke` does. The typed value of another page the test opened is saved first (U04,
    /// U05, L10). After it, each other page whose current row the action's code changed reads that row again (S10 to S13, F03 to
    /// F07, F13 to F15, D05, D06).
    pub(super) fn action_beside_other_pages(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        self.save_typed_beside_action(st)?;
        let left_without_row = self.read_left_row_before_action(st)?;
        self.pages.rows_beside_action.push(Vec::new());
        let r = self.action_invoke(st, idx);
        let rows = self.pages.rows_beside_action.pop().unwrap_or_default();
        let v = r?;
        if let Some(by) = left_without_row {
            self.find_row_after_action(st, by)?;
        }
        self.read_changed_rows(rows)?;
        Ok(v)
    }

    /// The trigger of the running action of `st` starts, after the client's own save, which does not count (S08, S09, S16).
    pub(super) fn note_rows_beside_action(&mut self, st: &St) -> Result<(), Signal> {
        let rows = self.rows_of_other_pages(st)?;
        if let Some(noted) = self.pages.rows_beside_action.last_mut() {
            *noted = rows;
        }
        Ok(())
    }

    /// The trigger failed: what other pages show then is not measured.
    pub(super) fn forget_rows_beside_action(&mut self) {
        if let Some(noted) = self.pages.rows_beside_action.last_mut() {
            noted.clear();
        }
    }

    /// `validate`, the OnValidate of a control of `st` or of the table field it shows; other pages whose row it changed read it
    /// again at its end (F11, TableOnValidateWrites), also when `st` is a modal page in its handler (ModalPageOfActionWrites).
    pub(super) fn validate_beside_other_pages<T>(
        &mut self,
        st: &St,
        validate: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let rows = self.rows_of_other_pages(st)?;
        let v = validate(self)?;
        self.read_changed_rows(rows)?;
        Ok(v)
    }

    /// The pages the running test method opened, itself or through Trap(), and holds open in a variable, and the pages of the
    /// PageHandlers that run now (PageHandlerCard_WriterInside), beside the one `st` belongs to; none when `st` belongs to no
    /// such page and to no modal page. A page an earlier test left open is not read, a modal page keeps the row it showed.
    fn other_test_pages(&self, st: &St) -> Vec<St> {
        let root = super::shown::shown_root(st);
        let this_method = self.pages.test_methods_started;
        let in_handler = |p: &St| self.pages.pages_in_handler.iter().any(|h| h.as_ptr() == Rc::as_ptr(p));
        let test_opened = |p: &St| {
            let s = p.borrow();
            let by_test = (s.opened_by_test || s.caught_by_trap) && s.opened_in_test_method == this_method;
            let candidate = s.open && !s.modal && s.host.is_none() && s.running_action.is_none();
            drop(s);
            candidate && (in_handler(p) || by_test && crate::page_held_bindings::page_outside_refs(p) > 1)
        };
        let measured_root = {
            let r = root.borrow();
            r.opened_by_test || r.modal || r.caught_by_trap || in_handler(&root)
        };
        if !measured_root {
            return Vec::new();
        }
        let mut others: Vec<St> = Vec::new();
        for page in self.events.pages_with_instance.iter().chain(&self.pages.trap_adopted) {
            let Some(p) = page.upgrade() else { continue };
            if !Rc::ptr_eq(&p, &root) && !others.iter().any(|o| Rc::ptr_eq(o, &p)) && test_opened(&p) {
                others.push(p);
            }
        }
        others
    }

    /// Whether `st` stands on a row it can read again: not the new line, not a typed value, not a temporary source (T02).
    fn shows_table_row(&self, st: &St) -> bool {
        let s = st.borrow();
        s.open && s.cursor == Cursor::Row && !s.draft && !s.dirty && self.has_source(st) && {
            drop(s);
            !self.page_rec(st).borrow().temporary
        }
    }

    fn rows_of_other_pages(&mut self, st: &St) -> Result<Vec<ShownStoredRow>, Signal> {
        let mut rows = Vec::new();
        for root in self.other_test_pages(st) {
            for page in super::shown::shown_tree(&root) {
                if self.shows_table_row(&page)
                    && let Some(stored) = self.stored_row(&self.page_rec(&page))?
                {
                    rows.push(ShownStoredRow { page, stored });
                }
            }
        }
        Ok(rows)
    }

    /// Each page of `rows` whose stored row is another one now reads it again. An unchanged row (F01, F02, F08, F09) is left. A
    /// Card follows a renamed row (RowRenamed) and closes when its row was deleted (RowDeleted); a list or part stays as it was.
    fn read_changed_rows(&mut self, rows: Vec<ShownStoredRow>) -> Result<(), Signal> {
        for ShownStoredRow { page, stored } in rows {
            if !self.shows_table_row(&page) {
                continue;
            }
            let rec = self.page_rec(&page);
            let now = self.stored_row(&rec)?;
            // The key of a deleted row, inserted again, is another row (Reinsert_SameKey); a list or part keeps what it showed.
            let same_row = match &now {
                Some(now) => self.same_system_id(&rec, &stored, now)?,
                None => false,
            };
            if let (Some(now), true) = (now, same_row) {
                if self.same_stored_fields(&rec, &stored, &now)? {
                    continue;
                }
                assume(Assumption::TestPageRowReread);
                // A page action that runs around this code read the row before it: that one does not read it once more.
                for noted in self.pages.rows_beside_action.iter_mut().flatten() {
                    if Rc::ptr_eq(&noted.page, &page) {
                        noted.stored = now.clone();
                    }
                }
                self.read_current_row_again(&page, RowGoneBy::OtherPage)?;
            } else if self.closes_without_row(&page) {
                assume(Assumption::TestPageRowReread);
                match self.renamed_row(&rec, &stored)? {
                    Some(row) => {
                        rec.borrow_mut().fields = row.into();
                        self.populate_current(&page)?;
                        self.read_current_row_again(&page, RowGoneBy::OtherPage)?;
                    }
                    None => self.close_without_row(&page, RowGoneBy::OtherPage)?,
                }
            }
        }
        Ok(())
    }

    /// Where the fields of the table of `rec` hold the SystemId.
    fn system_id_field(&mut self, rec: &Rec) -> Result<Option<usize>, Signal> {
        let table = self.table(rec)?;
        Ok(table.fields.iter().position(|f| f.id == crate::hostvalues::SYSTEM_ID))
    }

    /// Whether the stored rows `a` and `b` of one key are one row: the same SystemId, or a table without one.
    fn same_system_id(&mut self, rec: &Rec, a: &[Value], b: &[Value]) -> Result<bool, Signal> {
        Ok(match self.system_id_field(rec)? {
            Some(id) => Self::same_values(&a[id..=id], &b[id..=id]),
            None => true,
        })
    }

    /// The row `stored` was, under the key it has now, found by its SystemId; `None` when it was deleted.
    fn renamed_row(&mut self, rec: &Rec, stored: &[Value]) -> Result<Option<Vec<Value>>, Signal> {
        let Some(id) = self.system_id_field(rec)? else {
            return Ok(None);
        };
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().filters.clear();
        self.ret_used = true;
        Ok(
            match self.record_op(RecordOp::GetBySystemId, &probe, &mut [stored[id].clone()])? {
                Value::Boolean(true) => Some(probe.borrow().fields.to_vec()),
                _ => None,
            },
        )
    }

    /// Whether `st` is a page BC closes when the row it reads again is not in its view: not a part, no repeater. A list moves to
    /// another row instead (List_RowLeavesTestFilter), which is not served: it keeps the row it showed.
    fn closes_without_row(&self, st: &St) -> bool {
        st.borrow().host.is_none() && !self.is_list(st)
    }

    /// Whether the row `st` stands on is stored and passes the filters of the page's view.
    pub(super) fn page_row_in_view(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        Ok(self.row_in_view(&rec, &key)?.is_some())
    }

    /// Whether the page or one of its extensions declares trigger `name` (lower case).
    fn declares_or_extended(&self, st: &St, name: &str) -> bool {
        let engine = self.engine();
        self.declares(st, name) || page_of(&engine, st).ext_triggers.iter().any(|(n, ..)| n == name)
    }

    /// Whether the stored row of `st` is still the one the page read.
    fn typed_row_as_read(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let read = self.page_xrec_fields(st);
        match self.stored_row(&rec)? {
            Some(stored) => self.same_stored_fields(&rec, &read, &stored),
            None => Ok(false),
        }
    }

    /// Whether the save of `page` runs only modify code the cells measured (A0 to A8, CO_E01, CO_E10): the page's own
    /// OnModifyRecord, the table's OnModify, and triggers of page and table extensions and subscribers of the table's modify events
    /// and of the page's OnModifyRecordEvent (D_Card_Subscriber, D_List_Subscriber) that belong to the table's app. Global and
    /// database trigger subscribers of any app ran in every cell. Not measured: a hook of another app, one that is not compiled, a
    /// report run `modify_code_reports_measured` does not list.
    fn measured_modify_code(&self, page: &St) -> bool {
        let engine = self.engine();
        let (events, objects) = (&engine.events, &engine.program.objects);
        let object = page.borrow().object as usize;
        let table = self.page_rec(page).borrow().table as usize;
        let app = objects[table].app;
        let hooks_of_app = |object: usize, event: &str| {
            let key = (object, event.to_string());
            !events.missing.contains_key(&key)
                && events
                    .subscribers
                    .get(&key)
                    .is_none_or(|subs| subs.iter().all(|s| objects[s.object].app == app))
        };
        let extension_of_other_app = page_of(&engine, page)
            .ext_triggers
            .iter()
            .any(|(n, ext, _)| n == "onmodifyrecord" && objects[*ext].app != app);
        !extension_of_other_app
            && hooks_of_app(object, "onmodifyrecordevent")
            && hooks_of_app(table, "onbeforemodifyevent")
            && hooks_of_app(table, "onaftermodifyevent")
            && crate::table_facts::extensions_of(&engine.program, table)
                .iter()
                .filter(|&&ext| objects[ext].app != app)
                .all(|&ext| !(objects[ext].routines.iter()).any(super::modify_code_reports::is_modify_trigger))
            && self.modify_code_reports_measured(page)
    }

    /// Before an action of `st`: the typed value of another page is saved, and `st` reads its row again when that changed it.
    /// The page's OnModifyRecord runs with it (Typed_OnModifyRecord_OtherAction), and so does the table's modify code
    /// (`measured_modify_code`).
    fn save_typed_beside_action(&mut self, st: &St) -> Result<(), Signal> {
        for page in self.other_test_pages(st) {
            if !page.borrow().dirty
                || page.borrow().save_failed
                || page.borrow().save_failed_beside_action
                || !self.has_source(&page)
                || self.page_rec(&page).borrow().temporary
            {
                continue;
            }
            if !self.measured_modify_code(&page) || !self.typed_row_as_read(&page)? {
                continue;
            }
            let own = if self.shows_table_row(st) {
                self.stored_row(&self.page_rec(st))?
            } else {
                None
            };
            assume(Assumption::TestPageRowReread);
            self.save_beside_action(&page)?;
            if let Some(stored) = own {
                self.read_changed_rows(vec![ShownStoredRow {
                    page: st.clone(),
                    stored,
                }])?;
            }
        }
        Ok(())
    }

    /// The save of `save_typed_beside_action` (assumption `testpage-row-reread`). An AL error of the modify code raises
    /// nothing: the action runs and the typed value stays shown (cells H_TableModify_Card to H_ExtAfter_List). With an Error text, the page counts one validation error
    /// and the edit is not saved again. A TestField error (one validation error) and Error('') (none) leave the edit for the
    /// close, and the next action does not save it (H_TestField_Card, H_EmptyError_Card). Every other error is held as Error() is
    /// (cells CO_, LO_ and DO_), also the one of a UI handler that fails or is missing: the test passes (G_CO_MsgNone, G_CO_MsgErr).
    /// An OnModifyRecordEvent subscriber of the page raises as the table's modify code does (M01CardError to M06ListErrorEmpty).
    fn save_beside_action(&mut self, page: &St) -> Result<(), Signal> {
        page.borrow_mut().save_before_action_depth = Some(self.frames.len());
        let running = self.beside_action();
        let outer = std::mem::replace(&mut self.pages.beside_action, Some(running));
        let saved = self.save_row(page);
        let beside = std::mem::replace(&mut self.pages.beside_action, outer);
        page.borrow_mut().save_before_action_depth = None;
        if beside.is_some_and(|b| b.unmeasured_answer) {
            return unsupported(
                "a report handler in the modify code of a save before another page's action that does anything but cancel the \
                 request page or take the run (not pinned)",
            );
        }
        let e = match saved {
            Err(Signal::Error(e)) => e,
            other => return other,
        };
        // A report run no cell measures, in code `modify_code_reports_measured` does not see (`stopped_before_any_write`): the edit
        // waits for its next save, as it does where nothing is saved beside the action.
        if self.stopped_before_any_write(&e.code) {
            {
                let mut s = page.borrow_mut();
                (s.dirty, s.save_failed_beside_action) = (true, true);
            }
            self.clear_trigger_origin();
            return Ok(());
        }
        let silent = e.message.is_empty();
        let left_for_close = silent || e.code == "TestField";
        {
            let mut s = page.borrow_mut();
            s.dirty = left_for_close;
            s.save_failed_beside_action = left_for_close;
            if !silent {
                s.errors.push((usize::MAX, e.message.clone()));
            }
        }
        self.hold_error(*e)
    }

    /// The current row of `st`, read again: OnFindRecord(`=`), OnAfterGetRecord, OnAfterGetCurrRecord. A read nobody can see (no
    /// row trigger, the same values) carries no assumption. The row is looked for in the page's view as a row just handed in,
    /// so one its own code moved out of a filter is not found. A Card whose row is not found closes, and one whose OnFindRecord
    /// answers another row reads that row and closes (OnFindRecordMoves, View_OnFindRecordMoves). `false`: no row was read.
    fn read_current_row_again(&mut self, st: &St, by: RowGoneBy) -> Result<bool, Signal> {
        let readable = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft && !s.dirty
        };
        if !readable || !self.has_source(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let closes = self.closes_without_row(st);
        let stored = self.stored_row(&rec)?;
        if !closes && (stored.is_none() || !self.page_row_in_view(st)?) {
            return Ok(false);
        }
        let before = rec.borrow().fields.to_vec();
        let asked = self.row_key(&rec)?;
        rec.borrow_mut().position = None;
        let found = self.nav_find(st, "=")?;
        let key = self.row_key(&rec)?;
        let same_row = Self::same_key(&asked, &key);
        if !closes && !(found && same_row) {
            if found && st.borrow().host.is_none() && self.is_list_page(st) {
                assume(Assumption::TestPageRowReread);
                self.move_list_to_found_row(st)?;
                return Ok(true);
            }
            rec.borrow_mut().fields = before.into();
            return Ok(false);
        }
        if found {
            self.populate_current(st)?;
            self.current_record_trigger(st, None)?;
        }
        // A row only the page's memory holds stays shown while OnFindRecord finds it (D_CardFind_View, D_CardFindFill_Edit).
        if found && same_row && stored.is_none() && self.declares(st, "onfindrecord") {
            assume(Assumption::TestPageRowReread);
            self.shown_refresh(st);
            return Ok(true);
        }
        let (true, true, Some(stored)) = (found, same_row, stored) else {
            assume(Assumption::TestPageRowReread);
            self.close_without_row(st, by)?;
            return Ok(false);
        };
        let shown = rec.borrow().fields.to_vec();
        let row_code = ["onfindrecord", "onaftergetrecord", "onaftergetcurrrecord"]
            .iter()
            .any(|t| self.declares(st, t))
            || !self.unextended_unsubscribed(st);
        if row_code || !Self::same_values(&before, &shown) {
            assume(Assumption::TestPageRowReread);
        }
        if let Some(w) = st.borrow_mut().window.iter_mut().find(|w| Self::same_key(&w.key, &key)) {
            w.stored = stored;
            w.shown = shown;
        }
        self.shown_refresh(st);
        Ok(true)
    }

    /// The OnFindRecord of the list `st` answered another row than the one it showed: the list moves there, reads it, and looks
    /// for it and reads it once more (List_JumpOnEquals, List_JumpOnEquals_View).
    fn move_list_to_found_row(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        self.populate_current(st)?;
        self.current_record_trigger(st, None)?;
        rec.borrow_mut().position = None;
        if self.nav_find(st, "=")? {
            self.populate_current(st)?;
            self.current_record_trigger(st, None)?;
        }
        self.list_settled_on_row(st)
    }

    /// The row a list moves to when the one it stands on is gone: the one before it in the view (A_Middle_Deleted,
    /// A_Middle_Filtered), of the first row the one after it (A_Modal_Deleted, A_Modal_Filtered); `None` when the view has
    /// neither.
    pub(super) fn row_beside_gone_row(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        for direction in ["<", ">"] {
            let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
            probe.borrow_mut().position = None;
            self.ret_used = true;
            let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text(direction.into())])?;
            if matches!(found, Value::Boolean(true)) {
                let row = probe.borrow().fields.to_vec();
                return Ok(Some(row));
            }
        }
        Ok(None)
    }

    /// The content parts of the list `st`, whose row is gone, and what each finds under its old link. `None`: BC does something
    /// else for one of them, or it is not measured.
    pub(super) fn parts_beside_gone_row(&mut self, st: &St) -> Result<Option<PartsOfGoneRow>, Signal> {
        let content = self.content_parts(st);
        let alone = content.len() == 1;
        let only_content = {
            let s = st.borrow();
            s.parts.len() == content.len() && s.hidden_parts.is_empty()
        };
        let list = self.page_rec(st);
        let (list_table, list_key) = (list.borrow().table, self.row_key(&list)?);
        let list_row_stored = self.stored_row(&list)?.is_some();
        let mut on_list_table = 0;
        let mut parts = Vec::new();
        for part in content {
            let typed = {
                let s = part.borrow();
                s.draft || s.dirty
            };
            if typed || self.declares(&part, "onfindrecord") {
                return Ok(None);
            }
            if !self.measured_part(st, &part) {
                return Ok(None);
            }
            let old_link = if self.page_row_in_view(&part)? {
                OldLink::Row
            } else if self.shows_list(&part) && self.view_row_count(&part)? == 0 {
                OldLink::NoRow
            } else {
                return Ok(None);
            };
            let linked = self.part_is_linked(st, &part);
            let rec = self.page_rec(&part);
            let served = if rec.borrow().table == list_table {
                on_list_table += 1;
                // The part stands on the list's gone row (LinkNoV, LinkGrpV). Without a link it reads other rows (UnlinkedOnRowV,
                // UnlinkedOtherRowV, TwoUnlinkedFirstV), and so does the list when the row only left the view (OutLinkNoV).
                linked
                    && only_content
                    && old_link == OldLink::NoRow
                    && !list_row_stored
                    && Self::same_key(&self.row_key(&rec)?, &list_key)
            } else {
                // Without a link the part reads its row and does not move (LinesFreeOnRowV); one whose row is gone moves
                // (LinesFreeOnRowNoLinesV).
                linked || alone && old_link == OldLink::Row
            };
            if !served {
                return Ok(None);
            }
            parts.push((part, old_link));
        }
        Ok(Some(PartsOfGoneRow { parts, on_list_table }))
    }

    /// The list `st` whose row is gone moves to `row` and reads it twice, with one OnAfterGetCurrRecord (C_List_View_Deleted,
    /// C_List_Edit_OutOfView). Then every content part, in page order, reads its old link: the row it shows (A_Middle_Deleted,
    /// V4Mid), or without a row OnAfterGetCurrRecord on a blank Rec when the list goes to edit (NoLines4E) and nothing when it goes
    /// to view (NoLines4V). Then every part, in page order, follows the list as on any move (V4Mid, MixRevE). Last the list reads its
    /// row once more per part on its own table (G01MiddleGone2PartsView to G05MiddleGone1PartView, G10LastDeleted3PartsEdit, MixV).
    pub(super) fn move_list_from_gone_row(
        &mut self,
        st: &St,
        row: Vec<Value>,
        parts: PartsOfGoneRow,
        edit: bool,
    ) -> Result<(), Signal> {
        assume(Assumption::TestPageRowReread);
        let rec = self.page_rec(st);
        {
            let mut r = rec.borrow_mut();
            r.fields = row.into();
            r.position = None;
        }
        self.populate_current(st)?;
        self.populate_current(st)?;
        self.current_record_trigger(st, None)?;
        self.list_settled_on_row(st)?;
        for (part, old_link) in &parts.parts {
            match old_link {
                OldLink::Row => {
                    self.read_current_row_again(part, RowGoneBy::View)?;
                }
                OldLink::NoRow if edit => self.empty_view_trigger(part)?,
                OldLink::NoRow => {}
            }
        }
        let outer = std::mem::replace(&mut self.pages.leaving_gone_row, true);
        let moved = self.sync_parts_after_move(st, false);
        self.pages.leaving_gone_row = outer;
        moved?;
        for _ in 0..parts.on_list_table {
            self.populate_current(st)?;
            self.current_record_trigger(st, None)?;
        }
        if parts.on_list_table > 0 {
            self.shown_refresh(st);
        }
        Ok(())
    }

    /// OnAfterGetCurrRecord of a part whose view has no row: Rec is blank but for the key fields its link sets (LinkGrpE: a link
    /// on another field leaves the key blank; LinkNoE, NoLines1E).
    fn empty_view_trigger(&mut self, part: &St) -> Result<(), Signal> {
        let rec = self.page_rec(part);
        let blank = self.initial_fields(rec.borrow().table as usize);
        rec.borrow_mut().fields = blank;
        self.stamp_from_filters(part, false)?;
        self.current_record_trigger(part, None)
    }

    fn list_settled_on_row(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let first = self.stands_on_first_of_view(st, &rec, &key)?;
        self.window_at_settled_row(st, &rec, first)?;
        self.shown_refresh(st);
        Ok(())
    }
}

/// What a content part finds under its link to the list's gone row (`Session::parts_beside_gone_row`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum OldLink {
    /// The row the part shows.
    Row,
    /// No row, the part's own row is gone too.
    NoRow,
}

/// The content parts of a list whose row is gone, in page order.
pub(super) struct PartsOfGoneRow {
    parts: Vec<(St, OldLink)>,
    /// How many of them show the list's own table.
    on_list_table: usize,
}

/// A page and the stored row it stood on.
pub(crate) struct ShownStoredRow {
    page: St,
    stored: Vec<Value>,
}
