//! `TestField.HideValue()` of a control whose `HideValue` is an expression, on the measured shapes (al-runner issue 12839,
//! assumption `computed-hide-value`). BC answers the expression for the row the TestPage stands on, with the page variables as
//! the triggers left them (corpus-pr3208:"HVC Computed HideValue Tests"). Every other shape keeps the refusal of
//! `client_xor_hide_value`. Entry point: `computed_hide_value`.
use super::*;
use crate::pages::pinned_shape::TestCall;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::value::RtType;

impl Session {
    pub(super) fn computed_hide_value(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        if !self.computed_hide_value_measured(st, idx) {
            return self.client_xor_hide_value(st, idx);
        }
        let value = self.prop_bool_now(st, idx, "hidevalue", false)?;
        assume(Assumption::ComputedHideValue);
        Ok(Value::Boolean(value))
    }

    /// Whether page, control, expression and the calls so far are those of the cells.
    fn computed_hide_value_measured(&self, st: &St, idx: usize) -> bool {
        use al_ir::PageType::{Card, List};
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let c = &page.controls[idx];
        if !c.client_xor.is_empty()
            || !st.borrow().opened_by_test
            || !Rc::ptr_eq(&Self::tree_root(st).0, st)
            || !page.extensions.is_empty()
            || c.owner.is_some()
            || !c.ext_modifies.is_empty()
            || c.factbox
            || !matches!(c.binding, ir::Binding::Field(_))
            || self.page_source_table(st).is_none()
            || self.page_rec(st).borrow().temporary
        {
            return false;
        }
        // A Card's field directly in the content area; a List's in a repeater directly in it.
        let placed = match engine.object_facts[object].page_type {
            Some(Card) => c.parent.is_none(),
            Some(List) => c
                .parent
                .and_then(|p| page.controls.get(p))
                .is_some_and(|g| g.kind == ir::ControlKind::Repeater && g.parent.is_none() && g.props.is_empty()),
            _ => false,
        };
        let Some(reads_variable) = self.hide_value_expression_measured(st, idx) else {
            return false;
        };
        let new_measured = engine.object_facts[object].page_type == Some(List) && !reads_variable;
        placed && self.calls_of_the_hide_value_cells(st, new_measured)
    }

    /// The opens, reads, moves and writes the cells make: a write of a Boolean or primary key field control, and `New()` only
    /// where `new_measured` (a list, no page variable). A write by the test to the store, or a move that answered No, has no
    /// cell.
    fn calls_of_the_hide_value_cells(&self, st: &St, new_measured: bool) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let table = self
            .page_source_table(st)
            .and_then(|t| engine.program.objects[t].table.as_ref());
        let written = |i: usize| match (table, &page.controls[i].binding) {
            (Some(t), ir::Binding::Field(f)) => {
                t.fields.get(*f).is_some_and(|x| x.ty == RtType::Boolean)
                    || t.keys.first().is_some_and(|k| k.contains(f))
            }
            _ => false,
        };
        let s = st.borrow();
        !s.tree_call_set.written_between()
            && !s.tree_call_set.move_unanswered()
            && s.tree_call_set.all(|part, call| {
                part.is_none()
                    && match call {
                        TestCall::Read | TestCall::Other(PageMethod::HideValue) => true,
                        TestCall::Page(m) => {
                            matches!(
                                m,
                                PageMethod::OpenView
                                    | PageMethod::OpenEdit
                                    | PageMethod::OpenNew
                                    | PageMethod::First
                                    | PageMethod::Next
                                    | PageMethod::Previous
                                    | PageMethod::Last
                                    | PageMethod::GoToKey
                            ) || m == PageMethod::New && new_measured
                        }
                        TestCall::Write(i) => written(i),
                        TestCall::Other(_) => false,
                    }
            })
    }

    /// `Some(reads a page variable)` for a measured expression: a Boolean field of Rec, `not` one, a Boolean page variable, or
    /// an Integer field of Rec `=` a constant.
    fn hide_value_expression_measured(&self, st: &St, idx: usize) -> Option<bool> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let Some(ir::PropVal::Routine(r)) = page_of(&engine, st).controls[idx].prop("hidevalue") else {
            return None;
        };
        let Some([ir::Stmt::Exit(Some(e))]) = o.routines.get(*r).map(|r| r.body.stmts().as_slice()) else {
            return None;
        };
        let field = |e: &ir::Expr| {
            let ir::Expr::Load(ir::Place::Field(record, field)) = e else {
                return None;
            };
            if !matches!(**record, ir::Place::Global(g) if Some(g) == o.rec_slot) {
                return None;
            }
            let table = engine.program.objects[self.page_source_table(st)?].table.as_ref()?;
            table.fields.get(*field).filter(|f| f.stored).map(|f| f.ty.clone())
        };
        if let ir::Expr::Load(ir::Place::Global(g)) = e {
            return o
                .globals
                .get(*g)
                .is_some_and(|s| s.ty == RtType::Boolean)
                .then_some(true);
        }
        let measured = match e {
            ir::Expr::Unary(ir::UnOp::Not, a) => field(a) == Some(RtType::Boolean),
            ir::Expr::Binary(ir::BinOp::Eq, a, b) => {
                field(a) == Some(RtType::Integer) && matches!(**b, ir::Expr::Const(ir::Const::Integer(_)))
            }
            e => field(e) == Some(RtType::Boolean),
        };
        measured.then_some(false)
    }
}
