//! What the test did to a page since it opened, for the cells of `hand_on_cells.rs` (assumption `by-value-validate-hand-on`,
//! corpus PR 2060 at c8127ce14): GoToKey, Next, Last or the key of a new card typed is the page's one move
//! (`PageState::hand_on_move`); a second move and every other call that changes the page (First, Previous, GoToRecord, New, a
//! filter, a write of another field, a lookup) set `HandOnMove::Off`. Reading a field, Invoke, Close, Trap and the opens are
//! the calls every cell makes and change nothing. A GoToKey, Next or Last counts only after it returned true and the page's
//! Rec holds a stored row (Next and Last: another row than before); a move that did not land sets `Off`, so the page keeps
//! main's answer. Set by `Session::begin_hand_on_step` and `Session::end_hand_on_step`, from `pageops.rs` `page_op_inner` for
//! a TestPage and for a control of it; cleared when the page opens (`PageState::forget_pinned_scenario`).

use super::hand_on_cells::HandOnMove;
use super::*;
use al_builtins::page_op::PageMethod;
use al_ir::Binding;

/// A GoToKey, Next or Last that is about to run on a page: the move it makes if it lands, and the key of the page's row before.
pub(super) struct HandOnStep {
    step: HandOnMove,
    before: Option<String>,
}

impl Session {
    /// A TestPage call `method` with `args` is about to run on `page`, on the control `target` when it names one. A call that
    /// changes the page without being a move sets `Off` now; a move (GoToKey, Next, Last) is returned, to be settled by
    /// [`Session::end_hand_on_step`] with its result, and a second move sets `Off`.
    pub(super) fn begin_hand_on_step(
        &mut self,
        page: &St,
        method: PageMethod,
        target: Option<&ControlTarget>,
        args: &[Value],
    ) -> Option<HandOnStep> {
        let step = match method {
            PageMethod::GoToKey => HandOnMove::GoToKey,
            PageMethod::Next => HandOnMove::Next,
            PageMethod::Last => HandOnMove::Last,
            PageMethod::First => HandOnMove::First,
            PageMethod::SetValue if self.types_a_new_key(page, target, args) => HandOnMove::KeyTyped,
            PageMethod::Invoke => {
                page.borrow_mut().hand_on_invokes += 1;
                return None;
            }
            PageMethod::Close
            | PageMethod::Trap
            | PageMethod::OpenEdit
            | PageMethod::OpenView
            | PageMethod::OpenNew => return None,
            m if Self::field_read(m) => return None,
            _ => HandOnMove::Off,
        };
        let moves = matches!(
            step,
            HandOnMove::GoToKey | HandOnMove::Next | HandOnMove::Last | HandOnMove::First
        );
        let first = page.borrow().hand_on_move == HandOnMove::None;
        if moves && first {
            return Some(HandOnStep {
                step,
                before: self.page_key(page),
            });
        }
        let mut s = page.borrow_mut();
        s.hand_on_move = if first { step } else { HandOnMove::Off };
        None
    }

    /// The move `begin` returned ran and gave `result`: it is the page's move when it returned true and the page's Rec holds a
    /// stored row (after Next and Last another one than before); any other outcome is `Off`.
    pub(super) fn end_hand_on_step(&mut self, page: &St, begun: Option<HandOnStep>, result: &Result<Value, Signal>) {
        let Some(HandOnStep { step, before }) = begun else {
            return;
        };
        let after = self.page_key(page);
        let holds_stored_row =
            before.is_some() && after.is_some() && self.row_exists(&self.page_rec(page)).unwrap_or(false);
        // BC (ByValueHandOnEdgeCells.al :1014-1349): a GoToKey that finds no row returns false and the page stays on its row; a
        // Next that lands returns true on another row; a Last and a First that land return true on a stored row.
        let landed = match (result, step) {
            (Ok(Value::Boolean(true)), HandOnMove::Next) => (holds_stored_row && after != before).then_some(step),
            (Ok(Value::Boolean(true)), _) => holds_stored_row.then_some(step),
            (Ok(Value::Boolean(false)), HandOnMove::GoToKey) => {
                (holds_stored_row && after == before).then_some(HandOnMove::GoToKeyMissed)
            }
            _ => None,
        };
        page.borrow_mut().hand_on_move = landed.unwrap_or(HandOnMove::Off);
    }

    /// The primary key of the row the page's Rec holds, as text; `None` for a page that is not open or has no source table.
    fn page_key(&self, page: &St) -> Option<String> {
        if !(page.borrow().open && self.has_source(page)) {
            return None;
        }
        let rec = self.page_rec(page);
        let r = rec.borrow();
        let engine = self.engine();
        let table = engine.program.objects[r.table as usize].table.as_ref();
        let key = table.and_then(|t| t.keys.first()).into_iter().flatten();
        Some(crate::state_render::content(
            &key.map(|&f| r.fields[f].clone()).collect::<Vec<_>>(),
        ))
    }

    /// Whether a SetValue of `args` on `target` of `page` types a new key into the first field of the primary key of the card
    /// the test's own OpenNew opened, which has no SourceTableView (`A_Validate_TabPage_Card_OpenNewIdTyped` :559: Id = 7, no
    /// row of that key). With a SourceTableView BC counts the typed row (`_CardSourceTableView_OpenNewIdTyped` :492: the page's
    /// Rec n=3, the copy n=5), which the runtime does not. A blank value, one of another type than the field and a key a stored
    /// row has are no cell's.
    fn types_a_new_key(&mut self, page: &St, target: Option<&ControlTarget>, args: &[Value]) -> bool {
        let (Some(&ControlTarget::Control(control)), [value]) = (target, args) else {
            return false;
        };
        let engine = self.engine();
        let has_view = engine.object_facts[page.borrow().object as usize].has_source_table_view;
        if has_view || !(page.borrow().opened_new_by_test() && self.has_source(page)) {
            return false;
        }
        // With DelayedInsert = true BC stores the typed row and counts it in the page's Rec (n=5, ByValueHandOnEdgeCells.al :1621)
        // where the runtime does not (n=4): not served. A page's OnNewRecord and OnInsertRecord, own or extended, decide it with
        // code the cells give one body of (:1649, :1677): neither is served. Plain: :1593.
        let delayed_off = (engine.program.objects[page.borrow().object as usize].properties.iter())
            .all(|(k, v)| !k.eq_ignore_ascii_case("DelayedInsert") || v.trim().eq_ignore_ascii_case("false"));
        let no_row_triggers = {
            let p = page_of(&engine, page);
            p.extensions.is_empty()
                && p.ext_triggers.is_empty()
                && p.triggers
                    .iter()
                    .all(|(n, _)| n != "onnewrecord" && n != "oninsertrecord")
        };
        // A subscriber to the page's OnNewRecordEvent or OnInsertRecordEvent runs at the insert and may veto it or assign fields
        // (`pages/draft.rs`); no cell has one.
        let no_row_subscribers = !(engine
            .events
            .is_subscribed(page.borrow().object as usize, "onnewrecordevent")
            || engine
                .events
                .is_subscribed(page.borrow().object as usize, "oninsertrecordevent"));
        if !(delayed_off && no_row_triggers && no_row_subscribers) {
            return false;
        }
        let Binding::Field(field) = page_of(&engine, page).controls[control].binding else {
            return false;
        };
        let rec = self.page_rec(page);
        let table = rec.borrow().table as usize;
        let first_key_field = engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.keys.first())
            .and_then(|k| k.first());
        let same_type = std::mem::discriminant(value) == std::mem::discriminant(&rec.borrow().fields[field]);
        if first_key_field != Some(&field) || rec.borrow().temporary || !same_type {
            return false;
        }
        if !matches!(crate::recmeta::is_blank(value), Ok(false)) {
            return false;
        }
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        probe.borrow_mut().fields[field] = value.clone();
        matches!(self.row_exists(&probe), Ok(false))
    }
}
