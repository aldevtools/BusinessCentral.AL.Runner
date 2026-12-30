//! What a page does after a No vetoed the insert that a SetValue outside the key makes (DelayedInsert off, no row with the
//! key stored): corpus PR 3020, the `VetoedWrite*` cells, whoever says the No. How the page was opened decides which later
//! calls are measured (`Route`); an OnValidate of the written control runs between the No and the error
//! (PageTriggerAnswerValidate.al), and a refused key fails the next write (`set_value_after_refused_key`).
//!
//! The SetValue raises the filtered-view error and the page keeps the typed row as an edit of a row that is not stored.
//! The call that leaves it runs OnModifyRecord and the table's OnModify, and the write finds no row. After OpenNew:
//!
//! | call | Card | List | ListPart |
//! |---|---|---|---|
//! | Close | closes, unhandled message | error, stays open | error, stays open |
//! | an action, New, GoToKey, Next | unhandled message, row kept | silent, answers No, row dropped | as List |
//! | Previous | unhandled message, row kept | answers No, no save, row kept | silent, answers No, row dropped |
//! | OK | unhandled message, stays open | silent, stays open | silent, stays open |
//!
//! An action does not run, and no Close here runs OnClosePage. Every other call than a field read is refused.
//!
//! Entry points: `hold_vetoed_insert` (from the draft's insert) and `answer_after_vetoed_insert` (from a page call and a
//! control call).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The page type the new row belongs to, one column of the table above.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Column {
    Card,
    List,
    Part,
}

/// Where the page stands after the veto.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Step {
    /// The typed row waits for the call that leaves it.
    Kept,
    /// The row was dropped: Close closes without an error.
    Dropped,
    /// An OnValidate refused the value: the page shows the row without it, and Close closes without an error.
    Refused,
    /// The OnValidate of the key refused its value, so the write outside the key failed before any insert: Close closes
    /// without an error, and every other call than a field read goes on as if that write had not been made.
    KeyRefused,
    /// No later call but a field read is measured.
    Ended,
}

/// The state of a page tree whose new row was vetoed at a write (on the root, `PageState::vetoed_insert`).
#[derive(Debug, Clone)]
pub struct VetoedInsert {
    column: Column,
    step: Step,
    /// The part that holds the row; `None` for the page itself.
    part: Option<St>,
    /// The typed row. The page shows it after each of the errors, which would else undo the SetValue.
    typed: Vec<Value>,
    /// The insert ran before the SetValue stored its value: `typed` is taken again after the write.
    awaits_value: bool,
    route: Route,
    /// The veto and the write's error are pinned (`ext_insert_veto_pinned`): so is the end of the scope that follows them.
    pinned: bool,
}

/// How the page with the vetoed new row was opened: it decides which later calls are measured.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Route {
    /// The test's OpenNew (or any open of the host, for a part): the table of the module header.
    OpenNew,
    /// The test's OpenEdit and New on a list: Close raises once, and a SetValue outside the key is silent.
    EditNew,
    /// The test's OpenNew on a list with a temporary source: Close only.
    TemporaryList,
    /// `RunModal()` on a Page variable (a list) or `Page.Run(Id)`, New in the handler: the handler's end only.
    Handler,
    /// As `Handler`, modal in LookupMode: the veto is silent and nothing is kept.
    Lookup,
}

/// What `hold_vetoed_insert` found.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Held {
    /// The page keeps the row: the SetValue raises the filtered-view error.
    Raises,
    /// The SetValue raises nothing and the row is not stored.
    Silent,
    /// Not a measured page.
    Unmeasured,
}

impl Session {
    /// Whether the insert a SetValue on `st` just made was vetoed and held: its error waits until the value is written.
    pub(super) fn vetoed_insert_awaits_value(st: &St) -> bool {
        let root = Self::tree_root(st).0;
        let r = root.borrow();
        r.vetoed_insert.as_ref().is_some_and(|v| v.awaits_value)
    }

    /// A SetValue on the kept row ended (`written`: without an error). The page keeps the row with the stored value (the
    /// shown value and OnModifyRecord's Rec in the `VetoedWrite*` cells). When an OnValidate raised, the value is gone and the
    /// page closes cleanly (corpus PR 3020, PageTriggerAnswerValidate.al).
    pub(super) fn vetoed_insert_value_written(&mut self, st: &St, written: bool) {
        let root = Self::tree_root(st).0;
        if !matches!(&root.borrow().vetoed_insert, Some(v) if v.step == Step::Kept) {
            return;
        }
        if matches!(&root.borrow().vetoed_insert, Some(v) if v.route == Route::Lookup) {
            let mut r = root.borrow_mut();
            r.vetoed_insert = None;
            r.dirty = false;
            return;
        }
        let typed = self.page_rec(st).borrow().fields.to_vec();
        if let Some(v) = &mut root.borrow_mut().vetoed_insert {
            if written {
                v.typed = typed;
            } else {
                // Only the refused value of the vetoed write itself is measured.
                v.step = if v.awaits_value { Step::Refused } else { Step::Ended };
            }
            v.awaits_value = false;
        }
    }

    /// Control `idx` shows the Integer key of the new row of a page on which a refused key is measured (corpus PR 3020,
    /// PageTriggerAnswerValidate.al, the `*IdError` cells): a Card or List opened with OpenNew, or a ListPart after `New()`
    /// on a host opened with OpenEdit, with an OnInsertRecord, which does not run.
    fn refused_key_measured(&self, st: &St, idx: usize) -> bool {
        let root = Self::tree_root(st).0;
        let opened = if Rc::ptr_eq(st, &root) {
            root.borrow().opened_in() == PageMode::New
        } else {
            root.borrow().opened_in() == PageMode::Edit && st.borrow().draft_from_new
        };
        opened && self.new_row_of_test_page(st, &root) && self.draft_integer_key(st, idx)
    }

    /// The TestValidation error for the `message` the OnValidate behind control `idx` raised, with the Refresh `hint`: a Card
    /// adds none to the refused key of its new row (`CardCtlIdError`, `CardTabIdError`).
    pub(super) fn onvalidate_refusal(
        &self,
        st: &St,
        idx: usize,
        message: &str,
        mut hint: &str,
        frame: super::validation_text::ValidationFrame<'_>,
    ) -> Signal {
        if !hint.is_empty() && self.refused_key_measured(st, idx) {
            assume(Assumption::PageTriggerAnswerStartsYes);
            hint = "";
        }
        let (engine, message) = (self.engine(), message.to_string());
        super::validation_text::validation_signal(&engine, st, idx, message, hint, "TestValidation", frame)
    }

    /// The error of a SetValue of control `idx`, outside the key, right after an OnValidate of the key refused its value:
    /// the page raises it before OnInsertRecord and keeps the row without both values (cells as `refused_key_measured`).
    /// `None`: the write goes its usual way.
    pub(super) fn set_value_after_refused_key(&mut self, st: &St, idx: usize) -> Option<Signal> {
        if !self.has_source(st) || !st.borrow().draft {
            return None;
        }
        let root = Self::tree_root(st).0;
        let key = {
            let r = root.borrow();
            let [earlier @ .., key, running] = r.tree_calls.as_slice() else {
                return None;
            };
            let measured = !r.tree_calls_unknown
                && key.failed
                && key.part == running.part
                && running.call == TestCall::Write(idx)
                && earlier.iter().all(|c| !c.failed && !c.no);
            match key.call {
                TestCall::Write(k) if measured => k,
                _ => return None,
            }
        };
        let by_trigger = st.borrow().trigger_errors.iter().any(|(i, _)| *i == key);
        if !by_trigger || !self.control_outside_key(st, idx) || !self.refused_key_measured(st, key) {
            return None;
        }
        assume(Assumption::PageTriggerAnswerStartsYes);
        let hosted = !Rc::ptr_eq(&root, st);
        let column = match (hosted, self.is_list(st)) {
            (true, _) => Column::Part,
            (false, true) => Column::List,
            (false, false) => Column::Card,
        };
        root.borrow_mut().vetoed_insert = Some(VetoedInsert {
            column,
            step: Step::KeyRefused,
            part: hosted.then(|| st.clone()),
            typed: self.page_rec(st).borrow().fields.to_vec(),
            awaits_value: false,
            route: Route::OpenNew,
            pinned: false,
        });
        let name = page_of(&self.engine(), st).controls[idx].name.clone();
        Some(super::dirty_step::key_fields_not_valid(&name, false))
    }

    /// How the page `root` with the new row came to be, when it is measured; `None` for every other page.
    pub(super) fn vetoed_insert_route(root: &St, column: Column, temporary: bool) -> Option<Route> {
        use super::page_run_close::PageRunCall::StaticWithoutRecord;
        let r = root.borrow();
        if temporary {
            let open_new = r.opened_by_test && !r.modal && !r.lookup && r.mode == PageMode::New;
            return (open_new && column == Column::List).then_some(Route::TemporaryList);
        }
        if r.opened_by_test && !r.modal && !r.lookup {
            return match r.mode {
                PageMode::New => Some(Route::OpenNew),
                _ if column == Column::Part => Some(Route::OpenNew),
                PageMode::Edit if column == Column::List && r.draft_from_new => Some(Route::EditNew),
                _ => None,
            };
        }
        if r.opened_by_test || r.caught_by_trap || !r.draft_from_new {
            return None;
        }
        let variable = r.modal && r.modal_run == ModalRun::Variable && column == Column::List;
        let run = !r.modal && r.page_run.as_ref().is_some_and(|p| p.call() == StaticWithoutRecord);
        match (r.lookup, r.lookup_kind) {
            (true, LookupKind::Variable) if variable => Some(Route::Lookup),
            (false, _) if variable || run && column != Column::Part => Some(Route::Handler),
            _ => None,
        }
    }

    /// Keeps the new row of `st` that a No just vetoed at a write, when the page is one of the measured columns and routes.
    pub(super) fn hold_vetoed_insert(&mut self, st: &St, rec: &Rec) -> Result<Held, Signal> {
        let root = Self::tree_root(st).0;
        let hosted = !Rc::ptr_eq(&root, st);
        let unmeasured = self.pages.unmeasured_save || self.pages.unmeasured_answers.no;
        let Some(column) = self.measured_column(st).filter(|_| !unmeasured) else {
            return Ok(Held::Unmeasured);
        };
        let Some(route) = Self::vetoed_insert_route(&root, column, rec.borrow().temporary) else {
            if !self.temporary_card_write(st) || self.stored_row(rec)?.is_some() {
                return Ok(Held::Unmeasured);
            }
            // The write raises. What the page holds afterwards is not measured: every later call on it, Close too, is refused.
            let mut s = st.borrow_mut();
            s.unpinned_state =
                Some("a page after its OnInsertRecord vetoed the insert of a SetValue (not pinned)".into());
            s.unpinned_close = true;
            return Ok(Held::Raises);
        };
        if self.stored_row(rec)?.is_some() {
            return Ok(Held::Unmeasured);
        }
        if route == Route::Lookup {
            if !self.only_own_exit() {
                assume(Assumption::PageTriggerAnswerStartsYes);
            }
            // `vetoed_insert_value_written` ends this state: OK does not insert the row again (cells LookupOwn, LookupExt).
            root.borrow_mut().vetoed_insert = Some(VetoedInsert {
                column,
                step: Step::Kept,
                part: None,
                typed: Vec::new(),
                awaits_value: false,
                route,
                pinned: false,
            });
            return Ok(Held::Silent);
        }
        // The error of the write alone is pinned in two cells; every later call passes the assumption in
        // `answer_after_vetoed_insert`.
        let pinned = route == Route::EditNew && self.ext_insert_veto_pinned(st);
        if !pinned && !self.insert_veto_pinned(st)? {
            assume(Assumption::PageTriggerAnswerStartsYes);
        }
        let key = self.row_key(rec)?;
        {
            let mut s = st.borrow_mut();
            s.draft = false;
            s.dirty = true;
            s.cursor = Cursor::Row;
            s.insert_vetoed_by_ext = Some(key);
        }
        root.borrow_mut().vetoed_insert = Some(VetoedInsert {
            column,
            step: Step::Kept,
            part: hosted.then(|| st.clone()),
            typed: rec.borrow().fields.to_vec(),
            awaits_value: true,
            route,
            pinned,
        });
        if route != Route::Handler && !self.pages.scope_unpinned.iter().any(|p| Rc::ptr_eq(p, &root)) {
            self.pages.scope_unpinned.push(root);
        }
        Ok(Held::Raises)
    }

    /// The handler of page `st` ended with the error of the vetoed insert: the platform saves the kept row, which fails, and
    /// closes the page without OnClosePage; the handler's error stays. `false`: the page has no such row.
    pub(super) fn close_vetoed_insert_after_handler(&mut self, st: &St, e: &Signal) -> Result<bool, Signal> {
        if !matches!(e, Signal::Error(e) if e.code == "TestValidation") {
            self.refuse_vetoed_insert_left_open(st)?;
        }
        let kept = matches!(&st.borrow().vetoed_insert, Some(v) if v.route == Route::Handler && v.step == Step::Kept);
        if kept {
            assume(Assumption::PageTriggerAnswerStartsYes);
            self.save_vetoed_insert(st)?;
            self.end_vetoed_insert(st);
        }
        Ok(kept)
    }

    /// The handler of page `st` ended in another way than with the error of the vetoed insert.
    pub(super) fn refuse_vetoed_insert_left_open(&self, st: &St) -> Result<(), Signal> {
        match &st.borrow().vetoed_insert {
            Some(v) if v.route == Route::Handler => unsupported(
                "a handler caught the error of a SetValue whose insert OnInsertRecord vetoed, and ended (not pinned)",
            ),
            _ => Ok(()),
        }
    }

    /// The last variable of a tree with a vetoed new row goes out of scope while the error of the write ends its routine: the
    /// tree closes as at Close, and its error takes the place of the first one. `None`: the routine's outcome stays.
    pub(super) fn vetoed_insert_scope_end(&mut self, root: &St, outcome: &Result<(), Signal>) -> Option<Signal> {
        let v = root.borrow().vetoed_insert.clone()?;
        let by_write = matches!(outcome, Err(Signal::Error(e)) if e.code == "TestValidation");
        if v.step != Step::Kept || !by_write {
            return None;
        }
        // Pinned: `try|text`, `try|code` and `log` of corpus:"LT UE Trigger Tests"/NewRow_FirstExtensionAnswersFalse.
        if !v.pinned {
            assume(Assumption::PageTriggerAnswerStartsYes);
        }
        // No cell ends the scope of a part or of a temporary source.
        if v.column == Column::Part || v.route == Route::TemporaryList {
            return Some(Signal::unsupported(
                "a TestPage goes out of scope after OnInsertRecord of a part or temporary list vetoed the insert of a SetValue (not pinned)",
            ));
        }
        // The client saves the row, as at a Close inside a TryFunction.
        let failed = match self.outside_used_tries(|s| s.save_vetoed_insert(root)) {
            Ok(text) => text,
            Err(e) => return Some(e),
        };
        self.end_vetoed_insert(root);
        Some(match v.column {
            Column::Card => self.not_available(),
            _ => error_code(&failed, "DB:RecordNotFound"),
        })
    }

    /// What call `m` answers on a page that shows a row whose write failed: this module's, or a swallowed save's
    /// (`part_save_swallowed.rs`). `None`: the call goes its usual way.
    pub(super) fn answer_after_lost_row(
        &mut self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        args: &[Value],
    ) -> Result<Option<Value>, Signal> {
        self.refuse_after_shown_edit(st, m, args.is_empty())?;
        self.refuse_after_preset_save(st, m)?;
        match self.answer_after_vetoed_insert(st, m, target, args.is_empty())? {
            Some(v) => Ok(Some(v)),
            None => self.answer_after_swallowed_part_save(st, m, target, args),
        }
    }

    /// What call `m` on `st` (on `target` of it, or on the page itself) does while the tree has a vetoed new row (module
    /// header). `None`: the page has none, or the call reads a field.
    fn answer_after_vetoed_insert(
        &mut self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        reads: bool,
    ) -> Result<Option<Value>, Signal> {
        use PageMethod::*;
        let root = Self::tree_root(st).0;
        let Some(VetoedInsert {
            column,
            step,
            part,
            typed,
            route,
            ..
        }) = root.borrow().vetoed_insert.clone()
        else {
            return Ok(None);
        };
        assume(Assumption::PageTriggerAnswerStartsYes);
        let holder = part.unwrap_or_else(|| root.clone());
        if step != Step::Dropped {
            self.page_rec(&holder).borrow_mut().fields = typed.into();
            // The handle of `OK()`; the Invoke on it is the call.
            if reads && (m == Value && target.is_some() || m == OK && target.is_none()) {
                return Ok(None);
            }
        }
        let on_holder = Rc::ptr_eq(&holder, st);
        let on_root = Rc::ptr_eq(&root, st);
        if step == Step::KeyRefused && !(target.is_none() && m == Close && on_root) {
            root.borrow_mut().vetoed_insert = None;
            return Ok(None);
        }
        // An extension's No on a list whose write raised: every call but Close gets main's answer, on the row main leaves
        // (`draft.rs`, the extension's veto on a list; corpus-pr3020:"PTA V4 Tests"/RaiseFirst_ListExtensionTrigger_More).
        if step == Step::Refused
            && column == Column::List
            && self.pages.ext_vetoed
            && !(target.is_none() && m == Close && on_root)
        {
            let mut r = root.borrow_mut();
            r.vetoed_insert = None;
            r.dirty = false;
            self.pages.scope_unpinned.retain(|p| !Rc::ptr_eq(p, &root));
            return Ok(None);
        }
        let kind = self.target_kind(st, target);
        let ok = matches!(target, Some(ControlTarget::BuiltIn(n)) if n == "OK");
        let not_measured =
            || unsupported("a call on a page after its OnInsertRecord vetoed the insert of a SetValue (not pinned)");
        // The calls measured after each other route than OpenNew.
        let on_field = match target {
            Some(&ControlTarget::Control(i)) => {
                let table = self.table(&self.page_rec(&holder))?;
                matches!(page_of(&self.engine(), &holder).controls[i].binding,
                    ir::Binding::Field(p) if !table.keys[0].contains(&p))
            }
            _ => false,
        };
        match route {
            Route::EditNew if step == Step::Kept && m == SetValue && on_field => return Ok(None),
            Route::EditNew | Route::TemporaryList if target.is_none() && m == Close => {}
            Route::OpenNew => {}
            _ => return not_measured(),
        }
        match (step, target, m) {
            (Step::Dropped | Step::Refused | Step::KeyRefused, None, Close) if on_root => {
                self.end_vetoed_insert(&root);
                Ok(Some(super::Value::Null))
            }
            (Step::Kept, None, Close) if on_root => {
                let failed = self.save_vetoed_insert(&holder)?;
                if column == Column::Card {
                    self.end_vetoed_insert(&root);
                    return Err(self.not_available());
                }
                let next = match route {
                    Route::EditNew => Step::Dropped,
                    _ => Step::Ended,
                };
                Self::vetoed_insert_step(&root, next);
                Err(error_code(&failed, "TestWrapped"))
            }
            (Step::Kept, None, New | GoToKey | Next | Previous) if on_holder => {
                let answer = if m == New {
                    super::Value::Null
                } else {
                    super::Value::Boolean(false)
                };
                if column == Column::List && m == Previous {
                    return Ok(Some(answer));
                }
                self.leave_vetoed_insert(&root, &holder, column, Step::Dropped)?;
                Ok(Some(answer))
            }
            (Step::Kept, Some(_), Invoke) if kind == Some(ir::ControlKind::Action) => {
                self.leave_vetoed_insert(&root, &holder, column, Step::Dropped)?;
                Ok(Some(super::Value::Null))
            }
            (Step::Kept, Some(_), Invoke) if ok && on_root => {
                self.leave_vetoed_insert(&root, &holder, column, Step::Ended)?;
                Ok(Some(super::Value::Null))
            }
            _ => not_measured(),
        }
    }

    /// A call other than Close leaves the row: a Card raises and keeps it, a list goes to `next`.
    fn leave_vetoed_insert(&mut self, root: &St, holder: &St, column: Column, next: Step) -> Result<(), Signal> {
        self.save_vetoed_insert(holder)?;
        if column == Column::Card {
            if next == Step::Ended {
                Self::vetoed_insert_step(root, Step::Ended);
            }
            return Err(self.not_available());
        }
        Self::vetoed_insert_step(root, next);
        Ok(())
    }

    /// The message BC shows for a card whose row is gone (corpus PR 3020, `VetoedWriteCardClose`: no MessageHandler, so it
    /// is an error). What the call does after a handler took it is not measured.
    fn not_available(&mut self) -> Signal {
        const TEXT: &str =
            "The record that you tried to open is not available. The page will close or show the next record.";
        match self.ui_message(TEXT.into()) {
            Err(e) => e,
            Ok(()) => Signal::Unsupported(
                "a MessageHandler took the message of a card whose vetoed new row is gone (not pinned)".into(),
            ),
        }
    }

    fn vetoed_insert_step(root: &St, step: Step) {
        if let Some(v) = &mut root.borrow_mut().vetoed_insert {
            v.step = step;
        }
    }

    /// The tree closes without OnClosePage.
    fn end_vetoed_insert(&mut self, root: &St) {
        root.borrow_mut().vetoed_insert = None;
        self.pages.scope_unpinned.retain(|p| !Rc::ptr_eq(p, root));
        self.mark_closed(root);
    }

    /// The modify of the row that is not stored: OnModifyRecord and the table's OnModify run, and what they wrote is rolled
    /// back with the write. Gives the text of the failure; every other end is refused or is the triggers' own error.
    fn save_vetoed_insert(&mut self, holder: &St) -> Result<String, Signal> {
        holder.borrow_mut().dirty = true;
        match self.save_row(holder) {
            Err(Signal::Error(e)) if e.code == "DB:RecordNotFound" => Ok(e.message.to_string()),
            Err(e) => Err(e),
            Ok(()) => unsupported(
                "the save of a new row after its OnInsertRecord vetoed the insert of a SetValue ended without an error (not pinned)",
            ),
        }
    }
}
