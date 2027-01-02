//! `TestField.HideValue()` of a computed `HideValue` on the measured shapes (al-runner issues 12839 and 12973,
//! assumption `computed-hide-value`): a field of Rec, `not` one, a field `= 0` or a page variable a trigger set, on a
//! List or a Card. BC answers for the record the TestPage stands on, blank on an empty page or a new one (corpus-pr3208:"HVC Computed HideValue Tests"). Every
//! other shape keeps the refusal of `client_xor_hide_value`.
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
        let card = match engine.object_facts[object].page_type {
            Some(al_ir::PageType::List) => false,
            Some(al_ir::PageType::Card) => true,
            _ => return false,
        };
        Self::hide_value_state_measured(st, card)
            && Rc::ptr_eq(&Self::tree_root(st).0, st)
            && self.hide_value_page_measured(object, page)
            && Self::hide_value_controls_measured(&engine.program.objects[object], page, card)
            && c.client_xor.is_empty()
            && !c.factbox
            && self.page_source_table(st).is_some()
            && !self.page_rec(st).borrow().temporary
            && self.hide_value_served_form(st, idx)
            && (st.borrow().cursor == Cursor::Row && !st.borrow().draft || self.hide_value_blank_record_measured(st))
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
                    ir::Stmt::Assign(ir::Place::Global(g), value) => {
                        Some(*g) != o.rec_slot
                            && Some(*g) != o.xrec_slot
                            && match value {
                                ir::Expr::Const(_) => true,
                                ir::Expr::Load(place) => plain_place(place),
                                _ => false,
                            }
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

    /// A List holds one repeater and field controls in it, a Card field controls only, each bound to a table field, with
    /// no trigger and no property but `ApplicationArea` and a `HideValue` of a form a cell has: code of another control
    /// could change the row.
    fn hide_value_controls_measured(o: &ir::Object, page: &ir::Page, card: bool) -> bool {
        // The expression forms of the cells' controls: a field of Rec, a page variable, `not` a field, a field `= 0`.
        let rec_field = |e: &ir::Expr| matches!(e, ir::Expr::Load(ir::Place::Field(r, _)) if is_rec(o, r));
        let cell_form = |e: &ir::Expr| match e {
            ir::Expr::Load(ir::Place::Global(g)) => Some(*g) != o.rec_slot,
            ir::Expr::Unary(ir::UnOp::Not, a) => rec_field(a),
            ir::Expr::Binary(ir::BinOp::Eq, a, b) => {
                rec_field(a) && matches!(**b, ir::Expr::Const(ir::Const::Integer(0)))
            }
            e => rec_field(e),
        };
        let parent = (!card).then_some(0);
        let plain = |c: &ir::Control| {
            c.kind == ir::ControlKind::Field
                && c.parent == parent
                && matches!(c.binding, ir::Binding::Field(_))
                && c.triggers.is_empty()
                && c.owner.is_none()
                && c.ext_modifies.is_empty()
                && c.props.iter().all(|(n, v)| match v {
                    _ if n == "applicationarea" => true,
                    ir::PropVal::Routine(r) if n == "hidevalue" => o.routines.get(*r).is_some_and(
                        |r| matches!(r.body.stmts().as_slice(), [ir::Stmt::Exit(Some(e))] if cell_form(e)),
                    ),
                    _ => false,
                })
        };
        if card {
            return page.controls.iter().all(plain);
        }
        matches!(page.controls.split_first(), Some((g, rest))
            if g.kind == ir::ControlKind::Repeater && g.parent.is_none() && g.props.is_empty() && rest.iter().all(plain))
    }

    /// A state a cell reads in, reached by the calls of that cell: a stored row, an empty page or the record of
    /// `OpenNew`. The test wrote nothing and no move answered No.
    fn hide_value_state_measured(st: &St, card: bool) -> bool {
        use PageMethod as M;
        let s = st.borrow();
        // The open is not in the call set (the open resets it), so the mode it used is read here.
        let opened = s.opened_in();
        if !s.opened_by_test || s.tree_call_set.written_between() || s.tree_call_set.move_unanswered() {
            return false;
        }
        let only = |moves: &dyn Fn(M) -> bool| {
            s.tree_call_set.all(|part, call| {
                part.is_none()
                    && match call {
                        TestCall::Read | TestCall::Other(M::HideValue) => true,
                        TestCall::Page(m) => moves(m),
                        TestCall::Write(_) | TestCall::Other(_) => false,
                    }
            })
        };
        if opened == PageMode::New {
            return s.draft && only(&|_| false);
        }
        if s.cursor == Cursor::None {
            return opened == PageMode::View && !s.draft && only(&|m| m == M::OpenView);
        }
        // `New()` has one cell, from a row whose flag is false: a trigger variable could keep another row's value.
        if s.draft {
            return false;
        }
        // Without a write, the cells make Next and Previous only after OpenView and GoToKey only after OpenEdit, and open
        // a Card with OpenView only. In view mode a Next cannot reach the new line, which no cell leaves again.
        s.cursor == Cursor::Row
            && (opened == PageMode::View || !card)
            && only(&|m| match m {
                M::OpenView | M::OpenEdit | M::First | M::Last => true,
                M::Next | M::Previous => opened == PageMode::View,
                M::GoToKey => opened == PageMode::Edit,
                _ => false,
            })
    }

    /// The cells' blank record has no `InitValue`.
    fn hide_value_blank_record_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        self.page_source_table(st)
            .and_then(|t| engine.program.objects[t].table.as_ref())
            .is_some_and(|t| t.fields.iter().all(|f| f.init_text.is_none()))
    }

    /// The control's expression is a stored Boolean field of Rec, `not` one, a stored Integer field `= 0`, or a page
    /// variable set as the cells set theirs.
    fn hide_value_served_form(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let page = page_of(&engine, st);
        let Some(ir::PropVal::Routine(r)) = page.controls[idx].prop("hidevalue") else {
            return false;
        };
        let Some([ir::Stmt::Exit(Some(expr))]) = o.routines.get(*r).map(|r| r.body.stmts().as_slice()) else {
            return false;
        };
        let table = self
            .page_source_table(st)
            .and_then(|t| engine.program.objects[t].table.as_ref());
        let field_of_type = |e: &ir::Expr, ty: RtType| match e {
            ir::Expr::Load(ir::Place::Field(record, field)) if is_rec(o, record) => table
                .and_then(|t| t.fields.get(*field))
                .is_some_and(|f| f.stored && f.ty == ty),
            _ => false,
        };
        match expr {
            ir::Expr::Unary(ir::UnOp::Not, a) => field_of_type(a, RtType::Boolean),
            ir::Expr::Binary(ir::BinOp::Eq, a, b) => {
                field_of_type(a, RtType::Integer) && matches!(**b, ir::Expr::Const(ir::Const::Integer(0)))
            }
            ir::Expr::Load(ir::Place::Global(g)) => {
                Some(*g) != o.rec_slot && Self::trigger_variable(o, page, *g, &|e| field_of_type(e, RtType::Boolean))
            }
            e => field_of_type(e, RtType::Boolean),
        }
    }

    /// The page has all three triggers of the cells' pages and sets the variable once: to `true` in `OnOpenPage`, or to a
    /// Boolean field of Rec in `OnAfterGetRecord` or `OnAfterGetCurrRecord`.
    fn trigger_variable(o: &ir::Object, page: &ir::Page, var: usize, rec_boolean: &dyn Fn(&ir::Expr) -> bool) -> bool {
        let mut set = Vec::new();
        for (name, r) in &page.triggers {
            let Some(r) = o.routines.get(*r) else {
                return false;
            };
            for s in r.body.stmts() {
                if let ir::Stmt::Assign(ir::Place::Global(g), value) = s {
                    if *g == var {
                        set.push((name.as_str(), value));
                    }
                }
            }
        }
        page.triggers.len() == 3
            && match set.as_slice() {
                [("onopenpage", value)] => {
                    matches!(value, ir::Expr::Const(ir::Const::Boolean(true)))
                }
                [(_, value)] => rec_boolean(value),
                _ => false,
            }
    }
}

fn is_rec(o: &ir::Object, record: &ir::Place) -> bool {
    matches!(record, ir::Place::Global(g) if Some(*g) == o.rec_slot)
}

/// A variable, or a field of a record variable: a load that runs no code (an array index holds an expression).
fn plain_place(place: &ir::Place) -> bool {
    match place {
        ir::Place::Global(_) => true,
        ir::Place::Field(record, _) => matches!(**record, ir::Place::Global(_)),
        _ => false,
    }
}
