//! What the test did to a page since it opened, for the cells of `hand_on_cells.rs` (assumption `by-value-validate-hand-on`,
//! corpus PR 2060 at e73aaaed3): GoToKey, Next, Last or the key of a new card typed is the page's one move
//! (`PageState::hand_on_move`); a second move and every other call that changes the page (First, Previous, GoToRecord, New, a
//! filter, a write of another field, a lookup) set `HandOnMove::Off`. Reading a field, Invoke, Close, Trap and the opens are
//! the calls every cell makes and change nothing. Set by `Session::note_hand_on_route_call`, from `pageops.rs`
//! `page_op_inner` for a TestPage and for a control of it; cleared when the page opens (`PageState::forget_pinned_scenario`).

use super::hand_on_cells::HandOnMove;
use super::*;
use al_builtins::page_op::PageMethod;
use al_ir::Binding;

impl Session {
    /// A TestPage call `method` with `args` is about to run on `page`, on the control `target` when it names one.
    pub(super) fn note_hand_on_route_call(
        &mut self,
        page: &St,
        method: PageMethod,
        target: Option<&ControlTarget>,
        args: &[Value],
    ) {
        let step = match method {
            PageMethod::GoToKey => HandOnMove::GoToKey,
            PageMethod::Next => HandOnMove::Next,
            PageMethod::Last => HandOnMove::Last,
            PageMethod::SetValue if self.types_a_new_key(page, target, args) => HandOnMove::KeyTyped,
            PageMethod::Invoke
            | PageMethod::Close
            | PageMethod::Trap
            | PageMethod::OpenEdit
            | PageMethod::OpenView
            | PageMethod::OpenNew => return,
            m if Self::field_read(m) => return,
            _ => HandOnMove::Off,
        };
        let mut s = page.borrow_mut();
        s.hand_on_move = match s.hand_on_move {
            HandOnMove::None => step,
            _ => HandOnMove::Off,
        };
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
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().fields[field] = value.clone();
        matches!(self.row_exists(&probe), Ok(false))
    }
}
