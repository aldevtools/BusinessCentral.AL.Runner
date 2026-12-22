//! `TestPage.Close()` of a page whose save of the changed row fails with an AL Error (an error of the table's OnModify or
//! OnInsert, or of the page's OnModifyRecord or OnInsertRecord), pinned for a Card by testpage/lifecycle/Y67CloseSaveError.al:244-433:
//! - the Close raises the error with its own text and the code TestWrapped; OnQueryClosePage and OnClosePage do not run, and
//!   the row stays as stored (:244 R1_TableModifyError_SecondClose, :341 R1_PageModifyError_SecondClose, :414
//!   R1_NoCloseTriggers_TableModifyError on a Card without close triggers);
//! - the page still answers a field read with the value set, and accepts a SetValue (:261 R1_TableModifyError_CorrectedThenClose);
//! - a second Close() succeeds and runs no trigger and no save, also after a SetValue that removed the cause (:261);
//! - a page left open so ends the test with nothing run again (:290 R1_TableModifyError_LeftOpen and :303 _Read, :316, :329,
//!   :452 R1_NoCloseTriggers_LeftOpen_Read).
//!
//! The other page types are served in the states the open probe measured (assumption `close-save-error-page-types`), each
//! named by equality on what the test did since the page opened: the mode it opened in and the calls it made, the running
//! Close last (`CloseCell`, `close_cell`). A page type and a cell the probe measured together answer as the Card
//! (`close_save_measured`), and the steps after the failed Close run flagged. The code around the page and its table is the
//! probe's (`probe_environment`; for the failing Modify of a List `failing_modify_environment`, the cells of
//! Y67CloseSaveErrorBodies.al). A ConfirmationDialog and an API page do not save the changed row at the Close at all, clean
//! or failing (`no_save_action`), and an API page denies `New()` (`api_new_denied`, after main's own InsertAllowed check); the
//! probe measured those cells (codeunit "LT Y67 CS Tests 3"). Any other cell or page type, a page run modally or by a handler,
//! a page with a host or shown parts, a page opened with OpenNew, a DelayedInsert page whose insert fails and another error
//! code keep the earlier behavior of `page_close`. After a failed Close on those page types only the steps above are served: a
//! field read, an `Editable()` read, one correction of the control that was written (a SetValue, or the same as
//! `Ctl.Value := x`) and a second Close; any other call (a second correction, another control, a validate trigger), a change
//! of the stored row since, and a new open forget the failure (`forget_assumed_failed_save`) and take the earlier path. The
//! Card keeps its refusals of those calls.

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

/// How sure the steps of this module are on one page type.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Measured {
    Pinned,
    /// Measured by the open probe of assumption `close-save-error-page-types`.
    Assumed,
}

/// The states of the probe's cells at the Close (corpus PR 2066, Y67CloseSaveError.al, codeunit "LT Y67 CS Tests 2",
/// `Failing<Type>` modes): the mode the page opened in, its mode now and the calls the test made on it since it opened.
#[derive(Clone, Copy, PartialEq, Eq)]
enum CloseCell {
    /// OpenEdit, GoToRecord, SetValue of a field outside the key, Close (mode 1).
    Modify,
    /// The same on OpenView (mode 3).
    ViewModify,
    /// OpenView, GoToRecord, the Edit action, SetValue of a field outside the key, Close (mode 4).
    ViewEditModify,
    /// OpenEdit, New(), SetValue of a field of the key, Close: the save is an insert (mode 5).
    Insert,
    /// OpenEdit, New(), SetValue of a field of the key, SetValue of a field outside it, Close (mode 7).
    InsertThenModify,
}

/// The page types the probe measured in the cells `Modify`, `ViewModify` and `Insert`.
const EIGHT: [&str; 8] = [
    "list",
    "worksheet",
    "listplus",
    "document",
    "listpart",
    "cardpart",
    "navigatepage",
    "standarddialog",
];

/// The trigger bodies of the probe's fixtures that `probe_body` recognizes.
#[derive(Clone, Copy, PartialEq, Eq)]
enum ProbeBody {
    TableInsert,
    PageInsert,
    PageModify,
}

/// The values the probe's insert triggers raise their Error for, as (Name, Code): the table's, then the page's
/// (Y67CloseSaveError.al:7674 and the OnInsertRecord of page 93735).
const PROBE_ERRORS: [(&str, &str); 2] = [("FAILINS", "BADINS"), ("FAILPAGE", "BADPAGE")];

impl Session {
    /// The client's save of the row at a close (`close_with`): an AL Error of the save is noted for `page_close` and
    /// `close_modal_left_open`.
    pub(super) fn close_save_row(&mut self, st: &St) -> Result<(), Signal> {
        st.borrow_mut().client_close_save = true;
        let r = self.save_row(st);
        st.borrow_mut().client_close_save = false;
        if let Err(Signal::Error(e)) = &r {
            self.pages.close_save_error = Some((**e).clone());
            self.pages.close_save_raised_in = self.error_raised_in;
        }
        r
    }

    /// After the close of `page_close`: the error of a failed save of a page the test opened becomes TestWrapped, and the page
    /// enters the state of this module. `None` leaves the outcome to `page_close`.
    pub(super) fn after_failed_close_save(
        &mut self,
        st: &St,
        r: &Result<Value, Signal>,
    ) -> Option<Result<Value, Signal>> {
        if !std::mem::take(&mut self.pages.close_save_error).is_some_and(|e| e.code == "Dialog") {
            return None;
        }
        let Err(Signal::Error(e)) = r else { return None };
        let measured = self.close_save_measured(st)?;
        let assumed = measured == Measured::Assumed;
        if assumed {
            assume(Assumption::CloseSaveErrorPageTypes);
        }
        st.borrow_mut().close.save_failed_at_close(assumed);
        if assumed {
            // The control the failed Close wrote last: the one correction of it is the measured follow-up.
            let edited = match Self::test_calls_all_succeeded(st).as_deref() {
                Some([.., TestCall::Write(i), TestCall::Page(PageMethod::Close)]) => Some(*i),
                _ => None,
            };
            st.borrow_mut().close.note_assumed_edit(edited);
        }
        let mut wrapped = (**e).clone();
        wrapped.code = "TestWrapped".into();
        Some(Err(Signal::Error(Box::new(wrapped))))
    }

    /// What the client does with the changed row of `st` at the `TestPage.Close()` that runs now, where it is measured; `None`
    /// keeps the earlier behavior of `page_close`. A Card at the top level is pinned in every state it was not opened new in
    /// (testpage/lifecycle/Y67CloseSaveError.al:244-433); the other page types only in the cells the probe measured on them.
    fn close_save_measured(&mut self, st: &St) -> Option<Measured> {
        if !self.top_level(st) {
            return None;
        }
        let object = st.borrow().object as usize;
        if self.engine.object_facts[object].page_type.as_ref() == Some(&al_ir::PageType::Card) {
            return (st.borrow().mode != PageMode::New).then_some(Measured::Pinned);
        }
        let cell = self.close_cell(st)?;
        let page_type = self.engine.object_facts[object]
            .page_type
            .as_ref()
            .map(al_ir::PageType::lower);
        let saves = Measured::Assumed;
        // The probe's environment (`probe_environment`; for the failing Modify of a List also `failing_modify_environment`, the
        // cells of Y67CloseSaveErrorBodies.al): a page or table with other code keeps main's answer.
        let failing_modify =
            page_type == Some("list") && cell == CloseCell::Modify && self.failing_modify_environment(st);
        if !failing_modify && !self.probe_environment(st) {
            return None;
        }
        // The probe's pages state no DelayedInsert in these cells and read a stored table, but the PromptDialog's.
        if self.states_delayed_insert(object) || self.source_temporary(object) != (page_type == Some("promptdialog")) {
            return None;
        }
        match (page_type, cell) {
            // The eight types: Y67CloseSaveError.al:2888 "LT Y67 CS Tests 2" List_, Worksheet_, ListPlus_, Document_,
            // ListPart_, CardPart_, Navigate_ and StdDialog_ cells (the tests of the rounds before are in codeunit 93648).
            (Some(t), CloseCell::Modify | CloseCell::ViewModify) if EIGHT.contains(&t) => Some(saves),
            (Some(t), CloseCell::Insert) if EIGHT.contains(&t) => Some(saves),
            // Edit action on a list: refused by main (TestAction.Invoke of the built-in Edit of a list without a card).
            (Some("document"), CloseCell::ViewEditModify) => Some(saves),
            // A page without a PageType, a HeadlinePart and a ConfigurationDialog: the Modify cell only.
            (None | Some("headlinepart" | "configurationdialog"), CloseCell::Modify) => Some(saves),
            (Some("promptdialog"), CloseCell::InsertThenModify) if self.prompt_layout_measured(st, object) => {
                Some(saves)
            }
            _ => None,
        }
    }

    /// The cell the page is in at the `TestPage.Close()` that runs now (`CloseCell`), `None` when the test did anything else
    /// on the page since it opened.
    fn close_cell(&mut self, st: &St) -> Option<CloseCell> {
        self.cell_of(st).filter(|(_, closing)| *closing).map(|(cell, _)| cell)
    }

    /// The cell the calls of the test make since the page opened, and whether the running call is the Close of it: a cell
    /// without its Close is the state at the SetValue that runs now.
    fn cell_of(&mut self, st: &St) -> Option<(CloseCell, bool)> {
        let (by_test, opened_in, mode) = {
            let s = st.borrow();
            (s.opened_by_test, s.opened_in(), s.mode)
        };
        if !by_test {
            return None;
        }
        let all = Self::test_calls_all_succeeded(st)?;
        let (calls, closing) = match all.split_last() {
            Some((last, rest)) if *last == TestCall::Page(PageMethod::Close) => (rest, true),
            _ => (all.as_slice(), false),
        };
        let outside = |c: &TestCall| matches!(c, TestCall::Write(i) if self.measured_write(st, *i, false));
        let in_key = |c: &TestCall| matches!(c, TestCall::Write(i) if self.measured_write(st, *i, true));
        let page = |m: PageMethod| TestCall::Page(m);
        use PageMode::{Edit, View};
        let cell = match (opened_in, mode, calls) {
            (Edit, Edit, [g, w]) if *g == page(PageMethod::GoToRecord) && outside(w) => CloseCell::Modify,
            (View, View, [g, w]) if *g == page(PageMethod::GoToRecord) && outside(w) => CloseCell::ViewModify,
            (View, Edit, [g, e, i, w])
                if *g == page(PageMethod::GoToRecord)
                    && *e == page(PageMethod::Edit)
                    && *i == TestCall::Other(PageMethod::Invoke)
                    && outside(w) =>
            {
                CloseCell::ViewEditModify
            }
            (Edit, Edit, [n, k]) if *n == page(PageMethod::New) && in_key(k) => CloseCell::Insert,
            (Edit, Edit, [n, k, w]) if *n == page(PageMethod::New) && in_key(k) && outside(w) => {
                CloseCell::InsertThenModify
            }
            _ => return None,
        };
        // The probe wrote a fresh key: not blank, and no stored row has it (the PromptDialog's temporary table holds the row it
        // inserted already: its cells are measured so).
        let object = st.borrow().object as usize;
        if matches!(cell, CloseCell::Insert | CloseCell::InsertThenModify)
            && !self.source_temporary(object)
            && !self.key_is_fresh(st)
        {
            return None;
        }
        // A row that holds the values it was stored with is a change the probe did not make.
        let modifies = matches!(
            cell,
            CloseCell::Modify | CloseCell::ViewModify | CloseCell::ViewEditModify
        );
        if modifies && Self::same_values(&self.page_rec(st).borrow().fields, &self.page_xrec_fields(st)) {
            return None;
        }
        Some((cell, closing))
    }

    /// The key of the new row is one the probe wrote: not blank, and no stored row has it (an insert of an occupied key is
    /// not a cell of the probe).
    fn key_is_fresh(&mut self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let Some(pk) = self.engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.keys[0].first().copied())
        else {
            return false;
        };
        let blank = matches!(&rec.borrow().fields[pk], Value::Code(s) | Value::Text(s) if s.as_str().is_empty());
        !blank && matches!(self.stored_row(&rec), Ok(None))
    }

    /// The field a SetValue of control `idx` writes is the one the probe wrote (Y67CloseSaveError.al:2888 on, tables 93645 and
    /// 93675): the Code field of a single-field primary key (`in_key`) or the first field outside the key, a Text field
    /// (`outside`), without a TableRelation, and the control and the field run no validate trigger.
    fn measured_write(&self, st: &St, idx: usize, in_key: bool) -> bool {
        use al_builtins::value::RtType;
        let Some(field) = self.control_field(st, idx) else {
            return false;
        };
        let engine = self.engine();
        let table = self.page_rec(st).borrow().table as usize;
        let single_key = engine.program.objects[table]
            .table
            .as_ref()
            .is_some_and(|t| t.keys[0].len() == 1);
        let place = if in_key {
            self.control_in_key(st, idx) && matches!(field.ty, RtType::Code(_))
        } else {
            self.control_first_outside_key(st, idx) && matches!(field.ty, RtType::Text(_))
        };
        single_key
            && self.probe_table_shape(table)
            && place
            && !field.relation
            && self.control_runs_no_validate(st, idx)
    }

    /// The page is at the top level: not modal, not run by a handler, no host and no parts.
    fn top_level(&self, st: &St) -> bool {
        let s = st.borrow();
        !s.modal && s.host.is_none() && s.parts.is_empty() && self.ui_state.page_handler_depth == 0
    }

    /// The close action the page asks OnQueryClosePage with when the client saves nothing of its changed row, in a state
    /// where it saves none (corpus PR 2066 (head 7c7ebca1c5), Y67CloseSaveErrorCleanSave.al:858, codeunit "LT Y67 CS Tests 3" E_ConfirmDlg_CleanEdit_Close
    /// `queryclose Cancel R1;close R1;`, E_ConfirmDlg_CleanInsert_Close `queryclose Cancel N1;close N1;`, E_Api_CleanEdit_Close
    /// `queryclose OK R1;close R1;`, with and without OnModifyRecord, and the failing saves of codeunit "LT Y67 CS Tests 2"
    /// A_ConfirmDlg_* and A_Api_*): on a ConfirmationDialog after OpenEdit, GoToRecord and a SetValue of a field outside the
    /// key, or after New(), a SetValue of a field of the key and one outside it; on an API page that states DelayedInsert = true after OpenEdit, GoToRecord and
    /// a SetValue of a field outside the key. The writes are the measured ones (`measured_write`, `cell_of`); the page states no
    /// DelayedInsert (an API page states it) and reads no temporary table; a new row is served only where the table has an
    /// OnInsert and the page an OnInsertRecord, both with the probe's bodies (`insert_could_fail` refuses an absent trigger
    /// and any other body) and no value of the row hits their Error (`hits_probe_error_value`); anything else keeps the
    /// earlier behavior. In these states the SetValue that
    /// would insert the new row and the Close save nothing; an API page whose `New()` failed asks OnQueryClosePage with OK at
    /// the Close that follows (E_Api_CleanInsert_Close, `queryclose OK R1;close R1;`). Any other state of these page types
    /// keeps the earlier behavior. The answer is flagged.
    pub(super) fn no_save_action(&mut self, st: &St) -> Option<&'static str> {
        if !self.top_level(st) {
            return None;
        }
        let object = st.borrow().object as usize;
        let cell = self.cell_of(st);
        let page_type = self.engine.object_facts[object]
            .page_type
            .as_ref()
            .map(al_ir::PageType::lower);
        let action = match (page_type, cell) {
            (Some("confirmationdialog"), Some((CloseCell::Modify | CloseCell::InsertThenModify, _))) => "Cancel",
            (Some("api"), Some((CloseCell::Modify, _))) if self.delayed_insert_true(object) => "OK",
            (Some("api"), None) if self.delayed_insert_true(object) && Self::new_denied_then_close(st) => "OK",
            _ => return None,
        };
        // The probe's pages read a stored table; its ConfirmationDialog states no DelayedInsert. A new row is served only where
        // the insert triggers are the probe's and no value of the row hits their Error: the probe measured a clean insert only.
        let page_measured = !self.source_temporary(object)
            && self.probe_environment(st)
            && self.delayed_insert_measured(st, object, page_type, cell.map(|(c, _)| c))
            && (cell.is_none_or(|(c, _)| c != CloseCell::InsertThenModify)
                || !(self.insert_could_fail(st, object)
                    || self.hits_probe_error_value(st, self.delayed_confirmation(object, page_type))));
        page_measured.then(|| {
            assume(Assumption::CloseSaveErrorPageTypes);
            action
        })
    }

    /// The insert the client would run for the new row of `object` could fail in a way the probe did not measure: the table
    /// declares an OnInsert trigger, or the page an OnInsertRecord, whose body is not the probe's (`probe_body`: a log
    /// line, then an Error for two constants; Y67CloseSaveError.al:7674 table 93675 and the OnInsertRecord of page 93735), or a
    /// page extension, a table extension or a subscriber of the page's insert event is there. A page or table without the
    /// trigger is not the cell either (the cells have both).
    fn insert_could_fail(&self, st: &St, object: usize) -> bool {
        let program = &self.engine.program;
        let table = self.page_rec(st).borrow().table as usize;
        let triggers = |o: usize, name: &str| {
            program.objects[o]
                .routines
                .iter()
                .filter(|r| r.is_trigger && r.name.eq_ignore_ascii_case(name))
                .collect::<Vec<_>>()
        };
        // The cells have both insert triggers (Y67CloseSaveErrorCleanSave.al:858 on, E_ConfirmDlg_CleanInsert_Close): a page or a
        // table without one is not a cell.
        let own_bodies = matches!(triggers(table, "oninsert").as_slice(),
            [r] if self.probe_body(r, ProbeBody::TableInsert, table, table))
            && matches!(triggers(object, "oninsertrecord").as_slice(),
                [r] if self.probe_body(r, ProbeBody::PageInsert, table, object));
        let extended = program.objects[object]
            .page
            .as_ref()
            .is_some_and(|p| !p.extensions.is_empty())
            || program.objects[table]
                .table
                .as_ref()
                .is_some_and(|t| !t.extensions.is_empty())
            || self.engine.events.any_subscriber_of(table);
        !own_bodies || extended || self.engine.events.is_subscribed(object, "oninsertrecordevent")
    }

    /// A value of the new row, or the one being written, is one the probe's insert triggers raise their Error for
    /// (`PROBE_ERRORS`, compared as AL compares text: without case). The probe measured the clean insert only.
    /// With `table_name_measured` the table's constant for the name (FAILINS) does not count: the DelayedInsert
    /// ConfirmationDialog measured it (Y67CloseSaveErrorDelayed.al:460 F_ConfirmDlgDelayed_TableInsertError_Close).
    fn hits_probe_error_value(&self, st: &St, table_name_measured: bool) -> bool {
        use al_builtins::value::Value;
        let pending = st.borrow().writing_value.clone();
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        // The measured failing insert holds FAILINS in Name, the first field outside the key, and nowhere else.
        let name_pos = self.first_outside_key(rec.table as usize);
        let hit = |v: &Value, is_name: bool| {
            matches!(v, Value::Text(t) | Value::Code(t)
            if PROBE_ERRORS.iter().enumerate().any(|(i, (a, b))| {
                (!(table_name_measured && i == 0 && is_name) && t.as_str().eq_ignore_ascii_case(a))
                    || t.as_str().eq_ignore_ascii_case(b)
            }))
        };
        // The value being written belongs to the control the cell writes outside the key: Name.
        rec.fields.iter().enumerate().any(|(i, v)| hit(v, Some(i) == name_pos))
            || pending.as_ref().is_some_and(|v| hit(v, true))
    }

    /// `r` is the insert trigger of the probe's fixtures, by body (as `cem_trigger_call` matches its fixtures): a call of a
    /// text log procedure with `'<table|page> insert ' + Rec.Code + ' name=' + Rec.Name`, then
    /// `if (Rec.Name = 'FAIL…') or (Rec.Code = 'BAD…') then Error('… insert refused for %1.', Rec.Code)`, and on the page
    /// `exit(true)`. Y67CloseSaveError.al:7674 and the page 93735 (the NoMod pages carry the same bodies).
    fn probe_body(&self, r: &ir::Routine, which: ProbeBody, table: usize, owner: usize) -> bool {
        use ir::{BinOp, Const, Expr, Place, Stmt};
        let page = which != ProbeBody::TableInsert;
        let (log, (by_name, by_key), text) = match which {
            ProbeBody::PageInsert => ("page insert ", PROBE_ERRORS[1], "Page insert refused for %1."),
            ProbeBody::PageModify => ("page modify ", PROBE_ERRORS[1], "Page modify refused for %1."),
            ProbeBody::TableInsert => ("table insert ", PROBE_ERRORS[0], "Table insert refused for %1."),
        };
        let code = |stmts: &[Stmt]| {
            stmts
                .iter()
                .filter(|s| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_)))
                .cloned()
                .collect::<Vec<_>>()
        };
        let body = code(r.body.stmts());
        let [log_call, guard, rest @ ..] = body.as_slice() else {
            return false;
        };
        let exits =
            matches!(rest, [Stmt::Exit(Some(t))] if matches!(t.unconverted(), Expr::Const(Const::Boolean(true))));
        if rest.len() != usize::from(page) || (page && !exits) {
            return false;
        }
        // `Rec.<field>`: a field of the record global of the source table (`rec_field`).
        let field = |e: &Expr| match e {
            Expr::Load(p @ Place::Field(..)) => self.rec_field(table, owner, p),
            _ => None,
        };
        // The probe's fields: the key `Code` (the primary key) and `Name` (the first field outside it).
        let pk = self.engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.keys[0].first().copied());
        let name_pos = self.first_outside_key(table);
        let text_is = |e: &Expr, want: &str| matches!(e, Expr::Const(Const::Text(t)) if t == want);
        // The log line: log + Code + ' name=' + Name.
        let Stmt::Expr(Expr::Call {
            object: callee,
            routine,
            instance: Some(instance),
            args,
            try_call: false,
        }) = log_call
        else {
            return false;
        };
        let [ir::Arg::Value(arg)] = args.as_slice() else {
            return false;
        };
        let Expr::Binary(BinOp::Add, left, name) = arg.unconverted() else {
            return false;
        };
        let Expr::Binary(BinOp::Add, left, sep) = &**left else {
            return false;
        };
        let Expr::Binary(BinOp::Add, head, code_field) = &**left else {
            return false;
        };
        let (Some(key), Some(name_field)) = (field(code_field), field(name)) else {
            return false;
        };
        let log_ok = matches!(**instance, Expr::Load(Place::Local(_)))
            && self.probe_logger(*callee, *routine)
            && text_is(head, log)
            && text_is(sep, " name=")
            && Some(key) == pk
            && Some(name_field) == name_pos;
        // The guard: (Name = by_name) or (Code = by_key), raising Error(text, Code).
        let Stmt::If(cond, then, otherwise) = guard else {
            return false;
        };
        // The inserts test the name or the key; the page's OnModifyRecord tests the name only.
        let (n, nc, by_key_ok) = match (which, cond) {
            (ProbeBody::PageModify, Expr::Binary(BinOp::Eq, n, nc)) => (n, nc, true),
            (ProbeBody::TableInsert | ProbeBody::PageInsert, Expr::Binary(BinOp::Or, by_n, by_k)) => {
                let (Expr::Binary(BinOp::Eq, n, nc), Expr::Binary(BinOp::Eq, k, kc)) = (&**by_n, &**by_k) else {
                    return false;
                };
                (n, nc, field(k) == Some(key) && text_is(kc, by_key))
            }
            _ => return false,
        };
        let raise = code(then);
        let raises = matches!(raise.as_slice(), [Stmt::Expr(Expr::Builtin { id, receiver: None, args, .. })]
            if *id == al_builtins::builtin_id::ids::DIALOG_ERROR_2
                && matches!(args.as_slice(), [ir::Arg::Value(t), ir::Arg::Value(c)]
                    if text_is(t, text) && field(c) == Some(key)));
        log_ok
            && code(otherwise).is_empty()
            && field(n) == Some(name_field)
            && text_is(nc, by_name)
            && by_key_ok
            && raises
    }

    /// The calls of the test since the page opened are a `New()` that failed and the Close that runs now, on a page opened by
    /// the test with OpenEdit.
    fn new_denied_then_close(st: &St) -> bool {
        let s = st.borrow();
        s.opened_by_test
            && s.opened_in() == PageMode::Edit
            && s.mode == PageMode::Edit
            && !s.tree_calls_unknown
            && s.new_denied_by_rule
            && matches!(s.tree_calls.as_slice(), [n, c]
                if n.call == TestCall::Page(PageMethod::New) && n.failed && c.call == TestCall::Page(PageMethod::Close))
    }

    /// `TestPage.New()` on an API page opened with OpenEdit, the first call the test made on it: it fails with the code
    /// DB:ClientInsertDenied; the text is language dependent in the probe (Y67CloseSaveErrorCleanSave.al:967 E_Api_CleanInsert_Close,
    /// :993 E_ApiNoMod_CleanInsert_Close observe the code only), so it is not pinned.
    pub(super) fn api_new_denied(&self, st: &St) -> Option<Signal> {
        let object = st.borrow().object as usize;
        let api = self.engine.object_facts[object]
            .page_type
            .as_ref()
            .map(al_ir::PageType::lower)
            == Some("api")
            && self.delayed_insert_true(object);
        let first_new = {
            let s = st.borrow();
            s.opened_by_test && s.opened_in() == PageMode::Edit && s.mode == PageMode::Edit
        } && matches!(
            Self::test_calls_all_succeeded(st).as_deref(),
            Some([TestCall::Page(PageMethod::New)])
        );
        (api && first_new && self.top_level(st) && !self.source_temporary(object) && self.probe_environment(st)).then(|| {
            // The failure of this New() is this rule's (`new_denied_then_close`), not an error of main's own checks.
            st.borrow_mut().new_denied_by_rule = true;
            assume(Assumption::CloseSaveErrorPageTypes);
            Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
                "DB:ClientInsertDenied",
                "the text of TestPage.New() on an API page (Y67CloseSaveErrorCleanSave.al:967, language dependent in the probe)",
            )))
        })
    }

    /// The page states `DelayedInsert = true` (the probe's API pages, Y67CloseSaveErrorCleanSave.al:495 codeunit "LT Y67 CS Tests 3").
    fn delayed_insert_true(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("DelayedInsert") && v.trim().eq_ignore_ascii_case("true"))
    }

    /// A ConfirmationDialog that states `DelayedInsert = true`.
    fn delayed_confirmation(&self, object: usize, page_type: Option<&str>) -> bool {
        page_type == Some("confirmationdialog") && self.delayed_insert_true(object)
    }

    /// The page's DelayedInsert is in a state the probe measured for its type. An API page states it true. A ConfirmationDialog
    /// states none, or true: with `DelayedInsert = true` it behaves as without in the Modify and the New-key-value cells, clean
    /// or failing in the table's triggers (corpus PR 2066 head 7c7ebca1c5, Y67CloseSaveErrorDelayed.al:394-505, codeunit
    /// "LT Y67 CS Tests 4"); a failing page OnModifyRecord or OnInsertRecord is not measured there, so a page with another
    /// OnModifyRecord than the probe's, or a page extension, keeps the earlier behavior (the insert triggers are gated by
    /// `insert_could_fail` and `hits_probe_error_value`). Other types are served only without it.
    fn delayed_insert_measured(
        &self,
        st: &St,
        object: usize,
        page_type: Option<&str>,
        cell: Option<CloseCell>,
    ) -> bool {
        match page_type {
            Some("api") => true,
            Some("confirmationdialog") if self.delayed_confirmation(object, page_type) => {
                let program = &self.engine.program;
                let own_modify = program.objects[object]
                    .routines
                    .iter()
                    .filter(|r| r.is_trigger && r.name.eq_ignore_ascii_case("onmodifyrecord"))
                    .all(|r| {
                        self.probe_body(
                            r,
                            ProbeBody::PageModify,
                            self.page_rec(st).borrow().table as usize,
                            object,
                        )
                    });
                let extended = program.objects[object]
                    .page
                    .as_ref()
                    .is_some_and(|p| !p.extensions.is_empty());
                own_modify
                    && !extended
                    && !self.hits_probe_error_value(st, true)
                    && matches!(cell, Some(CloseCell::Modify | CloseCell::InsertThenModify))
            }
            _ => !self.states_delayed_insert(object),
        }
    }

    /// The page states `DelayedInsert` (the probe's pages of the cells `Insert` state none: Y67CloseSaveError.al:7694-8332;
    /// the ones that state it behave otherwise, Y67CloseSaveError.al:5925 BD_*_TableInsertError_SecondClose).
    fn states_delayed_insert(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("DelayedInsert"))
    }

    /// The page states `SourceTableTemporary = true`.
    fn source_temporary(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("SourceTableTemporary") && v.trim().eq_ignore_ascii_case("true"))
    }

    /// The page is the PromptDialog the probe measured (Y67CloseSaveError.al:9122 page "LT Y67 CS R2 Prompt"): a temporary
    /// source table and one field in `area(Prompt)`, no page extension. Another layout fails in BC with an exception of the client.
    fn prompt_layout_measured(&self, st: &St, object: usize) -> bool {
        let engine = self.engine();
        let page = engine.program.objects[object].page.as_ref();
        // The prompt control shows the field the cell writes: the first field of the source table outside its primary key.
        let table = self.page_rec(st).borrow().table as usize;
        let first_outside = self.first_outside_key(table);
        self.source_temporary(object)
            && page.is_some_and(|p| {
                p.extensions.is_empty()
                    && matches!(p.prompt_controls.as_slice(), [n]
                        if p.controls.iter().any(|c| c.name == *n
                            && c.kind == ir::ControlKind::Field
                            && matches!(c.binding, ir::Binding::Field(pos) if first_outside == Some(pos))))
            })
    }

    /// `TestPage.Close()` of a page TestPage.OpenNew started on a temporary source whose OnOpenPage inserted the blank-key row (the Guid key `{00000000-0000-0000-0000-000000000000}`, named in the error):
    /// the page's insert of the new row fails on that row and the error comes out as it is, with the code TestWrapped, also
    /// when a SetValue came before (corpus:"PGON OpenNew Temp Test"/CardTemp_OpenNew_SetValue_Close, corpus:"PGON OpenNew Temp Test"/CardTempLogged_OpenNew_SetValue_Close,
    /// corpus:"PGOR Page Facts Test"/DocumentTemp_OpenNew_SetValue_Close, corpus:"PGOR Page Facts Test"/ListTemp_OpenNew_SetValue_Close,
    /// corpus:"PGOR Page Facts Test"/ListPlusTemp_OpenNew_SetValue_Close; OpenNewTempOnOpenPageRow.al:428, OpenNewRowPageFacts.al:1276,
    /// :1514, :1553; BC 27, 28 and 29). `None` for every other page and error, which keep their code (a conflict on another key, or a row from OnNewRecord, is not measured).
    pub(super) fn after_open_new_temp_insert_failed(
        &self,
        st: &St,
        r: &Result<Value, Signal>,
    ) -> Option<Result<Value, Signal>> {
        let Err(Signal::Error(e)) = r else { return None };
        // The measured conflict is the row with the blank Guid key (what OnOpenPage inserted, `Init(); Insert()`): every pin
        // names that key. A conflict on another key keeps its code.
        if e.code != "DB:RecordExists"
            || !e.message.starts_with("The record in table ")
            || !e.message.ends_with("='{00000000-0000-0000-0000-000000000000}'")
        {
            return None;
        }
        let shape = {
            let s = st.borrow();
            s.opened_by_test
                && s.mode == crate::pages::PageMode::New
                && s.draft
                && s.draft_from_open
                && !s.modal
                && s.host.is_none()
                && s.parts.is_empty()
        };
        let plain_type = matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type_lower(),
            "card" | "list" | "document" | "listplus"
        );
        if !(shape && plain_type && self.ui_state.page_handler_depth == 0 && self.page_rec(st).borrow().temporary) {
            return None;
        }
        let mut wrapped = (**e).clone();
        wrapped.code = "TestWrapped".into();
        Some(Err(Signal::Error(Box::new(wrapped))))
    }

    /// A second `Close()` of a page whose save failed at Close: it closes, with no trigger and no save (corpus:"LT Y67 CS Tests"/R1_TableModifyError_SecondClose,
    /// corpus:"LT Y67 CS Tests"/R1_TableModifyError_CorrectedThenClose; on a page type the probe measured, the cells of
    /// codeunit "LT Y67 CS Tests 2", flagged).
    pub(super) fn close_after_failed_save(&mut self, st: &St) -> Option<Result<Value, Signal>> {
        if !st.borrow().close.save_failed() {
            return None;
        }
        // On a page type the probe measured, the measured follow-up holds while the stored row is the one the save failed on: a
        // change of the store since (the row differs from the page's xRec) is not measured and takes main's Close.
        let object = st.borrow().object as usize;
        if st.borrow().close.save_failed_assumed() && !self.source_temporary(object) {
            let rec = self.page_rec(st);
            let xrec = self.page_xrec_fields(st);
            let inserting = st
                .borrow()
                .tree_calls
                .iter()
                .any(|c| c.call == TestCall::Page(PageMethod::New));
            let held = match self.stored_row(&rec) {
                Ok(Some(row)) => !inserting && Self::same_values(&row, &xrec),
                Ok(None) => inserting,
                Err(_) => false,
            };
            if !held {
                st.borrow_mut().close.save_failure_cleared();
                return None;
            }
        }
        {
            let mut s = st.borrow_mut();
            if s.close.save_failed_assumed() {
                assume(Assumption::CloseSaveErrorPageTypes);
            }
            s.close.save_failure_cleared();
            s.dirty = false;
        }
        self.mark_closed(st);
        Some(Ok(Value::Null))
    }

    /// A page whose failed save at Close was on a page type only the probe measured forgets the failure: a later call the
    /// probe did not measure, and a new open, are as on a page that never failed. `true` when it did.
    pub(super) fn forget_assumed_failed_save(&self, st: &St) -> bool {
        let assumed = {
            let s = st.borrow();
            s.close.save_failed() && s.close.save_failed_assumed()
        };
        if assumed {
            st.borrow_mut().close.save_failure_cleared();
        }
        assumed
    }

    /// Whether a SetValue of control `idx` runs no validate trigger: the control has none, nor its field, nor an extension.
    fn control_runs_no_validate(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        page_of(&engine, st).controls[idx].trigger("onvalidate").is_none()
            && self.control_field(st, idx).is_some_and(|f| {
                f.on_validate.is_none() && f.ext_before_validate.is_empty() && f.ext_after_validate.is_empty()
            })
    }

    /// Refuses a TestPage call on a page whose save failed at Close (only a second Close is pinned).
    pub(super) fn refuse_after_failed_close_save(&self, st: &St) -> Result<(), Signal> {
        // A page type only the probe measured: a call it did not measure takes the earlier path, as on a page without the mark.
        if self.forget_assumed_failed_save(st) {
            return Ok(());
        }
        if st.borrow().close.save_failed() {
            return unsupported(
                "a TestPage call on a page whose save failed at TestPage.Close(), other than Close (not pinned)",
            );
        }
        Ok(())
    }

    /// The check of `refuse_unpinned_state` for a control call: on a page whose save failed at Close, only a field read and a
    /// SetValue of a control that runs no validate trigger are pinned (corpus:"LT Y67 CS Tests"/R1_TableModifyError_SecondClose, corpus:"LT Y67 CS Tests"/R1_TableModifyError_CorrectedThenClose).
    pub(super) fn refuse_unpinned_control_state(
        &self,
        c: &ControlRef,
        method: PageOp,
        assigns: bool,
    ) -> Result<(), Signal> {
        self.refuse_after_part_insert(&c.page, None, self.static_caption_read(c, method.method()))?;
        // After a failed Close of a page the probe measured: a field read, the one correction of the edited control and, as it
        // changes nothing, an Editable read keep the failure; any other call forgets it and takes main's path.
        let measured_call = match (method.method(), &c.target) {
            (PageMethod::Value, ControlTarget::Control(idx)) if !assigns => {
                self.control_runs_no_validate(&c.page, *idx)
            }
            (PageMethod::Editable, _) => true,
            // `Ctl.Value := x` is a SetValue (controls.rs: the setter form of the property).
            (PageMethod::SetValue | PageMethod::Value, ControlTarget::Control(idx)) => {
                self.control_runs_no_validate(&c.page, *idx)
                    && (!c.page.borrow().close.save_failed_assumed()
                        || c.page.borrow_mut().close.take_assumed_correction(*idx))
            }
            _ => false,
        };
        if !measured_call {
            self.forget_assumed_failed_save(&c.page);
        }
        if c.page.borrow().close.save_failed() {
            let ControlTarget::Control(idx) = c.target else {
                return self.refuse_after_failed_close_save(&c.page);
            };
            let set_value_pinned =
                self.control_runs_no_validate(&c.page, idx) && !c.page.borrow().close.save_failed_at_set_value();
            let assumed_assign = assigns && c.page.borrow().close.save_failed_assumed() && measured_call;
            let assumed_read = method.method() == PageMethod::Editable && c.page.borrow().close.save_failed_assumed();
            if !(method.method() == PageMethod::Value && (!assigns || assumed_assign)
                || method.method() == PageMethod::SetValue && set_value_pinned
                || assumed_read)
            {
                return unsupported(format!(
                    "TestField.{} on a page whose save failed at TestPage.Close() (not pinned)",
                    method.method()
                ));
            }
            if c.page.borrow().close.save_failed_assumed() {
                assume(Assumption::CloseSaveErrorPageTypes);
            }
        }
        self.refuse_after_list_edit_back_control(c, method.method())?;
        self.refuse_unpinned_state_only(&c.page)
    }
}
