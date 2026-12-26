//! `TestField.ShowMandatory()`: what a control's `ShowMandatory` property, or its absence, answers. Entry point:
//! `test_control_show_mandatory`. Corpus: "PGC ShowMand Tests" for an expression.
use super::*;

/// Whether `e` reads only variables, fields of a record variable, constants, `and`, `or`, `not` and comparisons. `xor` is not
/// served: BC 27.5 does not compile it in a control expression (al-runner 12006). A call is not served:
/// what BC does with one in `ShowMandatory` is not measured.
fn served(e: &ir::Expr, shown: &impl Fn(usize) -> bool) -> bool {
    use ir::BinOp::{And, Eq, Ge, Gt, Le, Lt, Ne, Or};
    match e {
        ir::Expr::Const(_) => true,
        // A field the page does not show fails BC's client compile of a card's expression ("The identifier 'A' could not be
        // found.", al-runner 12006), so only a shown field is served.
        ir::Expr::Load(ir::Place::Field(record, field)) => shown(*field) && served_place(record),
        ir::Expr::Load(place) => served_place(place),
        ir::Expr::Unary(_, a) | ir::Expr::Convert(_, a) => served(a, shown),
        ir::Expr::Binary(And | Or | Eq | Ne | Lt | Le | Gt | Ge, a, b) => served(a, shown) && served(b, shown),
        _ => false,
    }
}

fn served_place(p: &ir::Place) -> bool {
    match p {
        ir::Place::Local(_) | ir::Place::Global(_) => true,
        _ => false,
    }
}

/// Whether `e` reads a variable of the page, not only fields and constants.
fn reads_variable(e: &ir::Expr) -> bool {
    match e {
        ir::Expr::Load(ir::Place::Global(_) | ir::Place::Local(_)) => true,
        ir::Expr::Unary(_, a) | ir::Expr::Convert(_, a) => reads_variable(a),
        ir::Expr::Binary(_, a, b) => reads_variable(a) || reads_variable(b),
        _ => false,
    }
}

impl Session {
    pub(super) fn test_control_show_mandatory(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let control = &page.controls[idx];
        match control.prop("showmandatory") {
            // A label shows no mandatory mark (corpus:"LT PnG Control Kinds"/LabelValueAndCaption `label-mandatory = No`).
            None if matches!(control.binding, ir::Binding::Caption) => Ok(false),
            // ShowMandatory without the property is Yes when another control of the page shows the same table field with
            // ShowMandatory = true, else No (corpus:"LT PnG Find Field"/HideValueAndShowMandatoryLiterals: `PlainGrpCtl` Yes
            // next to `MandatoryCtl` on the same field, `NameCtl` No; corpus:"LT P82 TestField":
            // Properties_DynamicVisible_And_ShowMandatory `no-showmandatory` No; corpus:"PA Page Handler Contracts":
            // TestPage_Members_ShowMandatoryHideValue_Defaults `name_showmandatory` Yes next to `ShowMandatoryField`). A sibling
            // with an expression does not count (corpus:"PGC ShowMand Tests" `SibCtl` No). For a control bound to something
            // else than a table field the answer is not pinned. Without the property the answer is Yes when the page says
            // nothing about that field (TestPage_Members_ShowMandatoryHideValue_Defaults).
            None => match control.binding {
                ir::Binding::Field(pos) => self.sibling_shows_mandatory(st, pos),
                _ => unsupported("ShowMandatory of a control that is no table field, without the property (not pinned)"),
            },
            Some(ir::PropVal::Lit(l)) => lit_bool("showmandatory", l),
            // An expression is evaluated when the test reads it, for the row the TestPage stands on (corpus:"PGC ShowMand
            // Tests"). A sibling on the same table field with `ShowMandatory = true` still marks the control
            // (`SibTrueVarCtl` Yes while its own expression is false).
            Some(prop) => {
                let binding = match control.binding {
                    ir::Binding::Field(pos) => Some(pos),
                    _ => None,
                };
                let own = self.show_mandatory_expression(st, idx, prop)?;
                match binding {
                    Some(pos) if !own => self.sibling_shows_mandatory(st, pos),
                    _ => Ok(own),
                }
            }
        }
    }

    /// Whether a control of the page on table field `pos` has `ShowMandatory = true`.
    fn sibling_shows_mandatory(&self, st: &St, pos: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let mut any = false;
        for c in &page_of(&engine, st).controls {
            if matches!(c.binding, ir::Binding::Field(p) if p == pos)
                && let Some(ir::PropVal::Lit(l)) = c.prop("showmandatory")
            {
                any |= lit_bool("showmandatory", l)?;
            }
        }
        Ok(any)
    }

    /// The value of the expression `prop` of control `idx`.
    fn show_mandatory_expression(&mut self, st: &St, idx: usize, prop: &ir::PropVal) -> Result<bool, Signal> {
        let engine = self.engine();
        let (object, routine) = match prop {
            ir::PropVal::Routine(r) => (page_of(&engine, st).controls[idx].owner, *r),
            ir::PropVal::Ext(e, r) => (Some(*e), *r),
            ir::PropVal::Lit(l) => return lit_bool("showmandatory", l),
        };
        let object = object.unwrap_or(st.borrow().object as usize);
        let body: &[ir::Stmt] = &engine.program.objects[object].routines[routine].body;
        let [ir::Stmt::Exit(Some(e))] = body else {
            return unsupported("control property showmandatory: an expression the test client does not evaluate");
        };
        let page = page_of(&engine, st);
        let shown = |field: usize| {
            page.controls
                .iter()
                .any(|c| matches!(c.binding, ir::Binding::Field(p) if p == field))
        };
        if !served(e, &shown) {
            return unsupported("control property showmandatory: an expression the test client does not evaluate");
        }
        // Fields are read from the row the page stands on. A variable on a repeater row follows `row_prop_bool`.
        if reads_variable(e) {
            self.row_prop_bool(st, idx, "showmandatory", false)
        } else {
            self.prop_bool_now(st, idx, "showmandatory", false)
        }
    }
}
