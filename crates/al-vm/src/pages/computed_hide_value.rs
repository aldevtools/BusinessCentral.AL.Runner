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
            && c.client_xor.is_empty()
            && c.owner.is_none()
            && c.ext_modifies.is_empty()
            && !c.factbox
            && c.triggers.is_empty()
            && c.props.iter().all(|(n, _)| n == "applicationarea" || n == "hidevalue")
            && matches!(c.binding, ir::Binding::Field(_))
            && c.parent
                .and_then(|p| page.controls.get(p))
                .is_some_and(|g| g.kind == ir::ControlKind::Repeater && g.parent.is_none() && g.props.is_empty())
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
                r.body.stmts().iter().all(|s| {
                    matches!(
                        s,
                        ir::Stmt::Pos(_)
                            | ir::Stmt::Assign(ir::Place::Global(_), ir::Expr::Const(_) | ir::Expr::Load(_))
                    )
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
