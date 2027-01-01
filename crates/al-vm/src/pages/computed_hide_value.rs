//! `TestField.HideValue()` of a list field whose `HideValue` is a Boolean field of Rec, on the measured shape (al-runner
//! issue 12839, assumption `computed-hide-value`). BC reads the field for the row the TestPage stands on
//! (corpus-pr3208:"HVC Computed HideValue Tests"). Every other shape keeps the refusal of `client_xor_hide_value`.
//! Entry point: `computed_hide_value`.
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

    /// Whether page, control, expression, row and the calls so far are those of the cells.
    fn computed_hide_value_measured(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let c = &page.controls[idx];
        let stored_row = {
            let s = st.borrow();
            s.opened_by_test && s.cursor == Cursor::Row && !s.draft
        };
        stored_row
            && Rc::ptr_eq(&Self::tree_root(st).0, st)
            && engine.object_facts[object].page_type == Some(al_ir::PageType::List)
            && self.hide_value_page_measured(object, page)
            && Self::hide_value_siblings_measured(&engine.program.objects[object], page)
            && c.client_xor.is_empty()
            && !c.factbox
            && self.page_source_table(st).is_some()
            && !self.page_rec(st).borrow().temporary
            && self.hide_value_reads_boolean_field(st, idx)
            && Self::calls_of_the_hide_value_cells(st)
    }

    /// No extension, subscriber, dropped part or further page property, and no page trigger but `OnOpenPage`,
    /// `OnAfterGetRecord` and `OnAfterGetCurrRecord` that only assign page variables, as the cells' pages.
    fn hide_value_page_measured(&self, object: usize, page: &ir::Page) -> bool {
        let engine = self.engine();
        let o = &engine.program.objects[object];
        let assigns_variables = |r: usize| {
            o.routines.get(r).is_some_and(|r| {
                r.body.stmts().iter().all(|s| match s {
                    ir::Stmt::Pos(_) => true,
                    ir::Stmt::Assign(ir::Place::Global(g), ir::Expr::Const(_) | ir::Expr::Load(_)) => {
                        Some(*g) != o.rec_slot && Some(*g) != o.xrec_slot
                    }
                    _ => false,
                })
            })
        };
        page.extensions.is_empty()
            && page.dropped_parts == 0
            && !engine.events.any_subscriber_of(object)
            && o.properties.iter().all(|(k, _)| {
                ["pagetype", "sourcetable", "applicationarea"]
                    .iter()
                    .any(|p| k.eq_ignore_ascii_case(p))
            })
            && page.triggers.iter().all(|(name, r)| {
                matches!(
                    name.as_str(),
                    "onopenpage" | "onaftergetrecord" | "onaftergetcurrrecord"
                ) && assigns_variables(*r)
            })
    }

    /// The page holds one repeater and field controls in it, each bound to a table field, with no trigger and no property
    /// but `ApplicationArea` and a `HideValue` that calls nothing: code of another control could change the row.
    fn hide_value_siblings_measured(o: &ir::Object, page: &ir::Page) -> bool {
        fn calls_nothing(e: &ir::Expr) -> bool {
            match e {
                ir::Expr::Load(_) | ir::Expr::Const(_) => true,
                ir::Expr::Unary(_, a) | ir::Expr::Convert(_, a) => calls_nothing(a),
                ir::Expr::Binary(_, a, b) => calls_nothing(a) && calls_nothing(b),
                _ => false,
            }
        }
        let plain = |c: &ir::Control| {
            c.kind == ir::ControlKind::Field
                && c.parent == Some(0)
                && matches!(c.binding, ir::Binding::Field(_))
                && c.triggers.is_empty()
                && c.owner.is_none()
                && c.ext_modifies.is_empty()
                && c.props.iter().all(|(n, v)| match v {
                    _ if n == "applicationarea" => true,
                    ir::PropVal::Routine(r) if n == "hidevalue" => o.routines.get(*r).is_some_and(
                        |r| matches!(r.body.stmts().as_slice(), [ir::Stmt::Exit(Some(e))] if calls_nothing(e)),
                    ),
                    ir::PropVal::Lit(_) => n == "hidevalue",
                    _ => false,
                })
        };
        matches!(page.controls.split_first(), Some((g, rest))
            if g.kind == ir::ControlKind::Repeater && g.parent.is_none() && g.props.is_empty() && rest.iter().all(plain))
    }

    /// The opens, value reads and moves the cells make. A write by the test, or a move that answered No, has no cell.
    fn calls_of_the_hide_value_cells(st: &St) -> bool {
        let s = st.borrow();
        !s.tree_call_set.written_between()
            && !s.tree_call_set.move_unanswered()
            && s.tree_call_set.all(|part, call| {
                part.is_none()
                    && match call {
                        TestCall::Read | TestCall::Other(PageMethod::HideValue) => true,
                        TestCall::Page(m) => matches!(
                            m,
                            PageMethod::OpenView
                                | PageMethod::OpenEdit
                                | PageMethod::First
                                | PageMethod::Next
                                | PageMethod::Last
                                | PageMethod::GoToKey
                        ),
                        TestCall::Write(_) | TestCall::Other(_) => false,
                    }
            })
    }

    /// The expression is one Boolean field of Rec.
    fn hide_value_reads_boolean_field(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let Some(ir::PropVal::Routine(r)) = page_of(&engine, st).controls[idx].prop("hidevalue") else {
            return false;
        };
        let Some([ir::Stmt::Exit(Some(ir::Expr::Load(ir::Place::Field(record, field))))]) =
            o.routines.get(*r).map(|r| r.body.stmts().as_slice())
        else {
            return false;
        };
        matches!(**record, ir::Place::Global(g) if Some(g) == o.rec_slot)
            && self
                .page_source_table(st)
                .and_then(|t| engine.program.objects[t].table.as_ref())
                .and_then(|t| t.fields.get(*field))
                .is_some_and(|f| f.stored && f.ty == RtType::Boolean)
    }
}
