//! `TestField.SetValue` on a control bound to an expression (`Buf.Amount`) after a call whose refresh of the page is not
//! pinned (al-runner issue 11887). A test's own read of such a control is refused (`shown.rs` `shown_value`). SetValue
//! replaces the value, so it needs no pinned read: it runs in the shapes the probe measured (`expr_set_value_case`, assumption
//! `page-expression-control-set-value-after-unpinned-call`), and every other shape keeps the refusal of the read.
//!
//! - After `New()` the new row is inserted before the control's OnValidate when a field of the row was typed first (key or
//!   not) and the control is outside the repeater or the page has no DelayedInsert; with nothing typed only on a Card
//!   without DelayedInsert (`after_new`, `activate` in `draft.rs`). The page type, a temporary source and the row triggers
//!   change nothing.
//! - An insert that fails there does not stop the write: OnValidate runs, the page inserts again, and that second error is
//!   what SetValue raises (`raise_failed_insert`).
//! - A row inserted there is modified once more by the next save (`PageState::inserted_row_unsaved`), except where the
//!   page's OnInsertRecord inserted it itself.
//! - After Last, Previous (with the `TestPage.Next` that left the first row) or an action of a List the write is the
//!   ordinary one on the current row.
//!
//! Entry points: `control_set_value_or_refuse` (from `control_set_value`), `expr_set_value_case` (from `activate`),
//! `value_before_set` (from `control_set_value_now`), `note_typed_since` (from `shown_client_call`).

use super::draft::unnamed_validation_error;
use super::shown::{DOUBT_ACTION, DOUBT_ASSUMED, DOUBT_LAST, DOUBT_NEW, DOUBT_PREVIOUS, DOUBT_SET_VALUE};
use super::state::ModalRun;
use super::*;
use crate::consistent_marks::ArgRecord;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

/// The calls after which this module serves a SetValue although a read is refused.
const MEASURED_CALLS: u16 = DOUBT_NEW | DOUBT_LAST | DOUBT_PREVIOUS | DOUBT_ACTION;

/// The page's Rec as an action found it, and the write mark (`action_keeps`).
pub(super) struct ActionKeeps {
    rec: Rec,
    /// The filters of every group, the current group, the marks and MarkedOnly.
    view: ArgRecord,
    fields: Vec<Value>,
    order: RowOrder,
    company: Option<String>,
    writes: (i64, u64),
}

impl ActionKeeps {
    /// Whether Rec and the database (`writes`, the write mark now) are still as the action found them.
    pub(super) fn still_holds(&self, writes: (i64, u64)) -> bool {
        let r = self.rec.borrow();
        self.writes == writes
            && self.order == row_order(&r)
            && self.company == r.company
            && self.fields.len() == r.fields.len()
            && self.fields.iter().zip(r.fields.iter()).all(|(a, b)| a.identical(b))
            && self.view.filters_kept()
    }
}

/// The current key, an ad-hoc key and the direction.
type RowOrder = (usize, Option<(usize, Vec<usize>)>, bool, u32);

fn row_order(r: &al_builtins::value::RecordState) -> RowOrder {
    (r.key, r.adhoc.clone(), r.ascending, r.field_descending)
}

/// A copy of a field of Rec that a later write in place does not change: a Blob's buffer is its own.
fn field_as_it_is(v: &Value) -> Value {
    match v {
        Value::Blob(b) => {
            let mut own = al_builtins::stream::BlobRef::of(al_builtins::stream::BlobCell::new(b.borrow().clone()));
            own.set_saved(b.saved());
            Value::Blob(own)
        }
        v => v.clone(),
    }
}

/// What the test typed on the page since its last move, `New()` or action.
#[derive(Clone, Copy, Default, PartialEq, Debug)]
pub(crate) enum TypedSince {
    #[default]
    Nothing,
    /// Accepted SetValues on controls of fields of the row only; `key`: one of them is a key field.
    Row { key: bool },
    /// Fields outside the key, then accepted SetValues on this one expression control.
    Expression(usize),
    /// Anything else: one that raised, two expression controls, a field after an expression control.
    Other,
}

/// Whether the last marking call is a `TestPage.Next` that moved and left the only mark, or a `Previous` that moved
/// right after it. That pair is measured as one `Previous`
/// (corpus-pr3154:"TPG SetValueExprRows Tests"/List_AfterPrevious_ValidatesOnFirstRow).
#[derive(Clone, Copy, Default, PartialEq, Debug)]
pub(crate) enum NextMark {
    #[default]
    None,
    Alone,
    ThenPrevious,
}

impl NextMark {
    /// The state after a call that leaves the mark `kind` on a page holding the marks `doubts`.
    pub(super) fn after(self, kind: u16, doubts: u16, moved_next: bool) -> Self {
        match self {
            _ if kind == 0 => self,
            _ if moved_next && doubts == 0 => Self::Alone,
            Self::Alone if kind == DOUBT_PREVIOUS => Self::ThenPrevious,
            _ => Self::None,
        }
    }
}

/// A measured shape of a SetValue on an expression control.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum ExprSetValue {
    /// The new row is inserted before the control validates.
    InsertsNewRow,
    /// The write runs on the row as it is.
    Ordinary,
}

/// The old value that `control_set_value_now` took in place of a refused read.
#[derive(Default)]
pub(super) struct OldValue {
    case: Option<ExprSetValue>,
    refusal: Option<Signal>,
    /// The page inserted the new row for this write, so Close modifies it.
    saves_again: bool,
}

impl OldValue {
    /// The read of the old value was refused, so nothing may show it: an error of the write becomes that refusal.
    pub(super) fn unread(&self) -> bool {
        self.refusal.is_some()
    }
}

impl Session {
    /// The test's SetValue, with the refusal of the read of the old value where the shape is not measured. An error of the
    /// write is not served after a refused read (what the control shows then is not pinned), except the failed insert.
    pub(super) fn control_set_value_or_refuse(
        &mut self,
        st: &St,
        idx: usize,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        let mut old = OldValue {
            case: self.expr_set_value_case(st, idx)?,
            ..OldValue::default()
        };
        self.pages.trigger_inserted_row = false;
        {
            let mut s = st.borrow_mut();
            s.inserted_row_unsaved &= s.dirty;
        }
        // The note and the failed insert belong to one SetValue: one on another page inside its triggers takes and gives
        // back those of the outer one.
        let outer_note = self.pages.create_validate.take();
        let outer_insert = self.pages.set_value_insert_error.take();
        let written = self.control_set_value_now(st, idx, args, &mut old);
        let written = self.create_validate_done(st, written);
        self.pages.create_validate = outer_note;
        let failed_insert = std::mem::replace(&mut self.pages.set_value_insert_error, outer_insert);
        // The next save modifies the row the page inserted once more (OnModifyRecord, OnModify), also with no further change.
        if old.saves_again && written.is_ok() && failed_insert.is_none() {
            let mut s = st.borrow_mut();
            s.dirty = true;
            s.inserted_row_unsaved = true;
        }
        match (written, failed_insert, old.refusal) {
            (Err(Signal::Error(_)), _, Some(refusal)) => Err(refusal),
            (Ok(_), Some(Signal::Error(first)), Some(_)) if old.case == Some(ExprSetValue::InsertsNewRow) => {
                Err(self.raise_failed_insert(st, &first)?)
            }
            (Ok(_), Some(_), Some(refusal)) => Err(refusal),
            (Ok(_), Some(failed_insert), None) => Err(failed_insert),
            (written, _, _) => written,
        }
    }

    /// The value control `idx` holds before SetValue writes it. In a measured shape the refusal of a test's read after an
    /// unpinned call goes into `old`; a read refused for any other reason stays refused.
    pub(super) fn value_before_set(&mut self, st: &St, idx: usize, old: &mut OldValue) -> Result<Value, Signal> {
        let refusal = match self.control_value(st, idx) {
            Err(refusal @ Signal::Unsupported(_)) if old.case.is_some() => refusal,
            read => return read,
        };
        // Another rule kept the insert of `activate` from running: not measured.
        let insert_ran = !st.borrow().draft || self.pages.set_value_insert_error.is_some();
        if old.case == Some(ExprSetValue::InsertsNewRow) && !insert_ran {
            return Err(refusal);
        }
        if old.case == Some(ExprSetValue::InsertsNewRow) && !st.borrow().draft {
            // A page extension's OnInsertRecord answered false, so no row is stored: no cell holds it.
            if self.pages.ext_vetoed {
                return Err(refusal);
            }
            old.saves_again = !std::mem::take(&mut self.pages.trigger_inserted_row);
            if !old.saves_again && !self.trigger_insert_measured(st) {
                return Err(refusal);
            }
        }
        if st.borrow().draft {
            // OnValidate sees the typed row in Rec and in xRec.
            self.set_xrec(st);
        }
        // The same read without the measured calls: what it still refuses has another reason.
        let doubts = st.borrow().shown_doubts;
        st.borrow_mut().shown_doubts = doubts & !MEASURED_CALLS;
        let read = self.control_value(st, idx);
        st.borrow_mut().shown_doubts = doubts;
        match read {
            Ok(value @ (Value::Text(_) | Value::Decimal(_) | Value::Boolean(_))) => {
                assume(Assumption::PageExpressionControlSetValueAfterUnpinnedCall);
                old.refusal = Some(refusal);
                Ok(value)
            }
            _ => Err(refusal),
        }
    }

    /// The refusal of a read of expression control `idx` now, if it is refused. An array element and a control whose
    /// value the page keeps are answered without the refresh, and run no code here: `control_value` refuses before it
    /// evaluates anything.
    pub(super) fn refused_read(&mut self, st: &St, idx: usize) -> Option<Signal> {
        if Self::control_var(page_of(&self.engine(), st), idx).is_some()
            || st.borrow().shown_exprs.iter().any(|(i, _)| *i == idx)
        {
            return None;
        }
        self.control_value(st, idx)
            .err()
            .filter(|e| matches!(e, Signal::Unsupported(_)))
    }

    /// What an action must leave as it was for the SetValue after it to run on "the current row": the page's Rec, its
    /// filters, marks and sorting, and the database. `None`: `target` is not an action of a page with a source table and
    /// a control bound to an expression. Reads the record's own state: building its view can record an assumption.
    pub(super) fn action_keeps(&mut self, st: &St, target: Option<&ControlTarget>) -> Option<ActionKeeps> {
        let Some(ControlTarget::Control(i)) = target else {
            return None;
        };
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let has_expression = controls
            .iter()
            .any(|c| c.kind == ir::ControlKind::Field && matches!(c.binding, ir::Binding::Expr(_)));
        if controls[*i].kind != ir::ControlKind::Action || !has_expression || !self.has_source(st) {
            return None;
        }
        let rec = self.page_rec(st);
        let view = ArgRecord::of(Some(&Value::Record(rec.clone())))?;
        let writes = self.write_mark();
        let r = rec.borrow();
        let (fields, order, company) = (
            r.fields.iter().map(field_as_it_is).collect(),
            row_order(&r),
            r.company.clone(),
        );
        drop(r);
        Some(ActionKeeps {
            rec,
            view,
            fields,
            order,
            company,
            writes,
        })
    }

    /// The measured shape of a SetValue on control `idx` after a call whose refresh is not pinned, or `None`. The probe's
    /// pages: a control bound to an expression, on a page over a table with one Integer key, that the test opened with
    /// OpenEdit (or an unlinked ListPart of a Card it opened so). After `New()`: `after_new`. After Last, Previous or an
    /// action: a control outside the repeater of a List over a database table without OnAfterGetRecord and
    /// OnAfterGetCurrRecord.
    pub(super) fn expr_set_value_case(&self, st: &St, idx: usize) -> Result<Option<ExprSetValue>, Signal> {
        let engine = self.engine();
        let s = st.borrow();
        let doubts = s.shown_doubts;
        // One measured call and no other call's mark. The SetValues typed after it leave their own (`TypedSince`).
        let call = doubts & MEASURED_CALLS;
        let typed_marks = if s.typed_since == TypedSince::Nothing {
            0
        } else {
            DOUBT_SET_VALUE
        };
        // The mark of the Next before the Previous.
        let next_marks = if s.next_mark == NextMark::ThenPrevious {
            DOUBT_ASSUMED
        } else {
            0
        };
        if call.count_ones() != 1
            || doubts & !(call | typed_marks | next_marks) != 0
            || !matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Expr(_))
            || s.lookup_setting_value
            || s.new_row_inserted_by_trigger
            || (s.focus == Some(idx)) != (s.typed_since == TypedSince::Expression(idx))
            || !self.has_source(st)
            || !self.opened_as_probed(st)
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let integer_key = matches!(table.keys[0].as_slice(), [k] if table.fields[*k].ty == RtType::Integer);
        // No cell has a key that the insert assigns.
        let schema = engine.program.objects[table.object as usize].table.as_ref();
        let assigned_key =
            schema.is_some_and(|t| t.fields.iter().any(|f| f.auto_increment)) || self.has_auto_split_key(st);
        if !integer_key || assigned_key {
            return Ok(None);
        }
        let page_type = engine.object_facts[s.object as usize].page_type_lower();
        let delayed = self.page_property_true(st, "DelayedInsert");
        let in_repeater = self.in_repeater(st, idx);
        if doubts & DOUBT_NEW != 0 {
            return Ok(Self::after_new(
                page_type,
                delayed,
                in_repeater,
                s.typed_since,
                s.draft,
                idx,
            ));
        }
        let measured = page_type == "list"
            && !delayed
            && !in_repeater
            && !rec.borrow().temporary
            && !self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord")
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.dirty
            && s.typed_since == TypedSince::Nothing;
        Ok(measured.then_some(ExprSetValue::Ordinary))
    }

    /// The rule after `New()`: a new row that holds a typed field (`draft`, the row is not inserted yet) is inserted before
    /// the control's OnValidate, except for a control of the repeater of a DelayedInsert page, whose row waits for the
    /// Close. A row that holds nothing typed is inserted only on a Card without DelayedInsert. Not this rule: a Card or
    /// Document without DelayedInsert whose typed fields are all outside the key, where BC inserts while the field is typed.
    fn after_new(
        page_type: &str,
        delayed: bool,
        in_repeater: bool,
        typed: TypedSince,
        draft: bool,
        idx: usize,
    ) -> Option<ExprSetValue> {
        if !matches!(page_type, "card" | "document" | "list" | "listpart" | "worksheet") {
            return None;
        }
        match typed {
            TypedSince::Row { key: false } if !delayed && matches!(page_type, "card" | "document") => None,
            TypedSince::Row { .. } if draft && in_repeater && delayed => Some(ExprSetValue::Ordinary),
            TypedSince::Row { .. } if draft => Some(ExprSetValue::InsertsNewRow),
            // The first SetValue decided about the insert; the next one on the same control only validates again.
            TypedSince::Expression(same) if same == idx => Some(ExprSetValue::Ordinary),
            TypedSince::Nothing if draft && page_type == "card" && !delayed => Some(ExprSetValue::InsertsNewRow),
            TypedSince::Nothing if draft && page_type != "document" => Some(ExprSetValue::Ordinary),
            _ => None,
        }
    }

    /// An OnInsertRecord that inserts the row itself and answers false is measured on one page (the shape of page 6510): a
    /// Worksheet over a temporary source with DelayedInsert, PopulateAllFields and an OnModifyRecord. Close saves nothing there.
    fn trigger_insert_measured(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine.object_facts[object].page_type_lower() == "worksheet"
            && self.page_rec(st).borrow().temporary
            && self.page_property_true(st, "DelayedInsert")
            && self.page_property_true(st, "PopulateAllFields")
            && self.declares(st, "onmodifyrecord")
    }

    /// The test opened the page with OpenEdit, or it is a ListPart without a link on a Card opened so, or it is a
    /// Worksheet run by `RunModal` (the static one or a Page variable's) and answered by a ModalPageHandler.
    fn opened_as_probed(&self, st: &St) -> bool {
        let Some((host, control)) = st.borrow().host.clone() else {
            let s = st.borrow();
            let modal_worksheet = s.modal
                && matches!(s.modal_run, ModalRun::Static | ModalRun::Variable)
                && s.mode == PageMode::Edit
                && self.engine.object_facts[s.object as usize].page_type_lower() == "worksheet";
            return s.test_open_edit() || modal_worksheet;
        };
        let engine = self.engine();
        host.upgrade().is_some_and(|host| {
            host.borrow().test_open_edit()
                && self.engine.object_facts[st.borrow().object as usize].page_type_lower() == "listpart"
                && self.is_card(&host)
                && page_of(&engine, &host).controls[control].part_unlinked()
        })
    }

    /// The insert before the control validated failed with `first`. BC runs the table's OnInsert again after OnValidate and
    /// raises that error from SetValue; the page then closes without a save.
    fn raise_failed_insert(&mut self, st: &St, first: &al_builtins::native::AlError) -> Result<Signal, Signal> {
        match self.insert_draft(st) {
            Err(Signal::Error(e)) if e.code == first.code && e.message == first.message => {
                st.borrow_mut().close.insert_failed_at_set_value();
                Ok(unnamed_validation_error(&e.message))
            }
            Err(Signal::Error(_)) | Ok(()) => unsupported(
                "SetValue on an expression control of a new row whose first insert failed and whose second one did not fail the same way (not pinned)",
            ),
            Err(other) => Err(other),
        }
    }

    /// The insert of the new row that `activate` made for expression control `idx` failed with `e`: kept for
    /// `raise_failed_insert`. Measured: a duplicate key and an Error of the table's OnInsert, on a Card or Document over a
    /// database table, without DelayedInsert and other insert code, whose code wrote nothing. Every other failed insert
    /// keeps `refusal`, the refusal of the read the insert was made after (`refused_read`).
    pub(super) fn keep_failed_insert(
        &mut self,
        st: &St,
        e: Box<al_builtins::native::AlError>,
        wrote: bool,
        refusal: Signal,
    ) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type_lower();
        let rec = self.page_rec(st);
        let t = self.table(&rec)?;
        // The Error must be the table's own OnInsert's: no other code takes part in this insert. A table extension's
        // OnAfterInsert runs after the write, so it is not in the list of code before it.
        if wrote
            || (e.code == "Dialog" && self.table_trigger(&t, "OnInsert").is_none())
            || !matches!(page_type, "card" | "document")
            || self.page_property_true(st, "DelayedInsert")
            || rec.borrow().temporary
            || !matches!(e.code.as_str(), "DB:RecordExists" | "Dialog")
            || !self.ext_triggers(&t, "OnAfterInsert").is_empty()
            || self.insert_code_besides_table_on_insert(st, &rec)?
        {
            return Err(refusal);
        }
        self.pages.set_value_insert_error = Some(Signal::Error(e));
        Ok(())
    }

    /// Notes what the test's call `method` typed on page `st` (`TypedSince`).
    pub(super) fn note_typed_since(&mut self, method: PageOp, st: &St, target: Option<&ControlTarget>, ok: bool) {
        let typed = match (method.method(), target) {
            (PageMethod::SetValue, Some(ControlTarget::Control(idx))) => {
                let before = st.borrow().typed_since;
                let field = match page_of(&self.engine(), st).controls[*idx].binding {
                    ir::Binding::Field(pos) if self.has_source(st) => Some(pos),
                    _ => None,
                };
                match (before, field) {
                    _ if !ok => TypedSince::Other,
                    (TypedSince::Nothing | TypedSince::Row { .. }, Some(pos)) => {
                        let is_key = self.table(&self.page_rec(st)).is_ok_and(|t| t.keys[0].contains(&pos));
                        TypedSince::Row {
                            key: is_key || before == TypedSince::Row { key: true },
                        }
                    }
                    (TypedSince::Row { key: false }, None) => TypedSince::Expression(*idx),
                    (TypedSince::Expression(same), None) if same == *idx => before,
                    _ => TypedSince::Other,
                }
            }
            (PageMethod::Invoke, _)
            | (
                PageMethod::New
                | PageMethod::First
                | PageMethod::Last
                | PageMethod::Next
                | PageMethod::Previous
                | PageMethod::GoToRecord
                | PageMethod::GoToKey
                | PageMethod::OpenEdit
                | PageMethod::OpenView
                | PageMethod::OpenNew,
                None,
            ) => TypedSince::Nothing,
            _ => return,
        };
        st.borrow_mut().typed_since = typed;
    }
}
